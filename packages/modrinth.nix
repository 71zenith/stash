{
  lib,
  fetchurl,
  appimageTools,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "modrinth";
  version = "0.25.1";

  src = fetchurl {
    url = "https://github.com/modrinth/code/releases/download/v${finalAttrs.version}/Modrinth.App_${finalAttrs.version}_amd64.AppImage";
    hash = "sha256-CJP9yXF/FxBOwhfjREGOhWWl2ddEfjynWqIfIRqYvT8=";
  };

  extraPkgs =
    pkgs: with pkgs; [
      bubblewrap
      flite
      libGL
      libjack2
      libnotify
      libpulseaudio
      libsecret
      libxkbcommon
      libxxf86vm
      pipewire
      udev
      vulkan-loader
      wayland
      xdg-dbus-proxy
      xrandr
    ];

  extraInstallCommands = ''
    install -Dm644 "${finalAttrs.contents}/Modrinth App.desktop" \
      $out/share/applications/modrinth.desktop
    substituteInPlace $out/share/applications/modrinth.desktop \
      --replace-fail 'Exec=ModrinthApp' 'Exec=modrinth %U'

    install -Dm644 "${finalAttrs.contents}/Modrinth App.png" \
      $out/share/icons/hicolor/256x256/apps/ModrinthApp.png
  '';

  meta = {
    description = "Modrinth App launcher and mod manager";
    homepage = "https://modrinth.com/app";
    changelog = "https://github.com/modrinth/code/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      gpl3Plus
      unfreeRedistributable
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "modrinth";
  };
})
