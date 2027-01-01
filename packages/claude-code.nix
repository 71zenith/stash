{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeShellWrapper,
  alsa-lib,
  bubblewrap,
  procps,
  ripgrep,
  socat,
  versionCheckHook,
  writableTmpDirAsHomeHook,
  zstd,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "claude-code";
  version = "2.1.358";

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-code-releases/${finalAttrs.version}/linux-x64/claude.zst";
    sha256 = "b6c7bb2d1f4e027908d26d995486368c4e28b394a9f2534d3dadfbc1660b3612";
  };

  dontUnpack = true;
  dontBuild = true;
  # Stripping breaks the bundled Bun runtime.
  dontStrip = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeShellWrapper
    zstd
  ];

  strictDeps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin"
    unzstd -q "$src" -o "$out/bin/claude"
    chmod 755 "$out/bin/claude"

    wrapProgram "$out/bin/claude" \
      --set DISABLE_AUTOUPDATER 1 \
      --set-default FORCE_AUTOUPDATE_PLUGINS 1 \
      --set DISABLE_INSTALLATION_CHECKS 1 \
      --set USE_BUILTIN_RIPGREP 0 \
      --set-default CLAUDE_CODE_CERT_STORE system \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ alsa-lib ]}" \
      --prefix PATH : "${
        lib.makeBinPath [
          procps
          ripgrep
          bubblewrap
          socat
        ]
      }"

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    writableTmpDirAsHomeHook
    versionCheckHook
  ];
  versionCheckKeepEnvironment = [ "HOME" ];
  versionCheckProgramArg = "--version";

  meta = {
    description = "Agentic coding tool that lives in your terminal";
    homepage = "https://github.com/anthropics/claude-code";
    downloadPage = "https://claude.com/product/claude-code";
    changelog = "https://github.com/anthropics/claude-code/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "claude";
  };
})
