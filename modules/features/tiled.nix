{
  flake.homeModules.tiled = {pkgs, ...}: {
    home.packages = with pkgs; [
      tiled
    ];
  };
}
