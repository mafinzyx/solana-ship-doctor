# Build errors — `anchor build` / `cargo build-sbf`

> Run [diagnostics.md](diagnostics.md) first. These fixes assume you know your installed
> `anchor`, `solana/agave`, and `platform-tools` versions.

---

## 1. `feature 'edition2024' is required`

**Full error (abridged):**
```
error: failed to parse manifest at `.../cmov-0.5.4/Cargo.toml`
Caused by:
  feature `edition2024` is required
  The package requires the Cargo feature called `edition2024`, but that feature is not
  stabilized in this version of Cargo (1.79.0 ...).
```

**Root cause.** Your **SBF** toolchain is too old. `edition2024` stabilized in Rust **1.85**.
Older platform-tools (e.g. **v1.43** shipped with Solana CLI 2.1.x) bundle **cargo/rustc
1.79**, which cannot even *parse* a manifest that declares `edition = "2024"`. In 2026 the
crates.io graph has moved on, so a fresh `cargo` resolve pulls in modern transitive deps that
require edition2024 — commonly via `blake3 → digest 0.11 → cmov / crypto-common`, plus
`indexmap`, `toml_edit`, `hybrid-array`, `ctutils`.

Note: the error citing `cargo 1.79.0` is the **SBF** cargo from `~/.cache/solana/...`, even
if your host `rustc` is modern. Don't be misled.

**Fix A — upgrade to a consistent modern toolchain (recommended).**
Get an anchor + agave + platform-tools set whose bundled Rust is ≥ 1.85. The clean way is to
let `avm` install a modern Anchor, which pulls its recommended Agave (and thus modern
platform-tools), then match your crate versions:

```bash
avm install 1.0.2 && avm use 1.0.2     # Anchor 1.0.2 → recommends Agave 3.1.10 → platform-tools v1.52 (cargo 1.89)
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"
cargo-build-sbf --version              # confirm rustc is now ≥ 1.85
```
Then set the program's crates to match the new Anchor and rebuild clean:
```toml
# programs/<name>/Cargo.toml
anchor-lang = "1.0.2"
anchor-spl  = "1.0.2"   # if you use SPL
```
```bash
rm -f Cargo.lock && anchor build
```
> Upgrading anchor-lang to 1.x changes a few APIs — see [anchor1-migration.md](anchor1-migration.md).
> See [version-compat.md](version-compat.md) for the full matrix.

**Fix B — fallback: pin the offending transitive crates (brittle).**
Only if you truly cannot move off the old toolchain. You'll be playing whack-a-mole as each
edition2024 crate surfaces. Typical first culprit is `blake3` pulling `digest 0.11`:
```bash
cargo update -p blake3 --precise 1.5.5   # 1.5.x uses digest 0.10 (pre-edition2024)
anchor build
# Repeat for the next crate the error names (e.g. pin indexmap to a 2.6-era release).
```
This is fragile because a sibling dep may *require* the newer version; prefer Fix A.

---

## 2. `can't find crate for 'core'` / `the 'sbf-solana-solana' target may not be installed`

**Full error (abridged):**
```
error[E0463]: can't find crate for `core`
  = note: the `sbf-solana-solana` target may not be installed
```

**Root cause.** Target-name mismatch. Newer platform-tools renamed the build target from
`sbf-solana-solana` to **`sbpf-solana-solana`** (and versioned variants `sbpfv1/v2/v3`).
An **old Anchor** (e.g. 0.31.1) still asks for the old `sbf-solana-solana`, so when paired
with **new** platform-tools (which only ship the `sbpf-*` target), the std/`core` for the
requested target isn't found.

This is the flip side of #1: you can't simply force a new platform-tools under an old Anchor.
The two must come from the same generation.

**Fix.** Use a matched pair. Either:
- **Modern:** Anchor **1.x** + Agave 3.x/4.x + platform-tools v1.5x (target `sbpf-solana-solana`) — see Fix A above; or
- **Legacy:** Anchor **0.31.x** + Solana 2.1.x + platform-tools **v1.43** (target `sbf-solana-solana`), and solve the `edition2024` deps via Fix B pins.

Do **not** mix Anchor 0.31 with platform-tools v1.5x, or Anchor 1.x with v1.43.

---

## 3. "I upgraded but it still uses the old Rust"

The active toolchain is resolved from a few places; a stale one wins silently.

```bash
# 1) Is a stale platform-tools cached and being reused?
ls ~/.cache/solana/                 # e.g. shows v1.43 AND v1.53
rm -rf ~/.cache/solana/v1.43        # remove the stale generation to force the new one

# 2) Is there more than one cargo-build-sbf on PATH?
which -a cargo-build-sbf

# 3) Does Anchor.toml pin a toolchain?
cat Anchor.toml      # a [toolchain] anchor_version / solana_version overrides your shell

# 4) Force a clean dependency re-resolve after any toolchain change
rm -f Cargo.lock && anchor build
```

---

## 4. Program ID / keypair mismatch after a rebuild

If `anchor build` succeeds but tests/deploy complain about the program id:
```bash
anchor keys list           # prints the keypair-derived program id
```
Make the **three** sources agree: `declare_id!(...)` in `lib.rs`, the `[programs.*]` entry in
`Anchor.toml`, and the keypair in `target/deploy/<name>-keypair.json`. Run `anchor keys sync`
(or paste the printed id into `declare_id!` + `Anchor.toml`) and rebuild.

---

## Verify

A successful build prints `Finished \`release\`` and writes:
```
target/deploy/<name>.so          # the program binary
target/idl/<name>.json           # the IDL (check it exists; the TS client needs it)
```
If a *new* error appears, that's progress — route again from [SKILL.md](SKILL.md).
