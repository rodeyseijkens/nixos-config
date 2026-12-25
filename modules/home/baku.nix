{
  lib,
  pkgs,
  ...
}: let
  version = "0.7.5";

  # Baku (github:anomalyco/baku): the `ba` CLI and the Blender library its
  # daemon drives. Upstream ships a prebuilt bundle for an install script
  # (curl -fsSL https://anoma.ly/release/baku/cli/stable/install | sh); this
  # is the same release, patched for NixOS. The bundle carries its own Blender
  # libraries; the daemon needs the X11 and OpenGL client libraries stock
  # Blender needs too, and finds the GPU driver (CUDA/OptiX, Vulkan) at
  # runtime.
  baku = pkgs.stdenv.mkDerivation {
    pname = "baku";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/anomalyco/baku/releases/download/v${version}/baku-${version}-linux-x64.tar.zst";
      hash = "sha256-b7J3694nwkVGRaY+aM6Tp6fn3oJ2bkyYzzW8WhmjKsU=";
    };

    nativeBuildInputs = with pkgs; [
      zstd
      autoPatchelfHook
      autoAddDriverRunpath
      makeWrapper
    ];

    buildInputs = with pkgs; [
      stdenv.cc.cc.lib
      libx11
      libxt
      libsm
      libice
      libglvnd
      # The bundled SDL3 links audio, input and display backends.
      alsa-lib
      libjack2
      libpulseaudio
      libxrandr
      libxfixes
      libxi
      libxcursor
      libdrm
    ];

    # GPU runtimes come from the driver (autoAddDriverRunpath points at
    # /run/opengl-driver/lib), or are absent on a machine without that GPU.
    autoPatchelfIgnoreMissingDeps = [
      "libcuda.so.1"
      "libamdhip64.so.7"
      "libze_loader.so.1"
      # SDL3 also links the legacy OpenGL ES 1 name (libglvnd ships only
      # libGLESv1_CM) and Steam's proprietary SDK, which Steam provides.
      "libGLES_CM.so.1"
      "libsteam_api.so"
    ];

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    # The bundle stays whole under share/baku: ba-daemon loads lib/ relative
    # to itself. ba looks for ba-daemon beside itself, which the wrapper's
    # argv[0] would break, so it is named outright.
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/baku
      cp -r bin lib skills LICENSE $out/share/baku/
      makeWrapper $out/share/baku/bin/ba $out/bin/ba \
        --set-default BAKU_DAEMON_BIN $out/share/baku/bin/ba-daemon
      runHook postInstall
    '';

    meta = {
      description = "CLI and daemon that drive Blender";
      homepage = "https://github.com/anomalyco/baku";
      license = lib.licenses.gpl3Only;
      platforms = ["x86_64-linux"];
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      mainProgram = "ba";
    };
  };
in {
  home.packages = [baku];
}
