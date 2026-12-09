{...}: {
  # GPU, boot loader and CPU governor come from the home-rig machine module.
  swapDevices = [
    {
      device = "/dev/disk/by-uuid/73de11ef-2cd1-49d2-bc5b-fad43c7d26b7";
    }
  ];

  networking.firewall.allowedTCPPortsCustom = [];

  # Trust the portless local CA in the system bundle
  modules.portless.enable = true;

  services = {
    tailscale.enable = true;
  };

  flatpaks = [
    "io.beekeeperstudio.Studio"
  ];
}
