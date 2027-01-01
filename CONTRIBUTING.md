# Contributing

This repository packages prebuilt upstream Linux binaries (`x86_64-linux`) alongside a few imported community flakes, with daily automated updates via GitHub Actions.

## Adding a Package

1. **Choose the right packaging format** (always prefer official prebuilt binaries over building from source):
   - **Standard SquashFS AppImage**: `appimageTools.wrapType2` (e.g. `packages/heroic.nix`, `packages/spotifast.nix`).
   - **DwarFS / sharun AppImage**: extract with `pkgs.dwarfs` (`dwarfsextract`) and wrap `AppRun` with `dontStrip`, `dontPatchELF`, `dontPatchShebangs` (e.g. `packages/amethyst-mod-manager.nix`).
   - **Self-contained tarball or `.deb` (Qt/Electron/WebEngine)**: unpack to `/opt/<app>` and wrap with `pkgs.buildFHSEnv` (e.g. `packages/calibre.nix`, `packages/element-desktop.nix`, `packages/obsidian.nix`).
   - **Firefox-based tarball**: `autoPatchelfHook` + `patchelfUnstable` (`--no-clobber-old-sections`) + `pkgs.wrapFirefox` (e.g. `packages/floorp.nix`).
   - **Standalone native binary / `.zst` / CLI tarball**: `stdenvNoCC.mkDerivation` + `autoPatchelfHook` + `versionCheckHook` (set `dontStrip = true` for Bun-bundled binaries, and isolate `HOME`/`TMPDIR`/`XDG_*` when running `installShellCompletion`, e.g. `packages/antigravity-cli.nix`, `packages/claude-code.nix`, `packages/opencode.nix`).
   - **Existing community flake**: add it as an input in `flake.nix` with `inputs.nixpkgs.follows = "nixpkgs";`.
2. **Cross-check `nixpkgs`** for runtime dependencies, `LD_LIBRARY_PATH` / `PATH` helpers, environment variables, update-disable flags, and patches that still apply to the prebuilt binary.
3. **Wire it up**:
   - Create `packages/<name>.nix` with plain string literals for `version`, `url`, and `hash` (required by `scripts/update.py`).
   - Register `<name>` in both `packageNames` and `packages` in `flake.nix`.
   - Add an entry in `scripts/update.py`.
   - Add a row (alphabetically) in `README.md`.
4. **Verify locally**:
   ```sh
   git add -N packages/<name>.nix
   python3 scripts/update.py <name>   # populates lib.fakeHash automatically
   nix fmt flake.nix packages/*.nix
   nix build --no-link .#<name> .#default
   nix run .#<name> -- --version   # or another non-interactive smoke test
   python3 scripts/update.py --check <name>
   nix flake check --no-build
   ```

## Commit Conventions

Use [Conventional Commits](https://www.conventionalcommits.org/):

- `feat(<pkg>): add <name>` — new package
- `fix(<pkg>): <summary>` — fix build, runtime deps, wrapper, or desktop entry
- `chore: auto-update flake inputs and packages` — automated updates from CI
- `docs: <summary>` — README, AGENTS.md, or CONTRIBUTING.md changes
- `refactor: <summary>` — structural cleanup without behavior changes

Keep each commit focused on one logical change. When adding a package, include the derivation, `flake.nix`, `scripts/update.py`, and `README.md` together.

## Auto-updating

[`.github/workflows/update.yml`](.github/workflows/update.yml) runs daily at `06:00 UTC` (and on `workflow_dispatch`):

1. `nix flake update` for imported flake inputs.
2. `python3 scripts/update.py` for local packages.
3. `nix flake check --no-build`.
4. Commits and pushes if anything changed.
