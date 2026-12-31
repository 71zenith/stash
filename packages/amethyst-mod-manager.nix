{
  lib,
  stdenvNoCC,
  fetchurl,
  dwarfs,
  makeWrapper,
  _7zz,
  bash,
  bubblewrap,
  cabextract,
  curl,
  ffmpeg-headless,
  fuse-overlayfs,
  glib,
  libarchive,
  me3,
  umu-launcher,
  util-linux,
  vgmstream,
  winetricks,
  xdg-utils,
}:

let
  runtimeInputs = [
    _7zz
    bash
    bubblewrap
    cabextract
    curl
    ffmpeg-headless
    fuse-overlayfs
    glib
    libarchive
    me3
    umu-launcher
    util-linux
    vgmstream
    winetricks
    xdg-utils
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "amethyst-mod-manager";
  version = "2.6.6";

  src = fetchurl {
    url = "https://github.com/ChrisDKN/Amethyst-Mod-Manager/releases/download/v${finalAttrs.version}/AmethystModManager-${finalAttrs.version}-x86_64.AppImage";
    hash = "sha256-Z/f6IJELULL50SBGKmTkSpMRo/khxSZqGN7lU7PIoDk=";
  };

  nativeBuildInputs = [
    dwarfs
    makeWrapper
  ];

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # The payload is a sharun/DwarFS bundle with its own dynamic loader and libc.
  # Stripping, patchelf, or rewriting shebangs inside it will break sharun.
  dontStrip = true;
  dontPatchELF = true;
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall

    appdir="$out/libexec/amethyst-mod-manager"
    mkdir -p "$appdir"
    dwarfsextract -i "$src" -O auto -o "$appdir" --stdout-progress=false 2>/dev/null || \
      dwarfsextract -i "$src" -O auto -o "$appdir"

    share="$appdir/share/amethyst-mod-manager"

    # Match nixpkgs: point protontricks helper at Nix-provided winetricks/cabextract
    # instead of downloading them at runtime.
    substituteInPlace "$share/Utils/wine/protontricks.py" \
      --replace-fail '_get_tools_dir() / "winetricks"' 'Path("${lib.getExe winetricks}")' \
      --replace-fail '_get_tools_dir() / "cabextract"' 'Path("${lib.getExe cabextract}")'

    # Match nixpkgs: register nxm:// links against the stable binary name in PATH.
    substituteInPlace "$share/Nexus/nxm_handler.py" \
      --replace-fail \
        "f'{cls._quote_if_needed(exe)} {cls._quote_if_needed(script)} --nxm %u'" \
        "'amethyst-mod-manager --nxm %u'"

    # Match nixpkgs: disable in-app update banners by default (managed by flake/CI).
    substituteInPlace "$share/Utils/ui/config.py" \
      --replace-fail \
        $'def load_update_notifications() -> bool:\n    """Whether to show the app-update banner on startup (default True)."""\n    path = get_ui_config_path()\n    if not path.is_file():\n        return True\n    try:\n        parser = _read_ini(path)\n        return parser.getboolean(_UPDATES_SECTION, "update_notifications",\n                                 fallback=True)\n    except Exception:\n        return True' \
        $'def load_update_notifications() -> bool:\n    """Whether to show the app-update banner on startup (default False)."""\n    path = get_ui_config_path()\n    if not path.is_file():\n        return False\n    try:\n        parser = _read_ini(path)\n        return parser.getboolean(_UPDATES_SECTION, "update_notifications",\n                                 fallback=False)\n    except Exception:\n        return False'

    # Desktop entry and icon
    install -Dm644 "$appdir/mod-manager.desktop" \
      "$out/share/applications/amethyst-mod-manager.desktop"
    substituteInPlace "$out/share/applications/amethyst-mod-manager.desktop" \
      --replace-fail 'Exec=mod-manager %u' 'Exec=amethyst-mod-manager %u'

    install -Dm644 "$appdir/share/icons/hicolor/256x256/apps/mod-manager.png" \
      "$out/share/icons/hicolor/256x256/apps/mod-manager.png"

    makeWrapper "$appdir/AppRun" "$out/bin/amethyst-mod-manager" \
      --unset APPIMAGE \
      --suffix PATH : "${lib.makeBinPath runtimeInputs}"

    runHook postInstall
  '';

  meta = {
    description = "Linux native mod manager for a variety of games";
    homepage = "https://github.com/ChrisDKN/Amethyst-Mod-Manager";
    changelog = "https://github.com/ChrisDKN/Amethyst-Mod-Manager/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "amethyst-mod-manager";
  };
})
