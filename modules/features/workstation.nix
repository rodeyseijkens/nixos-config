{self, ...}: {
  # The work setup: Tailscale into the work network, Beekeeper Studio for
  # databases, Chrome as the default browser on workspace 10, DevPod and a
  # VNC viewer. Importing the NixOS module brings the Home Manager half along.
  flake.nixosModules.workstation = {
    imports = [self.nixosModules.google-chrome];

    services.tailscale.enable = true;

    flatpaks = [
      "io.beekeeperstudio.Studio"
    ];

    home-manager.sharedModules = [self.homeModules.workstation];
  };

  flake.homeModules.workstation = {
    imports = [
      self.homeModules.google-chrome
      self.homeModules.devpod
      self.homeModules.tigervnc
    ];

    modules = {
      defaultBrowser = "google-chrome";
      google-chrome.initialSpawnWorkspace = "10";
    };
  };
}
