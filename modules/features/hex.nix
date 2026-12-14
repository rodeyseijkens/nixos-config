{inputs, ...}: {
  # Hex local voice dictation (github:anomalyco/hex), run by its flake's Home
  # Manager module as a user service. The flake builds Hex from source and
  # has no binary cache, so the package here is upstream's prebuilt release
  # instead, patched for NixOS. Hyprland grants Hex's portal shortcuts no key,
  # so the binds come from binds.nix: hold Right Alt to talk, SUPER + period
  # to toggle. A host takes this or superwhisper, not both.
  flake.homeModules.hex = {
    lib,
    pkgs,
    ...
  }: let
    version = "3.8.1";

    # The runtime environment upstream's nix/package.nix wraps its build in:
    # libraries Hex opens at runtime, the ALSA plugins that route it through
    # PipeWire, and the helpers it runs for downloads, paste and media.
    runtimeLibraries = with pkgs; [
      vulkan-loader
      openblas
      alsa-lib
      wayland
      libxkbcommon
      fontconfig
      libxcb
      libx11
      libxcursor
      libxi
      pipewire
      libva
    ];
    runtimePackages = with pkgs; [curl wl-clipboard wtype ffmpeg-headless];
    alsaPlugins = pkgs.symlinkJoin {
      name = "hex-alsa-plugins";
      paths = [
        "${pkgs.pipewire}/lib/alsa-lib"
        "${pkgs.alsa-plugins}/lib/alsa-lib"
      ];
    };

    hex = pkgs.stdenv.mkDerivation {
      pname = "hex";
      inherit version;

      src = pkgs.fetchurl {
        url = "https://github.com/anomalyco/hex/releases/download/v${version}/hex-${version}-linux-x64.deb";
        hash = "sha256-4z8KG2VgJSpSYLt/NFaDdwN4NsKhNnm+YmlmzkzK42Y=";
      };

      nativeBuildInputs = with pkgs; [
        dpkg
        autoPatchelfHook
        autoAddDriverRunpath
        makeWrapper
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        openssl
        libxkbcommon
        vulkan-loader
        alsa-lib
      ];

      dontConfigure = true;
      dontBuild = true;
      dontStrip = true;

      # The .deb's own hex.service is left out: the Home Manager module
      # writes the unit.
      installPhase = ''
        runHook preInstall
        install -Dm755 usr/bin/hex $out/bin/hex
        cp -r usr/share $out/share
        substituteInPlace $out/share/applications/anomaly.hex.desktop \
          --replace-fail /usr/bin/hex $out/bin/hex
        wrapProgram $out/bin/hex \
          --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries} \
          --set ALSA_PLUGIN_DIR ${alsaPlugins} \
          --prefix PATH : ${lib.makeBinPath runtimePackages}
        runHook postInstall
      '';

      meta = {
        description = "Local voice dictation";
        homepage = "https://github.com/anomalyco/hex";
        license = lib.licenses.mit;
        platforms = ["x86_64-linux"];
        sourceProvenance = [lib.sourceTypes.binaryNativeCode];
        mainProgram = "hex";
      };
    };
  in {
    imports = [inputs.hex.homeManagerModules.hex];

    programs.hex = {
      enable = true;
      package = hex;
      autostart = true;
      # Downloads the selected model at login when it is missing, so the
      # first dictation doesn't wait on it.
      installModel = true;
      # Record while the shortcut is held (a double tap locks it on).
      settings.shortcut_mode = "hold";
    };

    # Right Alt goes through Hex's portal shortcut, not `hex dictation start`
    # and `stop`: Hyprland runs each exec as its own process, so on a quick tap
    # the stop could reach Hex first and leave it recording.
    modules.hyprland.dictation = {
      toggle = "hex dictation toggle";
      holdShortcut = "anomaly.hex:dictation";
    };
  };
}
