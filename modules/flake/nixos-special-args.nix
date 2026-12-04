{
  inputs,
  lib,
  ...
}: {
  options.nixosSpecialArgs = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    description = ''
      specialArgs every host passes to nixosSystem. The plain modules under
      modules/core and modules/home take these as function arguments, and
      core/user.nix passes them on to Home Manager. Feature modules in
      modules/features read inputs from their flake-parts closure instead.
    '';
  };

  config.nixosSpecialArgs = {
    inherit inputs;
    username = "rodey";
    # Centralized state version for NixOS and Home Manager
    stateVersion = "24.05";
  };
}
