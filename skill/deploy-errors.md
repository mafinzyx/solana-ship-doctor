# Deploy & upgrade errors — `anchor deploy` / `solana program deploy`

Deploy failures are usually the **network/RPC or account sizing**, not your program. Work
through these in order. Keep `--url devnet` (or your target) explicit.

---

## 1. Faucet rate-limited — `airdrop request failed ... rate limit` (HTTP 429)

The public devnet faucet is aggressively rate-limited. There is **no magic bypass** — be
honest about that. Options, best first:

1. **Web faucet** [faucet.solana.com](https://faucet.solana.com): paste your address. Connecting
   a GitHub account unlocks a higher limit (≈ 2 requests / 8h). It may show a **Cloudflare
   captcha** — a human has to solve it, an agent cannot.
2. **Smaller amount / retry later** — `solana airdrop 1` sometimes passes when `2` doesn't;
   limits reset over time.
3. **Alternative RPC faucets** mostly now require an API key (Helius, QuickNode, Ankr) — set
   one up if you airdrop often.

Check balance: `solana balance --url devnet`. A program deploy needs the program's rent
(~`Data Length` bytes) **plus** a transient buffer of the same size — budget accordingly
(see §4).

---

## 2. `Error: Data writes to account failed: Custom error: Max retries exceeded`

The public RPC choked while streaming your program's bytes. The upload is chunked, so a
**buffer** account usually survives with part of the program already written.

**Fix — retry with priority fee + more attempts, resuming from the buffer:**

```bash
# 1) Find the leftover buffer (authority = your wallet)
solana program show --buffers --url devnet

# 2) Resume the deploy into your program id, reusing that buffer
solana program deploy \
  --program-id target/deploy/<name>-keypair.json \
  --buffer <BUFFER_ADDRESS> \
  --url devnet \
  --with-compute-unit-price 50000 \
  --max-sign-attempts 200 \
  target/deploy/<name>.so
```

If resuming from the buffer errors with `invalid account data` (a half-written/incompatible
buffer), discard it and do a clean deploy:

```bash
solana program close <BUFFER_ADDRESS> --url devnet     # reclaim the buffer's SOL
solana program deploy \
  --program-id target/deploy/<name>-keypair.json \
  --url devnet --with-compute-unit-price 80000 --max-sign-attempts 300 \
  target/deploy/<name>.so
```

Raising `--with-compute-unit-price` (priority fee, micro-lamports/CU) and
`--max-sign-attempts` is what gets large uploads through congestion.

---

## 3. Upgrade fails — `account data too small for instruction`

You're **upgrading** a program that grew larger than the on-chain `ProgramData` account was
allocated for. Extend it, then redeploy:

```bash
solana program show <PROGRAM_ID> --url devnet     # see current Data Length
solana program extend <PROGRAM_ID> 40000 --url devnet   # add headroom (bytes)
# then redeploy (see §2). Add generous headroom so the next upgrade also fits.
```

---

## 4. `insufficient funds for spend (X SOL) + fee` during deploy

`solana program deploy` allocates a **transient buffer** the size of the whole program
(rent-exempt) *in addition* to the program account. For a ~400 KB program that's ≈ 2.7 SOL
held during the deploy (refunded after the swap). Two gotchas:

- If you ran `solana program extend` first, that rent is already spent from your balance, so
  the buffer can tip you over. Fund more (see §1) — you need roughly `2 × program rent`
  available at peak.
- Recover any orphaned buffer from a previous failed attempt to get SOL back:
  ```bash
  solana program show --buffers --url devnet
  solana program close <BUFFER_ADDRESS> --url devnet   # or close --buffers to sweep all
  ```

---

## 5. Anchor wrapper can't find Solana (`agave-install` ... unavailable)

Not a deploy bug — the Anchor 1.x wrapper auto-installs its recommended Solana but it's not
on PATH yet:
```bash
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"
solana --version
```

---

## Verify a successful deploy

```bash
solana program show <PROGRAM_ID> --url devnet     # Program Id, Authority, Data Length, slot
solana confirm -v <TX_SIGNATURE> --url devnet     # Finalized
```
Explorer: `https://explorer.solana.com/address/<PROGRAM_ID>?cluster=devnet`

**Always** end by checking for stranded buffers: `solana program show --buffers --url devnet`.
