{
  inputs,
  self,
  config,
  ...
}: {
  flake.nixosConfigurations.desktop-work = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = config.nixosSpecialArgs;
    modules = [
      self.nixosModules.base
      self.nixosModules.home-rig
      self.nixosModules.secrets
      self.nixosModules.workstation
      ./_hardware-configuration.nix
      ./_configuration.nix
      ({username, ...}: {
        networking.hostName = "desktop-work";
        home-manager.users.${username}.imports = [
          ./_home-configuration.nix
          self.homeModules.vesktop
        ];
      })
    ];
  };
}
