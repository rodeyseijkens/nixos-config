{
  inputs,
  self,
  ...
}: {
  # What every host gets: the theme, Hyprland, secrets and every module under
  # modules/core. core/user.nix wires Home Manager and imports modules/home the
  # same way. The theme, Hyprland and secrets sit here rather than in each host
  # because the plain trees depend on them: modules/home and aarambh read
  # Stylix, core/portless reads its CA key from sops, and the audio, vesktop
  # and gaming features and every host's monitors set Hyprland options.
  flake.nixosModules.base = {
    imports = [
      self.nixosModules.theme
      self.nixosModules.hyprland
      self.nixosModules.secrets
      (inputs.import-tree ./core)
    ];
  };
}
