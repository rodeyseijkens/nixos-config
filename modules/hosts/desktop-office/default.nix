{self, ...}: {
  hosts.desktop-office = {
    modules = [
      self.nixosModules.office-rig
      self.nixosModules.workstation
      ./_hardware-configuration.nix
      ./_configuration.nix
    ];
    homeModules = [
      self.homeModules.superwhisper
    ];
  };
}
