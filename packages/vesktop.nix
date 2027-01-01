{
  lib,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "vesktop";
  version = "1.7.3";

  src = fetchurl {
    url = "https://github.com/Vencord/Vesktop/releases/download/v${finalAttrs.version}/Vesktop-${finalAttrs.version}.AppImage";
    hash = "sha256-J0sNm9GkQIrsVXnwuld8TvoUYQyrCGlDsmYMyTfX7+M=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      libnotify
      libpulseaudio
      libsecret
      libx11
      libxrandr
      libxt
      libxtst
      pipewire
      systemdLibs
    ];

  extraInstallCommands = ''
    if [ -f "${finalAttrs.contents}/vesktop.desktop" ]; then
      install -Dm644 "${finalAttrs.contents}/vesktop.desktop" \
        "$out/share/applications/vesktop.desktop"
      substituteInPlace "$out/share/applications/vesktop.desktop" \
        --replace-fail 'Exec=AppRun %U' 'Exec=vesktop %U'
    fi

    if [ -d "${finalAttrs.contents}/usr/share/icons/hicolor" ]; then
      mkdir -p "$out/share/icons"
      cp -r "${finalAttrs.contents}/usr/share/icons/hicolor" "$out/share/icons/"
    elif [ -f "${finalAttrs.contents}/vesktop.png" ]; then
      install -Dm644 "${finalAttrs.contents}/vesktop.png" \
        "$out/share/icons/hicolor/512x512/apps/vesktop.png"
    fi

    wrapProgram "$out/bin/vesktop" \
      --add-flags "--no-sandbox" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
  '';

  meta = {
    description = "Alternative Discord client with Vencord built-in";
    homepage = "https://github.com/Vencord/Vesktop";
    changelog = "https://github.com/Vencord/Vesktop/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "vesktop";
  };
})
