# Version compatibility — anchor ↔ agave ↔ platform-tools

The three pieces must come from the same generation. The build target name and the bundled
Rust are what actually have to line up.

## Known-good sets (verified June 2026)

| Anchor (avm) | Solana / Agave CLI | platform-tools | bundled Rust | SBF target | edition2024 deps? |
|---|---|---|---|---|---|
| **1.0.2** | **3.1.10** (auto-selected by avm) | **v1.52** | **1.89** | `sbpf-solana-solana` | ✅ builds (Rust ≥ 1.85) |
| 0.31.1 | 2.1.x | v1.43 | 1.79 | `sbf-solana-solana` | ❌ fails unless you pin (see build-errors Fix B) |

Rule of thumb: **Anchor ≥ 1.0 → modern platform-tools (`sbpf`, Rust ≥ 1.85)**; Anchor 0.31 and
earlier → legacy platform-tools (`sbf`, Rust 1.79). Mixing across the line is the cause of
both the `edition2024` error and the `sbf-solana-solana` "can't find crate core" error.

> Exact numbers move over time. Don't hardcode them from memory — verify with
> [diagnostics.md](diagnostics.md), and treat the table as "these generations are matched."

## How `avm` picks the Solana version

`avm install <anchor>` records a *recommended* Agave version for that Anchor. The first time
you run `anchor build`/`anchor deploy`, the Anchor 1.x wrapper will try to install/activate
that Agave via `agave-install`. If you see:

```
Command not installed: `agave-install`. Installing from https://release.anza.xyz/vX/install
...
Error: ... `agave-install` is still unavailable and active `solana` is unavailable
```

it just means the freshly-installed Solana isn't on `PATH` yet:

```bash
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"
solana --version            # confirm it activated
```
Add that `export` to your shell profile so it persists.

## Recommended upgrade recipe (escape the legacy toolchain cleanly)

```bash
# 1) Modern Anchor via avm (pulls its recommended Agave → modern platform-tools)
avm install 1.0.2 && avm use 1.0.2
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"

# 2) Confirm the SBF toolchain is now modern
cargo-build-sbf --version   # platform-tools v1.5x, rustc ≥ 1.85

# 3) Match the crate versions in every program
#    programs/<name>/Cargo.toml:
#      anchor-lang = "1.0.2"
#      anchor-spl  = "1.0.2"   # if used
#    and the idl-build feature line:
#      idl-build = ["anchor-lang/idl-build", "anchor-spl/idl-build"]

# 4) Clean re-resolve + build
rm -f Cargo.lock
anchor build

# 5) Drop any stale cached platform-tools so nothing reuses the old Rust
rm -rf ~/.cache/solana/v1.43   # only the stale one
```

After upgrading anchor-lang to 1.x, fix the API deltas (CPI signature, IDL/TS client, account
sizing) per [anchor1-migration.md](anchor1-migration.md).

## TypeScript client version note

The npm package `@coral-xyz/anchor` and the Rust crate `anchor-lang` **do not share version
numbers**. In 2026 the Rust crate is at `1.0.2` while npm's latest is `0.32.x`. That's
expected — pick an npm client that reads the **new IDL format** (`spec: "0.1.0"`, present
since Anchor 0.30). Don't try to install `@coral-xyz/anchor@1.0.2` (it doesn't exist on npm).
See [anchor1-migration.md](anchor1-migration.md).
