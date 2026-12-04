{inputs, ...}: {
  # What every host gets: Stylix and every module under modules/core.
  # core/user.nix wires Home Manager and imports modules/home the same way.
  flake.nixosModules.base = {
    imports = [
      inputs.stylix.nixosModules.stylix
      (inputs.import-tree ./core)
    ];
  };
}
