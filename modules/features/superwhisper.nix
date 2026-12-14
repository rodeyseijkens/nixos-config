{
  # Superwhisper dictation, from the vendor's signed Linux release. It reads
  # its hold-to-talk key (set in its own settings) itself; SUPER + period runs
  # `superwhisper record`. A host takes this or hex, not both.
  flake.homeModules.superwhisper = {
    pkgs,
    lib,
    ...
  }: let
    superwhisper = pkgs.stdenv.mkDerivation {
      pname = "superwhisper";
      version = "1.4.1";

      src = pkgs.fetchurl {
        url = "https://github.com/superultrainc/superwhisper-linux-releases/releases/download/v1.4.1/superwhisper-linux-x86_64-1.4.1.tar.zst";
        hash = "sha256-SqKAOSuX78Ty7/LnyRAoxakBl8h81EmxDLV2gotBy/s=";
      };
      sourceRoot = "source";

      unpackPhase = ''
        runHook preUnpack
        mkdir -p source
        tar --zstd -xf "$src" -C source --strip-components=1
        runHook postUnpack
      '';

      nativeBuildInputs = [
        pkgs.autoPatchelfHook
        pkgs.zstd
        pkgs.makeWrapper
        pkgs.wrapGAppsHook4
        pkgs.gobject-introspection
        pkgs.python3
      ];

      buildInputs = [
        pkgs.stdenv.cc.cc.lib
        pkgs.gtk4
        pkgs.gtk4-layer-shell
        pkgs.at-spi2-core
        pkgs.librsvg
        pkgs.gdk-pixbuf
        pkgs.fontconfig
        pkgs.vulkan-loader
        pkgs.wayland
        pkgs.libglvnd
        pkgs.libnotify
        pkgs.pulseaudio
        pkgs.libxkbcommon
        pkgs.openssl
        pkgs.zlib
        pkgs.zstd
      ];

      autoPatchelfIgnoreMissingDeps = [
        "libFcitx5Core.so.7"
        "libFcitx5Utils.so.2"
      ];

      dontConfigure = true;
      dontBuild = true;
      dontStrip = true;

      installPhase = ''
        runHook preInstall
        mkdir -p $out/share/superwhisper $out/bin
        cp -a . $out/share/superwhisper/
        makeWrapper $out/share/superwhisper/app/run.sh $out/bin/superwhisper
        runHook postInstall
      '';

      preFixup = ''
        gappsWrapperArgs+=(
          --prefix LD_LIBRARY_PATH : ${
          lib.makeLibraryPath [
            pkgs.gtk4-layer-shell
            pkgs.vulkan-loader
            pkgs.wayland
            pkgs.libglvnd
          ]
        }
          --prefix PATH : ${
          lib.makeBinPath [
            (pkgs.python3.withPackages (ps: [
              ps.pygobject3
              ps.pycairo
            ]))
            pkgs.wl-clipboard
            pkgs.ffmpeg
            pkgs.libnotify
            pkgs.pulseaudio
            pkgs.xdg-utils
            pkgs.coreutils
            pkgs.systemd
          ]
        }
        )
      '';

      meta = {
        description = "Local and cloud voice dictation";
        homepage = "https://superwhisper.com/linux";
        license = lib.licenses.unfree;
        platforms = ["x86_64-linux"];
        sourceProvenance = [lib.sourceTypes.binaryNativeCode];
        mainProgram = "superwhisper";
      };
    };
  in {
    home.packages = [superwhisper];
    modules.hyprland.dictation.toggle = "superwhisper record";

    systemd.user.services.superwhisper = {
      Unit = {
        Description = "Superwhisper dictation";
        # As the vendor's own unit: wait only for audio jobs the session schedules.
        After = [
          "graphical-session.target"
          "pipewire.service"
          "wireplumber.service"
          "pipewire-media-session.service"
          "pipewire-pulse.socket"
          "pipewire-pulse.service"
          "pulseaudio.socket"
          "pulseaudio.service"
        ];
        PartOf = ["graphical-session.target"];
        Conflicts = ["superwhisper-dev.service"];
      };
      Service = {
        Type = "simple";
        ExecStart = "${superwhisper}/bin/superwhisper daemon";
        ExecStopPost = [
          "${superwhisper}/bin/superwhisper playback-restore"
          "${superwhisper}/bin/superwhisper desktop-release"
        ];
        Restart = "on-failure";
        RestartSec = 2;
        KillMode = "control-group";
        TimeoutStopSec = 15;
        UMask = "0077";
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
