{
  lib,
  pkgs,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
  makeWrapper,
  patchelf,
  versionCheckHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode";
  version = "2.7.0";

  src = fetchurl {
    url = "https://github.com/anomalyco/opencode/releases/download/v${finalAttrs.version}/opencode-linux-x64.tar.gz";
    hash = "sha256-2jB5rQqA+ixMdRrFoU4db3h38lKcvEF6A5/lY+cXHGA=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    installShellFiles
    makeWrapper
    patchelf
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 opencode $out/bin/opencode
    patchelf --set-interpreter "${pkgs.stdenv.cc.bintools.dynamicLinker}" $out/bin/opencode

    wrapProgram $out/bin/opencode \
      --set OPENCODE_DISABLE_AUTOUPDATE true \
      --suffix PATH : "${lib.makeBinPath [ pkgs.ripgrep ]}" \
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          pkgs.stdenv.cc.cc.lib
          pkgs.alsa-lib
          pkgs.libpulseaudio
          pkgs.libxcb
          pkgs.wayland
        ]
      }"

    (
      export HOME="$(mktemp -d)"
      export TMPDIR="$HOME/tmp"
      export XDG_DATA_HOME="$HOME/data"
      export XDG_CONFIG_HOME="$HOME/config"
      export XDG_CACHE_HOME="$HOME/cache"
      export XDG_STATE_HOME="$HOME/state"
      mkdir -p "$TMPDIR"
      installShellCompletion --cmd opencode \
        --bash <($out/bin/opencode --completions bash) \
        --zsh <($out/bin/opencode --completions zsh) \
        --fish <($out/bin/opencode --completions fish)
    )

    runHook postInstall
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "AI coding agent built for the terminal";
    homepage = "https://opencode.ai";
    changelog = "https://github.com/anomalyco/opencode/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "opencode";
  };
})
