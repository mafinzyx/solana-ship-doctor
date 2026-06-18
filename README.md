# Solana Ship Doctor 🩺

A Claude Code / Codex **skill** that diagnoses and fixes the toolchain, build, and deploy
failures that block Solana builders — the cryptic errors that eat hours and aren't in any
single doc.

> A **troubleshooting** skill, not a scaffolding one. `solana-dev-skill` helps you *write*
> programs; **Ship Doctor** is for when *shipping* them breaks. Paste the error → get the
> root cause and the exact, verified fix.

## The problem it solves

Every Solana dev hits these, and the fixes are scattered across GitHub issues and Discord:

- `feature 'edition2024' is required` — the SBF toolchain's Rust is too old for modern crates
- `can't find crate for 'core'` / `the 'sbf-solana-solana' target may not be installed` — the
  `sbf` → `sbpf` target rename when anchor and platform-tools versions don't match
- *"Which versions of anchor / agave / platform-tools actually work together?"*
- `Error: Data writes to account failed: Custom error: Max retries exceeded` on deploy
- `airdrop request failed ... rate limit` (faucet 429)
- `account data too small for instruction` when **upgrading** a program that grew
- SOL stranded in a leftover **buffer** after a failed deploy
- IDL ↔ TypeScript-client drift after an Anchor upgrade (`methods.X is not a function`)
- Anchor **0.31 → 1.x** migration breakages (`CpiContext::new` signature, IDL format, `InitSpace`)

Ship Doctor routes each symptom to a focused fix file, gathers your installed versions first
(most of these are version mismatches), and gives concrete commands.

## What's inside

```
skill/
  SKILL.md             # symptom → fix router; reads versions before changing anything
  diagnostics.md       # print every relevant version + inspect the platform-tools cache
  build-errors.md      # edition2024, sbf→sbpf target, "can't find crate core", crate pins
  version-compat.md    # known-good anchor ↔ agave ↔ platform-tools sets + upgrade recipe
  deploy-errors.md     # faucet 429, Max retries, buffer recovery, program extend, SOL budget
  anchor1-migration.md # 0.31 → 1.x: CpiContext(Pubkey), new IDL ↔ TS client, InitSpace
commands/
  solana-doctor.md     # /solana-doctor — gather versions, diagnose a pasted error, fix
install.sh             # copies the skill into ~/.claude/skills/
LICENSE                # MIT
```

It uses **progressive disclosure**: `SKILL.md` is a small router; the detailed fix files are
loaded only when the matching symptom appears — token-efficient by design.

## Install

```bash
git clone https://github.com/mafinzyx/solana-ship-doctor
cd solana-ship-doctor
./install.sh            # installs to ~/.claude/skills/solana-ship-doctor
```

Then in Claude Code, just paste a failing build/deploy error, or run `/solana-doctor`.

Manual install: copy `skill/` to `~/.claude/skills/solana-ship-doctor/` and (optionally)
`commands/solana-doctor.md` to `~/.claude/commands/`.

## Why trust the fixes

Every diagnosis here was **reproduced and fixed end-to-end** while shipping a real Anchor
program to Solana devnet in June 2026 — including the full `edition2024` → toolchain-upgrade
saga, the `sbf`→`sbpf` mismatch, deploy retries with priority fees, buffer recovery, and a
`program extend` on upgrade. No theorized advice. Version numbers are presented as
"matched generations" and the skill always reads your actual installed versions before acting.

## License

MIT — free to use, fork, and submodule into the [Solana AI Kit](https://github.com/solanabr/solana-ai-kit).
