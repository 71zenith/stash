{
  lib,
  stdenvNoCC,
  fetchurl,
  buildFHSEnv,
  makeDesktopItem,
  copyDesktopItems,
}:

let
  pname = "calibre";
  version = "9.22.0";

  src = fetchurl {
    url = "https://github.com/kovidgoyal/calibre/releases/download/v${version}/calibre-${version}-x86_64.txz";
    hash = "sha256-uEdrcPiqQSjoONczuI0fwe6APO3LHArR1DnJzYQyYw8=";
  };

  calibre-unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version src;

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;
    dontPatchShebangs = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/opt/calibre"
      tar -xJf "$src" -C "$out/opt/calibre"

      runHook postInstall
    '';
  };

  # All user-facing binaries from the official tarball
  calibreBinaries = [
    "calibre"
    "calibre-complete"
    "calibre-customize"
    "calibre-debug"
    "calibre-parallel"
    "calibre-server"
    "calibre-smtp"
    "calibredb"
    "ebook-convert"
    "ebook-device"
    "ebook-edit"
    "ebook-meta"
    "ebook-polish"
    "ebook-viewer"
    "fetch-ebook-metadata"
    "lrf2lrs"
    "lrfviewer"
    "lrs2lrf"
    "markdown-calibre"
    "web2disk"
  ];

  calibreFhs = buildFHSEnv {
    name = "${pname}-${version}";

    targetPkgs =
      pkgs: with pkgs; [
        alsa-lib
        at-spi2-core
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        glib
        gtk3
        harfbuzz
        libGL
        libdrm
        libgbm
        libjpeg
        libnotify
        libpng
        libpulseaudio
        libsecret
        libusb1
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
        systemdLibs
        wayland
        xcb-util-cursor
        xdg-utils
        zlib
      ];

    runScript = "/bin/sh";

    extraBwrapArgs = [
      "--ro-bind"
      "${calibre-unwrapped}/opt/calibre"
      "/opt/calibre"
    ];

    profile = ''
      export QTWEBENGINE_CHROMIUM_FLAGS="''${QTWEBENGINE_CHROMIUM_FLAGS:---disable-gpu}"
      export CALIBRE_NO_NATIVE_FILEDIALOGS="''${CALIBRE_NO_NATIVE_FILEDIALOGS:-0}"
    '';
  };

  desktopItems = [
    (makeDesktopItem {
      name = "calibre-gui";
      desktopName = "calibre";
      genericName = "E-book library management";
      comment = "E-book library management: Convert, view, share, catalogue all your e-books";
      exec = "calibre %U";
      icon = "calibre-gui";
      categories = [
        "Office"
        "Viewer"
      ];
      mimeTypes = [
        "application/epub+zip"
        "application/x-mobipocket-ebook"
        "application/vnd.amazon.ebook"
        "application/x-cbz"
        "application/x-cbr"
        "application/pdf"
      ];
      startupWMClass = "calibre-gui";
    })
    (makeDesktopItem {
      name = "calibre-ebook-viewer";
      desktopName = "E-book viewer";
      genericName = "Viewer for E-books";
      comment = "Viewer for E-books in all the major formats";
      exec = "ebook-viewer %f";
      icon = "calibre-viewer";
      categories = [
        "Graphics"
        "Viewer"
      ];
      mimeTypes = [
        "application/epub+zip"
        "application/x-mobipocket-ebook"
        "application/vnd.amazon.ebook"
        "application/x-cbz"
        "application/x-cbr"
      ];
      startupWMClass = "calibre-ebook-viewer";
    })
    (makeDesktopItem {
      name = "calibre-ebook-edit";
      desktopName = "Edit book";
      genericName = "E-book editor";
      comment = "Edit E-books in EPUB and AZW3 formats";
      exec = "ebook-edit %f";
      icon = "calibre-ebook-edit";
      categories = [
        "Office"
        "Publishing"
      ];
      mimeTypes = [
        "application/epub+zip"
        "application/vnd.amazon.ebook"
      ];
      startupWMClass = "calibre-ebook-edit";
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

        mkdir -p "$out/bin"
        for bin in ${lib.concatStringsSep " " calibreBinaries}; do
          if [ -e "${calibre-unwrapped}/opt/calibre/$bin" ]; then
            target="/opt/calibre/$bin"
          else
            target="/opt/calibre/bin/$bin"
          fi
          cat > "$out/bin/$bin" <<EOF
    #!/bin/sh
    exec ${calibreFhs}/bin/${pname}-${version} -c 'exec "$target" "\$@"' _ "\$@"
    EOF
          chmod +x "$out/bin/$bin"
        done

        install -Dm644 "${calibre-unwrapped}/opt/calibre/resources/images/lt.png" \
          "$out/share/icons/hicolor/256x256/apps/calibre-gui.png"
        install -Dm644 "${calibre-unwrapped}/opt/calibre/resources/images/viewer.png" \
          "$out/share/icons/hicolor/256x256/apps/calibre-viewer.png"
        install -Dm644 "${calibre-unwrapped}/opt/calibre/resources/images/lt.png" \
          "$out/share/icons/hicolor/256x256/apps/calibre-ebook-edit.png"

        runHook postInstall
  '';

  meta = {
    description = "Comprehensive e-book software (official prebuilt binary)";
    homepage = "https://calibre-ebook.com";
    changelog = "https://github.com/kovidgoyal/calibre/releases/tag/v${version}";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "calibre";
  };
}
