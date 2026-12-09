{
  flake.homeModules.tigervnc = {pkgs, ...}: {
    home.packages = with pkgs; [
      tigervnc
    ];
  };
}
