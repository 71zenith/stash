{
  lib,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "logseq";
  version = "2.0.4";

  src = fetchurl {
    url = "https://github.com/logseq/logseq/releases/download/${finalAttrs.version}/Logseq-linux-x86_64-${finalAttrs.version}.AppImage";
    hash = "sha256-PUcMK4t2W8vDYysLiAHz97KkFREoOqpDTNkqmpV0jHs=";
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
    install -Dm644 "${finalAttrs.contents}/logseq.desktop" "$out/share/applications/logseq.desktop"
    substituteInPlace "$out/share/applications/logseq.desktop" \
      --replace-fail 'Exec=AppRun %U' 'Exec=logseq %U'

    install -Dm644 "${finalAttrs.contents}/logseq.png" "$out/share/icons/hicolor/512x512/apps/logseq.png"

    wrapProgram "$out/bin/logseq" \
      --add-flags "--no-sandbox" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
  '';

  meta = {
    description = "Privacy-first, open-source platform for knowledge management and collaboration";
    homepage = "https://logseq.com/";
    changelog = "https://github.com/logseq/logseq/releases/tag/${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "logseq";
  };
})
