{
  lib,
  pkgs,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "antigravity-hub";
  executableName = "antigravity";
  version = "2.43.1";

  src = fetchurl {
    name = "Antigravity-${finalAttrs.version}.AppImage";
    url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${finalAttrs.version}-4643048328658944/linux-x64/Antigravity.AppImage";
    hash = "sha256-MzOS4QKEC5lW0CZN4MLBzLnCo38wM9NuAMXcRdQOZ+E=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      libGL
      libnotify
      libpulseaudio
      libsecret
      libxshmfence
      pipewire
      systemdLibs
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/antigravity-app.desktop \
      $out/share/applications/antigravity-app.desktop
    substituteInPlace $out/share/applications/antigravity-app.desktop \
      --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=antigravity %U'

    install -Dm644 ${finalAttrs.contents}/usr/share/icons/hicolor/512x512/apps/antigravity-app.png \
      $out/share/icons/hicolor/512x512/apps/antigravity-app.png

    wrapProgram $out/bin/antigravity \
      --add-flags "--no-sandbox" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';

  meta = {
    description = "Desktop environment for managing multiple autonomous agents across independent projects";
    homepage = "https://antigravity.google";
    downloadPage = "https://antigravity.google/download";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "antigravity";
  };
})
