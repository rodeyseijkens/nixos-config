{self, ...}: {
  hosts.desktop-work = {
    modules = [
      self.nixosModules.home-rig
      self.nixosModules.workstation
      ./_hardware-configuration.nix
      ./_configuration.nix
    ];
    homeModules = [
      ./_home-configuration.nix
      self.homeModules.superwhisper
      self.homeModules.vesktop
    ];
  };
}
