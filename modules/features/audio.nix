{
  inputs,
  self,
  ...
}: {
  # PipeWire with its PulseAudio and ALSA shims. Importing the NixOS module
  # brings the Home Manager half along: per-host card profiles and default
  # devices (audio.pipewire), applied at login, and the GUI mixer.
  flake.nixosModules.audio = {pkgs, ...}: {
    imports = [
      inputs.nix-gaming.nixosModules.pipewireLowLatency
    ];

    security.rtkit.enable = true;

    services.pulseaudio.enable = false;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;

      lowLatency = {
        # enable this module
        enable = false;
        # defaults (no need to be set unless modified)
        quantum = 64;
        rate = 48000;
      };
    };

    # pactl, which the login script below calls.
    environment.systemPackages = with pkgs; [
      pulseaudioFull
    ];

    home-manager.sharedModules = [self.homeModules.audio];
  };

  flake.homeModules.audio = {
    lib,
    config,
    pkgs,
    ...
  }: let
    cfg = config.audio.pipewire;
  in {
    options.audio.pipewire = {
      enable = lib.mkEnableOption "audio configuration";

      cards = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule {
          options = {
            profile = lib.mkOption {
              type = lib.types.str;
              default = "off";
              description = "Audio card profile to set";
            };
          };
        });
        default = {};
        description = "Audio cards configuration";
      };

      defaultSink = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Default audio sink (output device)";
      };

      defaultSource = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Default audio source (input device)";
      };
    };

    config = lib.mkMerge [
      {
        home.packages = [pkgs.pwvucontrol]; # pipewire volume control (GUI)

        wayland.windowManager.hyprland.settings.window_rule = [
          {
            match.class = "^(com.saivert.pwvucontrol)$";
            float = true;
          }
        ];
      }

      (lib.mkIf cfg.enable {
        # Create a script to apply audio configuration
        home.file.".config/scripts/audio-setup.sh" = {
          text = ''
            #!/usr/bin/env bash

            # Wait for PipeWire to be ready
            sleep 2

            # Set card profiles
            ${lib.concatStringsSep "\n" (lib.mapAttrsToList (cardName: cardConfig: ''
                pactl set-card-profile "${cardName}" "${cardConfig.profile}"
              '')
              cfg.cards)}

            # Set default sink if specified
            ${lib.optionalString (cfg.defaultSink != null) ''
              pactl set-default-sink "${cfg.defaultSink}"
            ''}

            # Set default source if specified
            ${lib.optionalString (cfg.defaultSource != null) ''
              pactl set-default-source "${cfg.defaultSource}"
            ''}
          '';
          executable = true;
        };

        # Run audio setup on login
        modules.hyprland.startup = lib.mkAfter [
          "~/.config/scripts/audio-setup.sh"
        ];
      })
    ];
  };
}
