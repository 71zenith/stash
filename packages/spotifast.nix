{
  lib,
  pkgs,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "spotifast";
  version = "0.19.0";

  src = fetchurl {
    url = "https://github.com/crmne/spotifast/releases/download/v${finalAttrs.version}/spotifast-${finalAttrs.version}-x86_64.AppImage";
    hash = "sha256-H9EFRIUmNNP5bwqhJdOGdXogfVPNFxsa4PzffyeYiFs=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      dbus
      libpulseaudio
      pipewire
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/spotifast.desktop \
      $out/share/applications/spotifast.desktop
    install -Dm644 ${finalAttrs.contents}/spotifast.svg \
      $out/share/icons/hicolor/scalable/apps/spotifast.svg

    # Soloist only uses PipeWire if it finds client.conf in /usr/share/pipewire,
    # /etc/pipewire or $PIPEWIRE_CONFIG_DIR; otherwise it falls back to libpulse
    # and EQ/balance/visualizers get no audio.
    wrapProgram $out/bin/spotifast \
      --set-default PIPEWIRE_CONFIG_DIR "${pkgs.pipewire}/share/pipewire"
  '';

  meta = {
    description = "Native, fast Spotify client";
    homepage = "https://github.com/crmne/spotifast";
    changelog = "https://github.com/crmne/spotifast/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "spotifast";
  };
})
