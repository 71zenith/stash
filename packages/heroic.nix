{
  lib,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "heroic";
  version = "2.22.4";

  src = fetchurl {
    url = "https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/releases/download/v${finalAttrs.version}/Heroic-${finalAttrs.version}-linux-x86_64.AppImage";
    hash = "sha256-FmT8PI50YyXwSScycqDq5af2U70+tFNMLiom75AIbpk=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      cabextract
      curl
      libnotify
      libpulseaudio
      libsecret
      pipewire
      rsync
      systemdLibs
      umu-launcher
      unzip
      # winetricks and heroic look for `7z`
      (runCommand "7zz-compat" { } ''
        mkdir -p $out/bin
        ln -s ${lib.getExe _7zz} $out/bin/7z
        ln -s ${lib.getExe _7zz} $out/bin/7za
        ln -s ${lib.getExe _7zz} $out/bin/7zz
      '')
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/heroic.desktop \
      $out/share/applications/heroic.desktop
    substituteInPlace $out/share/applications/heroic.desktop \
      --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=heroic %U'

    mkdir -p $out/share/icons
    cp -r ${finalAttrs.contents}/usr/share/icons/hicolor $out/share/icons/

    wrapProgram $out/bin/heroic \
      --add-flags "--no-sandbox" \
      --add-flags "\''${WAYLAND_DISPLAY:+--enable-features=WaylandWindowDecorations --enable-wayland-ime=true}"
  '';

  meta = {
    description = "Native GOG, Epic, and Amazon Games Launcher for Linux, Windows and Mac";
    homepage = "https://heroicgameslauncher.com/";
    changelog = "https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "heroic";
  };
})
