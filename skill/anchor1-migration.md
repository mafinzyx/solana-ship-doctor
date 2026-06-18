# Anchor 0.31 → 1.x migration & IDL/TS-client drift

When you upgrade `anchor-lang` to fix the toolchain ([build-errors.md](build-errors.md)), a
handful of APIs change. These are the ones that actually break a real program at compile or
client time.

---

## 1. `CpiContext::new` now takes a `Pubkey`, not an `AccountInfo`

**Error:**
```
error[E0308]: mismatched types
  expected `Pubkey`, found `AccountInfo<'_>`
   --> CpiContext::new(ctx.accounts.system_program.to_account_info(), ...)
```

**Fix.** Pass the program **key**, not its account info:

```rust
// before (0.31)
let cpi = CpiContext::new(
    ctx.accounts.system_program.to_account_info(),
    Transfer { from, to },
);
// after (1.x)
let cpi = CpiContext::new(
    ctx.accounts.system_program.key(),
    Transfer { from, to },
);
system_program::transfer(cpi, amount)?;
```

Same for `CpiContext::new_with_signer(program_id: Pubkey, accounts, signer_seeds)` and for
`anchor_spl::token` CPIs — use `ctx.accounts.token_program.key()`. (The SPL helpers build the
instruction against the hardcoded program id and `invoke_signed` with the accounts you pass,
so the program account just needs to be present in the context.)

---

## 2. New IDL format ↔ TypeScript client

Anchor ≥ 0.30 emits the **new IDL** (`target/idl/<name>.json` has top-level `address` and
`metadata`, `spec: "0.1.0"`). Symptoms of a mismatched client:

- `program.methods.X is not a function`
- account fetch/decoue errors, or `Cannot read properties of undefined`

**Fix.**
- The npm package `@coral-xyz/anchor` versions **diverge** from the Rust crate. Don't install
  `@coral-xyz/anchor@1.0.2` — it doesn't exist on npm. Use a client that reads the new IDL
  (npm `0.30`+; latest in 2026 is `0.32.x`).
- Construct the program from the IDL's own address:
  ```ts
  import IDL from "../target/idl/your_program.json";
  const PROGRAM_ID = new PublicKey(IDL.address);
  const program = new Program(IDL as anchor.Idl, provider);
  ```
- If `program.account.yourAccount` isn't typed, either import the generated
  `target/types/<name>` type, or cast: `(program.account as any).yourAccount.fetch(pda)`.
- Account-name casing in the IDL is camelCase; enum variants decode as
  `{ variantName: {} }` (e.g. `{ active: {} }`).

---

## 3. `#[derive(InitSpace)]` instead of hand-counted space

Modern Anchor computes account size for you — drop the error-prone manual `LEN`:

```rust
#[account]
#[derive(InitSpace)]
pub struct MyState {
    pub owner: Pubkey,
    pub amount: u64,
    pub state: MyEnum,     // enums need InitSpace too:
    pub bump: u8,
}

#[derive(AnchorSerialize, AnchorDeserialize, Clone, PartialEq, InitSpace)]
pub enum MyEnum { A, B, C }
```
```rust
#[account(init, payer = payer, space = 8 + MyState::INIT_SPACE, seeds = [...], bump)]
pub my_state: Account<'info, MyState>,
```
The `8 +` is the account discriminator. Remove any `impl MyState { const LEN: usize = ... }`.

---

## 4. `idl-build` feature must list every Anchor crate

If `anchor build` fails generating the IDL after adding `anchor-spl`:

```toml
# programs/<name>/Cargo.toml
[features]
idl-build = ["anchor-lang/idl-build", "anchor-spl/idl-build"]
```

---

## 5. Defense-in-depth: avoid `unwrap()` on money math

Not strictly a migration item, but reviewers flag it. Replace panics with checked errors:
```rust
let refund = amount.checked_sub(claim).ok_or(MyError::MathOverflow)?;
```

---

After these, `rm -f Cargo.lock && anchor build` should compile cleanly, and the regenerated
IDL will match a modern TS client.
