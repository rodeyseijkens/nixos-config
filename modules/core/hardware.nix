{pkgs, ...}: {
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        libva-vdpau-driver
        libvdpau
        libvdpau-va-gl
        vdpauinfo
        libva
        libva-utils
      ];
    };
  };
  hardware.enableRedistributableFirmware = true;
}
