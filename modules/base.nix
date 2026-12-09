{
  inputs,
  self,
  ...
}: {
  # What every host gets: Stylix, Hyprland and every module under modules/core.
  # core/user.nix wires Home Manager and imports modules/home the same way.
  # Hyprland sits here rather than in each host because modules/home sets its
  # options (audio startup, the vesktop bind, host monitors).
  flake.nixosModules.base = {
    imports = [
      inputs.stylix.nixosModules.stylix
      self.nixosModules.hyprland
      (inputs.import-tree ./core)
    ];
  };
}
