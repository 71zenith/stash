{
  lib,
  stdenv,
  fetchurl,
  appimageTools,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "lmstudio";
  version = "0.4.32-3";

  src = fetchurl {
    url = "https://installers.lmstudio.ai/linux/x64/${finalAttrs.version}/LM-Studio-${finalAttrs.version}-x64.AppImage";
    hash = "sha256-ljcWLzNsWe2NJCwe7ka80iaVucglQMTU7v056bF+BKU=";
  };

  extraPkgs = pkgs: [ pkgs.ocl-icd ];

  extraInstallCommands = ''
    mkdir -p "$out/share/icons"
    cp -r "${finalAttrs.contents}/usr/share/icons/hicolor" "$out/share/icons/"

    install -Dm444 "${finalAttrs.contents}/ai.elementlabs.lmstudio.desktop" \
      -t "$out/share/applications"

    mv "$out/bin/lmstudio" "$out/bin/lm-studio"

    substituteInPlace "$out/share/applications/ai.elementlabs.lmstudio.desktop" \
      --replace-fail 'Exec=AppRun %U' 'Exec=lm-studio %U'

    install -Dm755 "${finalAttrs.contents}/resources/app/.webpack/lms" "$out/bin/lms"
    patchelf --set-interpreter "${stdenv.cc.bintools.dynamicLinker}" "$out/bin/lms"
  '';

  meta = {
    description = "Desktop app for experimenting with local and open-source LLMs";
    homepage = "https://lmstudio.ai/";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "lm-studio";
  };
})
