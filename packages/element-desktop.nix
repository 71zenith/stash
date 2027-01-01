{
  lib,
  stdenvNoCC,
  fetchurl,
  buildFHSEnv,
  dpkg,
  sqlcipher,
  copyDesktopItems,
  makeDesktopItem,
}:

let
  pname = "element-desktop";
  version = "1.12.38";

  element-unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://packages.element.io/debian/pool/main/e/element-desktop/element-desktop_${version}_amd64.deb";
      hash = "sha256-wuhV9gQESmn7qWFwADEFHdcFLnutQey0DTHFbJH/FYM=";
    };

    nativeBuildInputs = [ dpkg ];

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out"
      dpkg-deb -x "$src" "$out"

      runHook postInstall
    '';
  };

  elementFhs = buildFHSEnv {
    name = "${pname}-${version}";

    targetPkgs =
      pkgs: with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        cairo
        cups
        dbus
        expat
        fontconfig
        gdk-pixbuf
        glib
        gtk3
        libGL
        libdrm
        libgbm
        libnotify
        libpulseaudio
        libsecret
        libx11
        libxcb
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libxi
        libxkbcommon
        libxrandr
        libxrender
        libxshmfence
        libxtst
        mesa
        nspr
        nss
        pango
        pipewire
        sqlcipher
        systemdLibs
        wayland
        xdg-utils
      ];

    runScript = "/bin/sh";

    extraBwrapArgs = [
      "--ro-bind"
      "${element-unwrapped}/opt/Element"
      "/opt/Element"
    ];

    profile = ''
      export LD_PRELOAD="${sqlcipher}/lib/libsqlcipher.so''${LD_PRELOAD:+:$LD_PRELOAD}"
    '';
  };

  desktopItems = [
    (makeDesktopItem {
      name = "element-desktop";
      exec = "element-desktop %u";
      icon = "element-desktop";
      desktopName = "Element";
      genericName = "Matrix Client";
      comment = "Matrix client for desktop";
      categories = [
        "Network"
        "InstantMessaging"
        "Chat"
      ];
      startupWMClass = "Element";
      mimeTypes = [
        "x-scheme-handler/element"
        "x-scheme-handler/io.element.desktop"
      ];
    })
  ];
in
stdenvNoCC.mkDerivation {
  inherit pname version desktopItems;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ copyDesktopItems ];

  installPhase = ''
        runHook preInstall

        mkdir -p "$out/bin" "$out/share/icons"
        cat > "$out/bin/element-desktop" <<EOF
    #!/bin/sh
    wl_flags=""
    if [ -n "\''${NIXOS_OZONE_WL:-}" ] && [ -n "\''${WAYLAND_DISPLAY:-}" ]; then
      wl_flags="--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true"
    fi
    exec ${elementFhs}/bin/${pname}-${version} -c "exec /opt/Element/element-desktop \$wl_flags \"\\\$@\"" _ "\$@"
    EOF
        chmod +x "$out/bin/element-desktop"

        if [ -d "${element-unwrapped}/usr/share/icons/hicolor" ]; then
          cp -r "${element-unwrapped}/usr/share/icons/hicolor" "$out/share/icons/"
        fi

        runHook postInstall
  '';

  meta = {
    description = "Matrix client for desktop (official .deb)";
    homepage = "https://element.io/";
    changelog = "https://github.com/element-hq/element-web/blob/v${version}/CHANGELOG.md";
    license = lib.licenses.agpl3Plus;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "element-desktop";
  };
}
