{
  inputs,
  self,
  config,
  ...
}: {
  flake.nixosConfigurations.desktop-office = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = config.nixosSpecialArgs;
    modules = [
      self.nixosModules.base
      self.nixosModules.office-rig
      self.nixosModules.workstation
      ./_hardware-configuration.nix
      ./_configuration.nix
      {networking.hostName = "desktop-office";}
    ];
  };
}
