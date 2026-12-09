{
  inputs,
  self,
  ...
}: {
  # What every host gets: the theme, Hyprland and every module under
  # modules/core. core/user.nix wires Home Manager and imports modules/home the
  # same way. The theme and Hyprland sit here rather than in each host because
  # the plain trees depend on them: modules/home and aarambh read Stylix, and
  # the audio, vesktop and gaming features and every host's monitors set
  # Hyprland options.
  flake.nixosModules.base = {
    imports = [
      self.nixosModules.theme
      self.nixosModules.hyprland
      (inputs.import-tree ./core)
    ];
  };
}
