# stash

Prebuilt upstream Linux binaries (`x86_64-linux`) packaged for NixOS, plus
selected community flakes consolidated in one place. Auto-updated daily via
GitHub Actions so packages stay close to upstream without local source builds.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Auto-update](https://img.shields.io/badge/auto--update-daily%2006%3A00%20UTC-informational)](.github/workflows/update.yml)
[![Platform](https://img.shields.io/badge/platform-x86__64--linux-lightgrey)](#packages)

## Packages

### Local prebuilt packages

| Package | Description | Format | Upstream |
| :--- | :--- | :--- | :--- |
| `amethyst-mod-manager` | Linux native mod manager for a variety of games | DwarFS AppImage | [ChrisDKN/Amethyst-Mod-Manager](https://github.com/ChrisDKN/Amethyst-Mod-Manager) |
| `antigravity-cli` | Google's TUI agent client (`agy`, unfree) | Tarball | [antigravity.google](https://antigravity.google) |
| `antigravity-hub` | Google Antigravity Hub desktop app (unfree) | AppImage | [antigravity.google](https://antigravity.google) |
| `calibre` | E-book manager, viewer, and editor | Tarball (`buildFHSEnv`) | [kovidgoyal/calibre](https://github.com/kovidgoyal/calibre) |
| `claude-code` | Anthropic Claude Code CLI (unfree) | `.zst` binary | [anthropics/claude-code](https://github.com/anthropics/claude-code) |
| `element-desktop` | Matrix client for desktop | `.deb` (`buildFHSEnv`) | [element.io](https://element.io) |
| `floorp` | Firefox-based browser (`wrapFirefox`) | Tarball | [Floorp-Projects/Floorp](https://github.com/Floorp-Projects/Floorp) |
| `heroic` | GOG, Epic, and Amazon Games launcher | AppImage | [Heroic-Games-Launcher](https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher) |
| `leaf` | Keyboard-first PDF, EPUB, and CBZ reader | AppImage | [71zenith/leaf](https://github.com/71zenith/leaf) |
| `lmstudio` | Local LLM desktop app & `lms` CLI (unfree) | AppImage | [lmstudio.ai](https://lmstudio.ai) |
| `logseq` | Knowledge management & note-taking app | AppImage | [logseq/logseq](https://github.com/logseq/logseq) |
| `modrinth` | Modrinth App launcher and mod manager | AppImage | [modrinth/code](https://github.com/modrinth/code) |
| `neomacs` | GPU-powered Emacs written in Rust | AppImage | [eval-exec/neomacs](https://github.com/eval-exec/neomacs) |
| `notion-electron` | Enhanced Notion desktop client for Linux | AppImage | [anechunaev/notion-electron](https://github.com/anechunaev/notion-electron) |
| `obsidian` | Markdown knowledge base & `obsidian-cli` (non-free) | Tarball (`buildFHSEnv`) | [obsidian.md](https://obsidian.md) |
| `opencode` | OpenCode CLI agent | Tarball | [anomalyco/opencode](https://github.com/anomalyco/opencode) |
| `opencode-desktop` | OpenCode desktop application | AppImage | [anomalyco/opencode](https://github.com/anomalyco/opencode) |
| `spotifast` | Native Spotify client | AppImage | [crmne/spotifast](https://github.com/crmne/spotifast) |
| `vesktop` | Discord client with Vencord built-in | AppImage | [Vencord/Vesktop](https://github.com/Vencord/Vesktop) |

### Imported flakes

| Package | Upstream Flake |
| :--- | :--- |
| `helium` | [`oxcl/nix-flake-helium-browser`](https://github.com/oxcl/nix-flake-helium-browser) |
| `mako-renderer` | [`71zenith/mako-flake`](https://github.com/71zenith/mako-flake) |
| `zen-browser` | [`0xc000022070/zen-browser-flake`](https://github.com/0xc000022070/zen-browser-flake) |

`default` is a `symlinkJoin` of all packages.

## Usage

Run a package directly:

```sh
nix run .#opencode
nix run .#floorp
nix run .#calibre
```

Install individual packages in a NixOS flake:

```nix
{
  inputs.stash = {
    url = "github:71zenith/stash";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, stash, ... }: {
    nixosConfigurations.<hostname> = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ({ pkgs, ... }: let
          s = stash.packages.${pkgs.stdenv.hostPlatform.system};
        in {
          environment.systemPackages = [
            s.calibre
            s.floorp
            s.opencode
            s.zen-browser
          ];
        })
      ];
    };
  };
}
```

Or use the overlay (`pkgs.stash.<pkg>`) or install everything via the NixOS module:

```nix
nixpkgs.overlays = [ stash.overlays.default ];
# or:
stash.nixosModules.default
```

> **Note:** `stash` evaluates `nixpkgs` with `config.allowUnfree = true` so
> unfree/non-free prebuilt apps (`antigravity-*`, `claude-code`, `lmstudio`,
> `obsidian`) work out of the box.

## Auto-updating

[`.github/workflows/update.yml`](.github/workflows/update.yml) runs daily at
`06:00 UTC` (and manually via `workflow_dispatch`):

1. Runs `nix flake update` for imported flake inputs (`nixpkgs`, `helium`,
   `mako-flake`, `zen-browser`).
2. Runs `python3 scripts/update.py` for all local packages:
   - GitHub Releases API for `amethyst-mod-manager`, `calibre`, `floorp`,
     `heroic`, `leaf`, `logseq`, `modrinth`, `neomacs`, `notion-electron`,
     `obsidian`, `opencode`, `opencode-desktop`, `spotifast`, and `vesktop` (uses asset `digest` when
     provided, otherwise streams the download to compute `sha256`).
   - `antigravity-cli` manifest JSON (`sha512`) and `antigravity-hub` download page (`sha256`).
   - `claude-code` manifest JSON (`sha256`), `lmstudio` download redirect
     (`sha256`), and `element-desktop` Debian pool (`sha256`).
3. If anything changed, checks Nix formatting and runs
   `nix flake check --no-build`, then commits and pushes.

Run locally:

```sh
python3 scripts/update.py --check          # dry-run all packages
python3 scripts/update.py                  # update all packages
python3 scripts/update.py heroic opencode  # update specific packages
```

## Layout

```text
.
├── .github/workflows/update.yml   # daily flake + package updater
├── packages/                      # one Nix expression per local package
├── scripts/update.py              # stdlib-only updater script
├── flake.nix                      # packages, apps, overlay, NixOS module, formatter
├── AGENTS.md                      # operational rules for coding agents
├── CONTRIBUTING.md                # package-adding and commit guidelines
├── LICENSE                        # MIT license
└── README.md
```

## License

MIT — see [LICENSE](LICENSE). Individual packages retain their respective
upstream licenses (see each package's `meta.license`).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for packaging patterns, verification
steps, and commit conventions. For coding agents, see [AGENTS.md](AGENTS.md).
