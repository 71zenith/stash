{
  lib,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "notion-electron";
  version = "2.5.0";

  src = fetchurl {
    url = "https://github.com/anechunaev/notion-electron/releases/download/v${finalAttrs.version}/Notion_Electron-${finalAttrs.version}-x86_64.AppImage";
    hash = "sha256-lWP0M7vvt+Jo2nkVUHC3a/c4w1+nYpn1KYsQlpUZWto=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      libnotify
      libpulseaudio
      libsecret
      pipewire
      systemdLibs
    ];

  extraInstallCommands = ''
    install -Dm644 "${finalAttrs.contents}/notion-electron.desktop" \
      "$out/share/applications/notion-electron.desktop"
    substituteInPlace "$out/share/applications/notion-electron.desktop" \
      --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=notion-electron %U'

    if [ -d "${finalAttrs.contents}/usr/share/icons/hicolor" ]; then
      mkdir -p "$out/share/icons"
      cp -r "${finalAttrs.contents}/usr/share/icons/hicolor" "$out/share/icons/"
    elif [ -f "${finalAttrs.contents}/notion-electron.png" ]; then
      install -Dm644 "${finalAttrs.contents}/notion-electron.png" \
        "$out/share/icons/hicolor/256x256/apps/notion-electron.png"
    fi

    wrapProgram "$out/bin/notion-electron" \
      --add-flags "--no-sandbox" \
      --add-flags "--disable-update-functionality" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';

  meta = {
    description = "Enhanced Notion Desktop client for Linux";
    homepage = "https://github.com/anechunaev/notion-electron";
    changelog = "https://github.com/anechunaev/notion-electron/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "notion-electron";
  };
})
