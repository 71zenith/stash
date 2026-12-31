{
  lib,
  stdenv,
  fetchurl,
  wrapFirefox,
  wrapGAppsHook3,
  autoPatchelfHook,
  patchelfUnstable,
  adwaita-icon-theme,
  alsa-lib,
  curl,
  dbus-glib,
  gtk3,
  libva,
  libxtst,
  pciutils,
  pipewire,
  writeText,
  extraPolicies ? { },
}:

let
  version = "12.21.6";
  pname = "floorp";

  policies = {
    DisableAppUpdate = true;
  }
  // extraPolicies;

  policiesJson = writeText "floorp-policies.json" (builtins.toJSON { inherit policies; });

  floorp-unwrapped = stdenv.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://github.com/Floorp-Projects/Floorp/releases/download/v${version}/floorp-linux-x86_64.tar.xz";
      hash = "sha256-gxaZ4qBLeh7vrBJ0D3tpZTa3izLjFNqiTFj+moHSEuM=";
    };

    nativeBuildInputs = [
      wrapGAppsHook3
      autoPatchelfHook
      patchelfUnstable
    ];

    buildInputs = [
      adwaita-icon-theme
      alsa-lib
      dbus-glib
      gtk3
      libxtst
    ];

    runtimeDependencies = [
      curl
      libva.out
      pciutils
    ];

    appendRunpaths = [
      "${pipewire}/lib"
    ];

    # Firefox-based binaries use "relrhack" to process relocations from a fixed offset
    patchelfFlags = [ "--no-clobber-old-sections" ];

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/lib/floorp-bin-${version}"
      cp -r ./* "$out/lib/floorp-bin-${version}/"

      mkdir -p "$out/bin"
      ln -s "$out/lib/floorp-bin-${version}/floorp" "$out/bin/floorp"

      mkdir -p "$out/lib/floorp-bin-${version}/distribution"
      ln -s "${policiesJson}" "$out/lib/floorp-bin-${version}/distribution/policies.json"

      # Install bundled icons
      for size in 16 32 48 64 128; do
        icon="$out/lib/floorp-bin-${version}/browser/chrome/icons/default/default''${size}.png"
        if [ -f "$icon" ]; then
          install -Dm644 "$icon" "$out/share/icons/hicolor/''${size}x''${size}/apps/floorp.png"
        fi
      done

      runHook postInstall
    '';

    passthru = {
      applicationName = "Floorp";
      binaryName = "floorp";
      libName = "floorp-bin-${version}";
      withFFmpeg = true;
      withGSSAPI = true;
      inherit gtk3;
    };

    meta = {
      description = "Firefox-based browser focused on privacy and customization (official binary)";
      homepage = "https://floorp.app";
      changelog = "https://github.com/Floorp-Projects/Floorp/releases/tag/v${version}";
      license = lib.licenses.mpl20;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      platforms = [ "x86_64-linux" ];
      mainProgram = "floorp";
    };
  };
in
wrapFirefox floorp-unwrapped {
  icon = "floorp";
  wmClass = "floorp";
}
