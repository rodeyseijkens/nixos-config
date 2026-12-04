{inputs, ...}: {
  # Adds flake.homeModules and flake.homeConfigurations.
  imports = [inputs.home-manager.flakeModules.home-manager];

  systems = ["x86_64-linux"];

  perSystem = {inputs', ...}: {
    formatter = inputs'.alejandra.packages.default;
  };
}
