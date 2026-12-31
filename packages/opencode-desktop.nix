{
  lib,
  pkgs,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "opencode-desktop";
  version = "2.7.0";

  src = fetchurl {
    url = "https://github.com/anomalyco/opencode/releases/download/v${finalAttrs.version}/opencode-desktop-linux-x86_64.AppImage";
    hash = "sha256-v4D6YtyK75C4apoYkZHQSWbDNrh247uTjisd9bM1+W8=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      dav1d
      libdrm
      libgbm
      libheif
      libnotify
      libpulseaudio
      libsecret
      libxkbcommon
      pipewire
      systemdLibs
      vulkan-loader
      wayland
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/usr/share/applications/ai.opencode.desktop.desktop \
      $out/share/applications/ai.opencode.desktop.desktop
    substituteInPlace $out/share/applications/ai.opencode.desktop.desktop \
      --replace-fail 'Exec=opencode %u' 'Exec=opencode-desktop %u'

    install -Dm644 ${finalAttrs.contents}/usr/share/icons/hicolor/512x512/apps/opencode.png \
      $out/share/icons/hicolor/512x512/apps/opencode.png

    wrapProgram $out/bin/opencode-desktop \
      --set OPENCODE_DISABLE_AUTOUPDATE true
  '';

  meta = {
    description = "OpenCode desktop application";
    homepage = "https://opencode.ai";
    changelog = "https://github.com/anomalyco/opencode/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode-desktop";
  };
})
