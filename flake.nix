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
        "amethyst-mod-manager"
        "antigravity-cli"
        "antigravity-hub"
        "calibre"
        "claude-code"
        "element-desktop"
        "floorp"
        "helium"
        "heroic"
        "leaf"
        "lmstudio"
        "logseq"
        "mako-renderer"
        "modrinth"
        "neomacs"
        "notion-electron"
        "obsidian"
        "opencode"
        "opencode-desktop"
        "spotifast"
        "vesktop"
        "zen-browser"
      ];

      mkPackages =
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };

          packages = {
            amethyst-mod-manager = pkgs.callPackage ./packages/amethyst-mod-manager.nix { };
            antigravity-cli = pkgs.callPackage ./packages/antigravity-cli.nix { };
            antigravity-hub = pkgs.callPackage ./packages/antigravity-hub.nix { };
            calibre = pkgs.callPackage ./packages/calibre.nix { };
            claude-code = pkgs.callPackage ./packages/claude-code.nix { };
            element-desktop = pkgs.callPackage ./packages/element-desktop.nix { };
            floorp = pkgs.callPackage ./packages/floorp.nix { };
            heroic = pkgs.callPackage ./packages/heroic.nix { };
            leaf = pkgs.callPackage ./packages/leaf.nix { };
            lmstudio = pkgs.callPackage ./packages/lmstudio.nix { };
            logseq = pkgs.callPackage ./packages/logseq.nix { };
            modrinth = pkgs.callPackage ./packages/modrinth.nix { };
            neomacs = pkgs.callPackage ./packages/neomacs.nix { };
            notion-electron = pkgs.callPackage ./packages/notion-electron.nix { };
            obsidian = pkgs.callPackage ./packages/obsidian.nix { };
            opencode = pkgs.callPackage ./packages/opencode.nix { };
            opencode-desktop = pkgs.callPackage ./packages/opencode-desktop.nix { };
            spotifast = pkgs.callPackage ./packages/spotifast.nix { };
            vesktop = pkgs.callPackage ./packages/vesktop.nix { };

            helium = helium.packages.${system}.default;
            mako-renderer = mako-flake.packages.${system}.mako-renderer;
            zen-browser = zen-browser.packages.${system}.default;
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
          ...
        }:
        let
          system = pkgs.stdenv.hostPlatform.system;
          packages = self.packages.${system};
        in
        {
          environment.systemPackages = map (name: packages.${name}) packageNames;
        };

      formatter = forAllSystems (system: (import nixpkgs { inherit system; }).nixfmt);
    };
}
