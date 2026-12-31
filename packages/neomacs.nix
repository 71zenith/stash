{
  lib,
  fetchurl,
  appimageTools,
}:

appimageTools.wrapType2 (finalAttrs: {
  pname = "neomacs";
  version = "0.0.23";

  src = fetchurl {
    url = "https://github.com/eval-exec/neomacs/releases/download/v${finalAttrs.version}/neomacs-${finalAttrs.version}-x86_64-unknown-linux-gnu.AppImage";
    hash = "sha256-K9iN6NnrcEiw0F8Ldpwx//T2PQxK+YIgAMMWQuAS1aQ=";
  };

  extraPkgs =
    pkgs: with pkgs; [
      gst_all_1.gstreamer
      gst_all_1.gst-plugins-base
      libGL
      libxkbcommon
      vulkan-loader
      wayland
    ];

  extraInstallCommands = ''
    install -Dm644 ${finalAttrs.contents}/neomacs.desktop \
      $out/share/applications/neomacs.desktop
    install -Dm644 ${finalAttrs.contents}/usr/share/icons/hicolor/scalable/apps/neomacs.svg \
      $out/share/icons/hicolor/scalable/apps/neomacs.svg
  '';

  meta = {
    description = "GPU-powered Emacs written in Rust";
    homepage = "https://github.com/eval-exec/neomacs";
    changelog = "https://github.com/eval-exec/neomacs/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "neomacs";
  };
})
