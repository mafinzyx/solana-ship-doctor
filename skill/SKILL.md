---
name: solana-ship-doctor
description: Diagnose and fix Solana/Anchor build, deploy, and toolchain failures. Use when `anchor build`/`cargo build-sbf` or `anchor deploy`/`solana program deploy` fails with cryptic errors — edition2024, "can't find crate for core", sbf vs sbpf target, version mismatches between anchor/agave/platform-tools, IDL ↔ TS-client drift, faucet 429, "Max retries exceeded", "account data too small", or buffer recovery. A troubleshooting/triage skill, not a scaffolding skill — paste the error, get the cause and the exact fix.
user-invocable: true
---

# Solana Ship Doctor

> **When your Solana program won't build, deploy, or upgrade.** This skill turns a cryptic
> error into a diagnosis and an exact, verified fix. It complements (does not replace)
> [solana-dev-skill](https://github.com/solana-foundation/solana-dev-skill), which is for
> *writing* programs — this one is for when *shipping* them breaks.

## What This Skill Is For

Use this skill when the user is **blocked by a tooling/build/deploy error**, e.g.:

- `feature 'edition2024' is required` during `anchor build`
- `can't find crate for 'core'` / `the 'sbf-solana-solana' target may not be installed`
- `anchor build` fails with version/manifest parse errors after a dependency update
- "Which versions of anchor / agave (solana) / platform-tools actually work together?"
- `anchor deploy` → `Error: Data writes to account failed: Custom error: Max retries exceeded`
- `solana airdrop` → `airdrop request failed ... rate limit` (HTTP 429)
- Upgrade fails with `account data too small for instruction`
- `insufficient funds for spend` during deploy (the buffer's rent)
- A leftover **buffer** account after a failed deploy (recover funds / resume)
- IDL ↔ TypeScript client mismatch (`program.methods.X is not a function`, account decode errors)
- Migrating a program from **Anchor 0.31 → 1.x** (CPI signature, IDL format, `InitSpace`)

If the user instead wants to *write new* program code, hand off to the core
`solana-dev-skill`. This skill is **triage and repair**.

## Operating Procedure

### Step 0 — Always gather the environment first

Before guessing, run the diagnostic block (see [diagnostics.md](diagnostics.md)). Most Solana
build/deploy failures are a **version mismatch** between three independently-installed pieces:

```
anchor-cli   (avm)                  ── e.g. 1.0.2  or  0.31.1
solana / agave CLI                  ── ships cargo-build-sbf + platform-tools
platform-tools  (~/.cache/solana/)  ── bundles the Rust used to compile your program
```

The single most common root cause is mixing a **new** piece with an **old** one. Confirm
the installed versions, then route.

### Step 1 — Match the symptom to a file

| Symptom (what the user sees) | Read |
|---|---|
| `edition2024 is required`, manifest parse fails, `can't find crate for core`, `sbf-solana-solana` not installed | [build-errors.md](build-errors.md) |
| "what versions go together?", planning an upgrade, fresh setup | [version-compat.md](version-compat.md) |
| `Max retries exceeded`, `429` faucet, `account data too small`, buffer recovery, `insufficient funds` | [deploy-errors.md](deploy-errors.md) |
| `methods.X is not a function`, account decode/typing errors, `CpiContext::new` type error, `InitSpace`, 0.31→1.x | [anchor1-migration.md](anchor1-migration.md) |
| need to collect versions / inspect the toolchain cache | [diagnostics.md](diagnostics.md) |

### Step 2 — Apply the fix, then re-verify

After any fix, re-run the failing command and confirm it advances **past** the previous
error (a new error is progress — route again). For toolchain changes, prefer a clean
re-resolve: `rm -f Cargo.lock && anchor build`.

### Step 3 — Two-strike rule

If the same fix fails twice, **stop and report**: print the exact versions (Step 0), the
full error, and what was tried. Do not loop on speculative pins or repeated airdrops.

## Core Principles

1. **Diagnose before changing anything.** Print versions first. Half of these bugs are
   "you upgraded one tool and not the others."
2. **Prefer a consistent toolchain over crate pins.** Pinning transitive crates to dodge
   `edition2024` is whack-a-mole; upgrading anchor+agave+platform-tools to a matched set
   fixes the whole class at once. See [version-compat.md](version-compat.md).
3. **Never fabricate version numbers.** If you don't know a current version, run the
   command to read it, or check [version-compat.md](version-compat.md) for the known-good
   pairs and how to discover the latest.
4. **Deploy failures are usually the network, not your code.** Public devnet RPC chokes on
   large program uploads. Retry with priority fees and resume from the buffer before
   touching the program.
5. **Money safety on deploy:** a failed deploy can strand ~1.5–2.7 SOL in a buffer account.
   Always recover it (`solana program show --buffers` → resume or `close`). See
   [deploy-errors.md](deploy-errors.md).

## Progressive Disclosure (read when needed)

- [diagnostics.md](diagnostics.md) — commands to print every relevant version + inspect the platform-tools cache
- [build-errors.md](build-errors.md) — `edition2024`, sbf→sbpf target rename, "can't find crate core", transitive-crate pinning fallback
- [version-compat.md](version-compat.md) — known-good anchor ↔ agave ↔ platform-tools sets, how `avm` auto-selects Solana, upgrade recipe
- [deploy-errors.md](deploy-errors.md) — faucet 429, `Max retries exceeded`, buffer recovery, `account data too small` / `program extend`, deploy SOL budgeting
- [anchor1-migration.md](anchor1-migration.md) — Anchor 0.31 → 1.x: `CpiContext::new(Pubkey, …)`, new IDL format ↔ npm client, `#[derive(InitSpace)]`

## Commands

| Command | Description |
|---|---|
| /solana-doctor | Gather toolchain versions, then diagnose a pasted build/deploy error and propose the fix |

---

*Built from real, reproduced failures shipping an Anchor program to devnet in 2026. Every
fix here was verified end-to-end, not theorized.*
