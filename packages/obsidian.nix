{
  lib,
  stdenvNoCC,
  fetchurl,
  buildFHSEnv,
  asar,
  copyDesktopItems,
  makeDesktopItem,
  imagemagick,
}:

let
  pname = "obsidian";
  version = "1.16.2";

  obsidian-unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://github.com/obsidianmd/obsidian-releases/releases/download/v${version}/obsidian-${version}.tar.gz";
      hash = "sha256-Isn7J0fOfJYOAwCHzD1vwqHkQCoJ/bguwTFIWjSFJ70=";
    };

    nativeBuildInputs = [ asar ];

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/opt/obsidian"
      cp -r ./* "$out/opt/obsidian/"

      # Match nixpkgs: mark app:// scheme corsEnabled to fix the internal PDF viewer.
      asar extract "$out/opt/obsidian/resources/app.asar" app-src
      substituteInPlace app-src/main.js \
        --replace-fail "supportFetchAPI: true," "supportFetchAPI: true, corsEnabled: true,"
      asar pack app-src "$out/opt/obsidian/resources/app.asar"

      runHook postInstall
    '';
  };

  icon = fetchurl {
    url = "https://obsidian.md/images/obsidian-logo-gradient.svg";
    hash = "sha256-EZsBuWyZ9zYJh0LDKfRAMTtnY70q6iLK/ggXlplDEoA=";
  };

  obsidianFhs = buildFHSEnv {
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
        systemdLibs
        wayland
        xdg-utils
      ];

    runScript = "/bin/sh";

    extraBwrapArgs = [
      "--ro-bind"
      "${obsidian-unwrapped}/opt/obsidian"
      "/opt/obsidian"
    ];
  };

  desktopItems = [
    (makeDesktopItem {
      name = "md.obsidian.Obsidian";
      desktopName = "Obsidian";
      startupWMClass = "md.obsidian.Obsidian";
      comment = "Knowledge base";
      icon = "obsidian";
      exec = "obsidian %u";
      categories = [ "Office" ];
      mimeTypes = [ "x-scheme-handler/obsidian" ];
    })
  ];
in
stdenvNoCC.mkDerivation {
  inherit pname version desktopItems;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [
    copyDesktopItems
    imagemagick
  ];

  installPhase = ''
        runHook preInstall

        mkdir -p "$out/bin"
        cat > "$out/bin/obsidian" <<EOF
    #!/bin/sh
    wl_flags=""
    if [ -n "\''${NIXOS_OZONE_WL:-}" ] && [ -n "\''${WAYLAND_DISPLAY:-}" ]; then
      wl_flags="--ozone-platform=wayland --enable-wayland-ime=true --wayland-text-input-version=3"
    fi
    exec ${obsidianFhs}/bin/${pname}-${version} -c "exec /opt/obsidian/obsidian --no-sandbox \$wl_flags \"\\\$@\"" _ "\$@"
    EOF
        chmod +x "$out/bin/obsidian"

        if [ -f "${obsidian-unwrapped}/opt/obsidian/obsidian-cli" ]; then
          cat > "$out/bin/obsidian-cli" <<EOF
    #!/bin/sh
    exec ${obsidianFhs}/bin/${pname}-${version} -c 'exec /opt/obsidian/obsidian-cli "\$@"' _ "\$@"
    EOF
          chmod +x "$out/bin/obsidian-cli"
        fi

        for size in 16 24 32 48 64 128 256 512; do
          mkdir -p "$out/share/icons/hicolor/''${size}x''${size}/apps"
          magick -background none "${icon}" -resize "''${size}x''${size}" \
            "$out/share/icons/hicolor/''${size}x''${size}/apps/obsidian.png"
        done

        runHook postInstall
  '';

  meta = {
    description = "Knowledge base that works on top of a local folder of plain text Markdown files";
    homepage = "https://obsidian.md";
    downloadPage = "https://github.com/obsidianmd/obsidian-releases/releases";
    license = lib.licenses.obsidian;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "obsidian";
  };
}
