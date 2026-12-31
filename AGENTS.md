# AGENTS.md

Operational guide for agents working in `stash` (x86_64-linux prebuilt binary packages and imported upstream flakes).

## Packaging Standards

- **Use official upstream binaries** (AppImage, tarball, or `.deb`) instead of building from source.
- **Check nixpkgs first.** Read the matching expression under `pkgs/by-name/` (or `pkgs/applications/`) before writing or editing a package. Port runtime deps, `LD_LIBRARY_PATH` / `extraPkgs`, env vars, desktop fixes, and patches that apply to the prebuilt binary — do not guess `.desktop` filenames, icon paths, or wrapper flags.
- **Inspect the extracted archive** before writing `extraInstallCommands` or `installPhase`. Watch for:
  - **DwarFS + sharun AppImages** (stub `AppRun` prints "not the real AppImage payload"): extract with `pkgs.dwarfs` (`dwarfsextract -i "$src" -O auto`) and set `dontStrip = true; dontPatchELF = true; dontPatchShebangs = true;`. See `packages/amethyst-mod-manager.nix`.
  - **Self-contained Qt/Electron/WebEngine tarballs**: wrap in `pkgs.buildFHSEnv` instead of running `autoPatchelfHook`. See `packages/calibre.nix`.
  - **Firefox-based tarballs**: patch with `autoPatchelfHook` + `patchelfUnstable` (`patchelfFlags = [ "--no-clobber-old-sections" ]`), add `distribution/policies.json` (`DisableAppUpdate = true`), and wrap with `pkgs.wrapFirefox`. See `packages/floorp.nix`.
  - **Flat native binaries**: use `autoPatchelfHook` and `versionCheckHook` (`doInstallCheck = true`). See `packages/antigravity-cli.nix`.
- **Keep `version`, `url`, and `hash` as plain double-quoted strings** so `scripts/update.py` can rewrite them cleanly.
- **Disable in-app auto-updates** when supported (`OPENCODE_DISABLE_AUTOUPDATE`, `DisableAppUpdate` policy, or patching default update banner off).

## Adding or Updating a Package

Follow every step in order; do not stop before the final check passes:

1. Add `packages/<name>.nix` following the matching pattern above.
2. Add `"<name>"` to `packageNames` and `packages` in `flake.nix`.
3. Register the updater in `scripts/update.py` (GitHub Releases API via `GITHUB_PACKAGES`, or a dedicated updater for non-GitHub hosts).
4. Add one row to the matching table in `README.md` (keep tables sorted alphabetically by package name).
5. Run `nix fmt flake.nix packages/*.nix` on modified `.nix` files.
6. Verify:
   - `nix build --no-link .#<name> .#default` exits 0.
   - Smoke-test the binary (`nix run .#<name> -- --version` or equivalent non-interactive CLI flag).
   - `python3 scripts/update.py --check <name>` reports `up-to-date` with no errors.
   - `nix flake check --no-build` prints `all checks passed!`.

## Commits & Presentation

- Use Conventional Commits: `feat(<pkg>): add <name>`, `fix(<pkg>): ...`, `chore: auto-update ...`, `docs: ...`, `refactor: ...`.
- One logical change per commit; include `packages/<name>.nix`, `flake.nix`, `scripts/update.py`, and `README.md` together when adding a package.
- Keep `README.md` user-facing: concise intro, sorted package tables (Local packages / Imported flakes), Usage, Auto-updating, Layout, and link to `CONTRIBUTING.md`.
- Formatting: run `nix fmt` (`nixfmt`) before finishing any Nix edit.

## References

- Human contributor checklist and PR guidelines: `CONTRIBUTING.md`.
- Auto-updater implementation and CI schedule: `scripts/update.py` and `.github/workflows/update.yml`.
