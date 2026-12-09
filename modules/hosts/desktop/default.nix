{
  inputs,
  self,
  config,
  ...
}: {
  flake.nixosConfigurations.desktop = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = config.nixosSpecialArgs;
    modules = [
      self.nixosModules.base
      self.nixosModules.home-rig
      self.nixosModules.secrets
      self.nixosModules.gaming
      self.nixosModules.star-citizen
      ./_hardware-configuration.nix
      ./_configuration.nix
      ({username, ...}: {
        networking.hostName = "desktop";
        home-manager.users.${username}.imports = [
          ./_home-configuration.nix
          self.homeModules.vesktop
          self.homeModules.obs-studio
          self.homeModules.printing3d
          self.homeModules.tiled
        ];
      })
    ];
  };
}
