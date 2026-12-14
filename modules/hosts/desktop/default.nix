{self, ...}: {
  hosts.desktop = {
    modules = [
      self.nixosModules.home-rig
      self.nixosModules.gaming
      self.nixosModules.star-citizen
      ./_hardware-configuration.nix
      ./_configuration.nix
    ];
    homeModules = [
      ./_home-configuration.nix
      self.homeModules.superwhisper
      self.homeModules.vesktop
      self.homeModules.obs-studio
      self.homeModules.printing3d
      self.homeModules.tiled
    ];
  };
}
