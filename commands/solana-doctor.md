---
description: Diagnose a Solana/Anchor build or deploy failure and propose the exact fix
---

# /solana-doctor

You are triaging a Solana/Anchor build, deploy, or toolchain failure. Use the
**solana-ship-doctor** skill.

## Procedure

1. **Gather the environment first.** Run the diagnostic block from the skill's
   `diagnostics.md` (versions of host cargo/rustc, `solana`, `cargo-build-sbf`, `anchor`, and
   the `~/.cache/solana` platform-tools). Print the versions back.

2. **Get the error.** If the user pasted an error, use it. Otherwise ask them to paste the
   full output of the failing command (`anchor build`, `anchor deploy`, or
   `solana program deploy`).

3. **Route by symptom** using the skill's SKILL.md table:
   - `edition2024` / `can't find crate core` / `sbf-solana-solana` → `build-errors.md`
   - version planning / upgrade → `version-compat.md`
   - `Max retries exceeded` / 429 / `account data too small` / buffers → `deploy-errors.md`
   - `CpiContext` type error / `methods.X is not a function` / `InitSpace` / 0.31→1.x → `anchor1-migration.md`

4. **Propose the fix as concrete commands**, explain the root cause in one or two sentences,
   then (with the user's go-ahead) apply it and re-run the failing command to confirm it
   advances past the error.

5. **Two-strike rule:** if the same fix fails twice, stop and report the exact versions, the
   full error, and what was tried. Do not loop on speculative crate pins or repeated
   airdrops.

Argument (optional): `$ARGUMENTS` may contain the pasted error text or a hint
(e.g. "deploy" / "build" / "versions").
