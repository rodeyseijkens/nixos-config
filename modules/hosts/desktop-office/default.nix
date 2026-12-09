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
      self.nixosModules.audio
      self.nixosModules.amdgpu
      self.nixosModules.secrets
      self.nixosModules.workstation
      ./_hardware-configuration.nix
      ./_configuration.nix
      ({username, ...}: {
        networking.hostName = "desktop-office";
        home-manager.users.${username}.imports = [./_home-configuration.nix];
      })
    ];
  };
}
