{
  description = "stash: prebuilt upstream Linux binaries and curated app flakes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mako-flake = {
      url = "github:71zenith/mako-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      helium,
      zen-browser,
      mako-flake,
      ...
    }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      packageNames = [
        "antigravity-hub"
        "antigravity-cli"
        "amethyst-mod-manager"
        "calibre"
        "claude-code"
        "element-desktop"
        "floorp"
        "lmstudio"
        "logseq"
        "notion-electron"
        "obsidian"
        "spotifast"
        "vesktop"
        "leaf"
        "neomacs"
        "modrinth"
        "opencode-desktop"
        "opencode"
        "heroic"
        "helium"
        "zen-browser"
        "mako-renderer"
      ];

      mkPackages =
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };

          packages = {
            antigravity-hub = pkgs.callPackage ./packages/antigravity-hub.nix { };
            antigravity-cli = pkgs.callPackage ./packages/antigravity-cli.nix { };
            amethyst-mod-manager = pkgs.callPackage ./packages/amethyst-mod-manager.nix { };
            calibre = pkgs.callPackage ./packages/calibre.nix { };
            claude-code = pkgs.callPackage ./packages/claude-code.nix { };
            element-desktop = pkgs.callPackage ./packages/element-desktop.nix { };
            floorp = pkgs.callPackage ./packages/floorp.nix { };
            lmstudio = pkgs.callPackage ./packages/lmstudio.nix { };
            logseq = pkgs.callPackage ./packages/logseq.nix { };
            notion-electron = pkgs.callPackage ./packages/notion-electron.nix { };
            obsidian = pkgs.callPackage ./packages/obsidian.nix { };
            spotifast = pkgs.callPackage ./packages/spotifast.nix { };
            vesktop = pkgs.callPackage ./packages/vesktop.nix { };
            leaf = pkgs.callPackage ./packages/leaf.nix { };
            neomacs = pkgs.callPackage ./packages/neomacs.nix { };
            modrinth = pkgs.callPackage ./packages/modrinth.nix { };
            opencode-desktop = pkgs.callPackage ./packages/opencode-desktop.nix { };
            opencode = pkgs.callPackage ./packages/opencode.nix { };
            heroic = pkgs.callPackage ./packages/heroic.nix { };

            helium = helium.packages.${system}.default;
            zen-browser = zen-browser.packages.${system}.default;
            mako-renderer = mako-flake.packages.${system}.mako-renderer;
          };
        in
        packages
        // {
          default = pkgs.symlinkJoin {
            name = "stash";
            paths = builtins.attrValues packages;
            ignoreCollisions = true;
          };
        };
    in
    {
      packages = forAllSystems mkPackages;

      apps = forAllSystems (
        system:
        let
          packages = self.packages.${system};
          mkApp = name: package: {
            type = "app";
            program = nixpkgs.lib.getExe package;
            meta.description = package.meta.description or name;
          };
        in
        nixpkgs.lib.genAttrs packageNames (name: mkApp name packages.${name})
      );

      overlays.default = final: _prev: {
        stash = self.packages.${final.stdenv.hostPlatform.system};
      };

      nixosModules.default =
        {
          pkgs,
          lib,
          ...
        }:
        let
          system = pkgs.stdenv.hostPlatform.system;
          packages = self.packages.${system};
        in
        {
          environment.systemPackages = map (name: packages.${name}) (
            lib.filter (name: builtins.hasAttr name packages) packageNames
          );
        };

      formatter = forAllSystems (system: (import nixpkgs { inherit system; }).nixfmt);
    };
}
