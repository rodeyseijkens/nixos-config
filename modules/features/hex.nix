{inputs, ...}: {
  # Hex local voice dictation (github:anomalyco/hex), run by its flake's Home
  # Manager module as a user service. The flake builds Hex from source and
  # has no binary cache, so the package here is upstream's prebuilt release
  # instead, patched for NixOS. Hex's own settings pick its shortcuts; Nix
  # binds none. A host takes this or superwhisper, not both.
  flake.homeModules.hex = {
    lib,
    osConfig,
    pkgs,
    ...
  }: let
    # After an update, check that ./_hex-popup still hides the finished meeting.
    version = "3.9.0";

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
        hash = "sha256-IkU8SNN1Uj5WwVEbjeN8MahiPAf5pWh1zGAFsl2VVi8=";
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

    hexPopup = pkgs.callPackage ./_hex-popup/package.nix {
      hyprmasq = osConfig.programs.hyprmasq.package;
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
      # Labs features, all off by default. A declared setting overwrites Hex's
      # own on every activation, so shortcuts and preferences stay in Hex.
      settings = {
        # Binds the shortcuts recorded in Hex through Hyprland's xx-hotkey-v1
        # protocol. Off, Hex uses the portal, where Hyprland gives them no key.
        "labs.compositor_shortcuts" = true;
        # Words beside the indicator while dictating. The faster one shortens the
        # lookahead, for the pasted text too.
        "labs.live_text" = true;
        "labs.faster_live_text" = true;
        # Text cleanup without an AI model.
        "labs.filler_words" = true;
        "labs.spoken_formatting" = true;
        "labs.spoken_symbols" = true;
        "labs.tech_words" = true;
        # Tells remote speakers apart in meeting transcripts.
        "labs.speaker_diarization" = true;
        # The bar shows a recording meeting itself (MeetingRecorder.qml in the
        # Quickshell bar) from the levels this lab adds to Hex's local API, in
        # place of Hex's floating pill.
        "labs.meeting_api_status" = true;
        "meetings.show_recording_indicator" = false;
      };
    };

    # Hex has no setting for its finished-meeting popup, which the bar shows
    # itself too, so a Hyprland plugin hides it.
    wayland.windowManager.hyprland.extraLuaFiles."hex-popup" = {
      content = ''
        hl.plugin.load("${hexPopup}/lib/hex-popup.so")
      '';
      autoLoad = true;
    };
  };
}
