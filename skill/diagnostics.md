# Diagnostics — print the environment before changing anything

Most Solana build/deploy failures are a version mismatch between three independently
installed pieces. **Run this first** and read the versions back before applying any fix.

```bash
# Put the active Solana release on PATH (installs land here)
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"
# Make sure rustup's cargo is available too (host cargo, separate from the SBF cargo)
source "$HOME/.cargo/env" 2>/dev/null || true

echo "── host toolchain ──"
rustc --version            # host Rust (used for proc-macros / host-side build)
cargo --version

echo "── solana / agave ──"
solana --version           # e.g. solana-cli 3.1.10 (... client:Agave)

echo "── SBF build toolchain (this compiles your program) ──"
cargo-build-sbf --version  # prints solana-cargo-build-sbf X, platform-tools vN, and its rustc

echo "── anchor ──"
anchor --version           # e.g. anchor-cli 1.0.2
avm list 2>/dev/null | tail -5

echo "── platform-tools cache (the Rust that actually builds the .so) ──"
ls -1 "$HOME/.cache/solana/" 2>/dev/null
for c in "$HOME"/.cache/solana/v*/platform-tools/rust/bin/cargo; do
  [ -x "$c" ] && { echo "$c:"; "$c" --version; }
done
```

## How to read it

- **`cargo-build-sbf --version`** is the key line. It prints the `platform-tools vN` and the
  bundled `rustc` version. That bundled rustc is what compiles your program — if it's old
  (e.g. `rustc 1.79.0` from platform-tools v1.43), modern crates that need `edition2024`
  (Rust ≥ 1.85) will fail to even parse. See [build-errors.md](build-errors.md).
- **`anchor --version`** vs the platform-tools generation must agree on the build target
  name (`sbf-solana-solana` for old, `sbpf-solana-solana` for new). Mismatch → "can't find
  crate for core". See [version-compat.md](version-compat.md).
- **Host `cargo`** (from rustup) is *not* the same as the SBF `cargo` in the cache. An
  `edition2024` error citing `cargo 1.79.0` is the **SBF** cargo, not your host one — don't
  be fooled by a modern host `rustc`.
- **`~/.cache/solana/vN/`** holds downloaded platform-tools. Stale versions here are a
  common source of "I upgraded but it still uses the old Rust". Removing a stale `vN`
  directory forces a re-download on next build.

## Project-side inputs that matter

```bash
# In the program repo:
grep -A2 '\[dependencies\]' programs/*/Cargo.toml   # anchor-lang / anchor-spl versions
cat Anchor.toml | sed -n '1,40p'                    # [toolchain], [programs.*], cluster
grep -m1 '"@coral-xyz/anchor"' package.json         # TS client version (diverges from the crate!)
test -f Cargo.lock && echo "Cargo.lock present (delete to force a clean re-resolve)"
```

Now route from [SKILL.md](SKILL.md) Step 1 with the versions in hand.
