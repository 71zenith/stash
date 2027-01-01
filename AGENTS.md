# AGENTS.md

Operational contract for agents working in `stash` (`x86_64-linux` prebuilt upstream binaries and curated community flakes).

## Hard Rules

- **Official binaries only.** Package upstream AppImages, `.deb`s, `.tar.*`, or `.zst` binaries instead of compiling from source.
- **Check `nixpkgs` first.** Read the matching directory under `pkgs/by-name/` (or `pkgs/applications/`) — including sibling patches/scripts and renamed variants (e.g. `logseq_2`, `modrinth-app`, `heroic-unwrapped`, `firefox-bin`). Port applicable runtime deps, `LD_LIBRARY_PATH` / `PATH` helpers, env vars, update-disable flags, and patches.
- **Inspect the extracted archive before writing install commands.** Never guess `.desktop` filenames, `Exec=` strings, or icon paths/casing (real gotchas hit in this repo: `heroic.desktop` not `com.heroicgameslauncher.hgl.desktop`; `logseq.desktop` not `Logseq.desktop`; `Exec=AppRun %U` vs `Exec=AppRun --no-sandbox %U`).
- **Disable in-app auto-updates** when supported (`OPENCODE_DISABLE_AUTOUPDATE`, `DISABLE_AUTOUPDATER`, `--disable-update-functionality`, `DisableAppUpdate` policy, or patching default update banners off).
- **Keep `version`, `url`, and `hash`/`sha256` as plain double-quoted strings.** `scripts/update.py` rewrites the **first** match per file — if a derivation has extra `fetchurl` blocks (e.g. `icon` in `packages/obsidian.nix`), place the main package `src` above them.
- **Track new files before Nix evaluation.** Flakes ignore untracked files: run `git add -N packages/<name>.nix` before `nix build`.
- **Pass explicit paths to `nix fmt`.** Run `nix fmt flake.nix packages/*.nix` (bare `nix fmt` with `nixfmt` reads stdin and hangs).

## Packaging Patterns

Pick the matching pattern and inspect the reference file before writing:

| Format | Reference | Critical details |
| :--- | :--- | :--- |
| SquashFS AppImage | `packages/heroic.nix`, `packages/spotifast.nix`, `packages/vesktop.nix` | `appimageTools.wrapType2`; check `extraPkgs` against nixpkgs (`PIPEWIRE_CONFIG_DIR` for `spotifast`; `cabextract`/`curl`/`rsync`/`unzip`/`7z` for `heroic`; `NIXOS_OZONE_WL` flags for Electron). |
| DwarFS + sharun AppImage | `packages/amethyst-mod-manager.nix` | Stub `AppRun` prints *"not the real AppImage payload"*. Extract with `pkgs.dwarfs` (`dwarfsextract -i "$src" -O auto`). Set `dontStrip = true; dontPatchELF = true; dontPatchShebangs = true;`. |
| Self-contained Qt/Electron/WebEngine tarball or `.deb` | `packages/calibre.nix`, `packages/element-desktop.nix`, `packages/obsidian.nix` | Extract to `$out/opt/<app>` (no `autoPatchelfHook`) and wrap in `pkgs.buildFHSEnv` with `extraBwrapArgs = [ "--ro-bind" ... ]`. Use unquoted `<<EOF` (not `<<'EOF'`) when interpolating Nix paths; escape shell vars (`\$wl_flags`, `\$@`, `\''${VAR}`). |
| Firefox-based tarball | `packages/floorp.nix` | `autoPatchelfHook` + `patchelfUnstable` (`patchelfFlags = [ "--no-clobber-old-sections" ]`), `distribution/policies.json` (`DisableAppUpdate = true`), wrap with `pkgs.wrapFirefox`. |
| Standalone binary / `.zst` / CLI tarball | `packages/antigravity-cli.nix`, `packages/claude-code.nix`, `packages/opencode.nix` | Set `dontStrip = true;` for Bun-bundled executables. Add `versionCheckHook` (`doInstallCheck = true`). For `installShellCompletion`, isolate `HOME`, `TMPDIR`, and `XDG_*` inside a subshell (`mktemp -d`) so CLI startup never collides with `/build/<name>`. |

## Workflow: Add or Update a Package

Complete every step in order; do not stop before the final check passes:

1. **Locate upstream & nixpkgs ref.** Find the official `x86_64-linux` binary release and read its nixpkgs expression + sibling files.
2. **Write `packages/<name>.nix`** using the matching pattern above. If the hash is unknown, temporarily use `hash = lib.fakeHash;`.
3. **Wire it in.**
   - Add `"<name>"` to `packageNames` and `packages` in `flake.nix`.
   - Register the updater in `scripts/update.py` (`GITHUB_PACKAGES` for GitHub Releases API, or a dedicated `update_<name>` function for non-GitHub hosts).
   - Add one sorted row in `README.md` (Local prebuilt packages / Imported flakes) and update the updater list if applicable.
4. **Track & populate hash.**
   - `git add -N packages/<name>.nix`
   - `python3 scripts/update.py <name>` (replaces `lib.fakeHash` automatically).
5. **Format.** `nix fmt flake.nix packages/*.nix`.
6. **Verify every gate.**
   - `nix build --no-link .#<name> .#default` exits 0.
   - `meta.mainProgram` exists and is executable in `$out/bin/`.
   - For GUI apps: every `$out/share/applications/*.desktop` has a valid `Exec=` target and an `Icon=` that resolves inside `$out/share/icons/`.
   - Smoke-test non-interactively (`nix run .#<name> -- --version` or `--help` / `list-games`).
   - `python3 scripts/update.py --check <name>` prints `up-to-date` with no errors.
   - `nix flake check --no-build` prints `all checks passed!`.

## Commits & Repo Hygiene

- Use Conventional Commits: `feat(<pkg>): add <name>`, `fix(<pkg>): ...`, `chore: auto-update ...`, `docs: ...`, `refactor: ...`.
- One logical change per commit; bundle `packages/<name>.nix`, `flake.nix`, `scripts/update.py`, and `README.md` together for new packages.
- Never commit untracked scratch files, `result*`, or temporary hashes.
- Do not edit unrelated repositories outside this repo unless explicitly requested.

## Researching `nixpkgs` Candidates

- When checking whether a package is worth adding to `stash`, check **both** the version gap and the **release publish date**. A 1–14 day lag is normal `nixos-unstable` / Hydra turnaround — prioritize packages with recurring build breakage or month+ staleness.
- Use GitHub HTTP `HEAD` redirect checks on `/releases/latest` for bulk audits to avoid the 60 req/hr unauthenticated REST API limit; reserve REST API calls for exact asset digests and publish dates.

## References

- Human contributor checklist: `CONTRIBUTING.md`
- Auto-updater implementation: `scripts/update.py`
- Daily CI schedule & permissions: `.github/workflows/update.yml`
