{self, ...}: {
  # The physical PC that both desktop and desktop-work install on (aarambh
  # picks one at boot). Everything here follows the hardware: the GPU, boot
  # loader, the two monitors and the sound cards. Importing it brings the
  # audio feature along, because the sound card settings are audio.pipewire
  # options; hosts on the rig don't import audio again.
  flake.nixosModules.home-rig = {
    imports = [self.nixosModules.audio];

    powerManagement.cpuFreqGovernor = "performance";

    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;

    drivers = {
      amdgpu.enable = false;
      nvidiagpu.enable = true;
    };

    home-manager.sharedModules = [self.homeModules.home-rig];
  };

  flake.homeModules.home-rig = {
    monitors.hyprland = {
      enable = true;
      config = ''
        monitor = DP-2, 2560x1440@165, -2560x0, 1
        monitor = DP-3, 2560x1440@165, 0x0, 1
      '';
      workspaces = [
        {
          workspace = "1";
          monitor = "DP-3";
          default = true;
        }
        {
          workspace = "2";
          monitor = "DP-3";
        }
        {
          workspace = "3";
          monitor = "DP-3";
        }
        {
          workspace = "4";
          monitor = "DP-3";
        }
        {
          workspace = "5";
          monitor = "DP-3";
        }
        {
          workspace = "8";
          monitor = "DP-2";
        }
        {
          workspace = "9";
          monitor = "DP-2";
          default = true;
        }
        {
          workspace = "10";
          monitor = "DP-2";
        }
      ];
    };

    audio.pipewire = {
      enable = true;
      cards = {
        # GA102 High Definition Audio Controller - Off
        "alsa_card.pci-0000_09_00.1" = {
          profile = "off";
        };
        # SMSL AD-18 Amplifier - Pro Audio
        "alsa_card.usb-SMSL_AUDIO_SMSL_AD-18_Amplifier-00" = {
          profile = "pro-audio";
        };
        # HD Pro Webcam C920 - Off
        "alsa_card.usb-046d_HD_Pro_Webcam_C920_09E4D43F-02" = {
          profile = "off";
        };
        # RODE NT-USB - Analog Stereo Input
        "alsa_card.usb-RODE_Microphones_RODE_NT-USB-00" = {
          profile = "input:analog-stereo";
        };
        # Starship/Matisse HD Audio Controller - Off
        "alsa_card.pci-0000_0b_00.4" = {
          profile = "off";
        };
      };
      defaultSink = "alsa_output.usb-SMSL_AUDIO_SMSL_AD-18_Amplifier-00.pro-output-0";
      defaultSource = "alsa_input.usb-RODE_Microphones_RODE_NT-USB-00.analog-stereo";
    };
  };
}
