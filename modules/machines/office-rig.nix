{self, ...}: {
  # The office PC that desktop-office installs on. Everything here follows the
  # hardware: the AMD GPU, the GRUB boot loader, the three monitors (the left
  # one rotated) and the audio feature.
  flake.nixosModules.office-rig = {
    imports = [
      self.nixosModules.audio
      self.nixosModules.amdgpu
    ];

    powerManagement.cpuFreqGovernor = "performance";

    boot.loader.grub.enable = true;
    boot.loader.grub.device = "nodev";
    boot.loader.grub.efiSupport = true;
    boot.loader.efi.canTouchEfiVariables = true;

    home-manager.sharedModules = [self.homeModules.office-rig];
  };

  flake.homeModules.office-rig = {
    monitors.hyprland = {
      enable = true;
      config = ''
        monitor = DP-3, 1920x1080@60, -1080x-420, 1, transform, 3
        monitor = DP-1, 1920x1080@60, 0x0, 1
        monitor = DP-4, 1920x1080@60, 1920x0, 1
      '';
      workspaces = [
        {
          workspace = "1";
          monitor = "DP-1";
          default = true;
        }
        {
          workspace = "2";
          monitor = "DP-1";
        }
        {
          workspace = "3";
          monitor = "DP-1";
        }
        {
          workspace = "4";
          monitor = "DP-1";
        }
        {
          workspace = "5";
          monitor = "DP-1";
        }
        {
          workspace = "8";
          monitor = "DP-3";
        }
        {
          workspace = "9";
          monitor = "DP-3";
          default = true;
        }
        {
          workspace = "10";
          monitor = "DP-3";
        }
      ];
    };
  };
}
