{
  lib,
  pkgs,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "leaf";
  version = "0.11.2";

  src = fetchurl {
    url = "https://github.com/71zenith/leaf/releases/download/v${finalAttrs.version}/leaf-v${finalAttrs.version}-x86_64.AppImage";
    hash = "sha256-xEpfsN1pdPnbU1qN+JoR7JkwiBpRtCrtsxotqOVpmlo=";
  };

  nativeBuildInputs = [ makeWrapper ];

  extraPkgs =
    pkgs: with pkgs; [
      onnxruntime
      tesseract
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/leaf.desktop \
      $out/share/applications/leaf.desktop
    install -Dm644 ${finalAttrs.contents}/leaf.png \
      $out/share/icons/hicolor/256x256/apps/leaf.png
    install -Dm644 ${finalAttrs.contents}/leaf.svg \
      $out/share/icons/hicolor/scalable/apps/leaf.svg

    wrapProgram $out/bin/leaf \
      --set-default ORT_DYLIB_PATH "${pkgs.onnxruntime}/lib/libonnxruntime.so" \
      --set-default VK_LOADER_DRIVERS_DISABLE "*panfrost*,*virtio*,*gfxstream*" \
      --prefix PATH : "${pkgs.tesseract}/bin"
  '';

  meta = {
    description = "Keyboard-first Linux reader for PDF, EPUB, and CBZ";
    homepage = "https://github.com/71zenith/leaf";
    changelog = "https://github.com/71zenith/leaf/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "leaf";
  };
})
