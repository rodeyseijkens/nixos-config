{
  flake.homeModules.printing3d = {pkgs, ...}: {
    home.packages = with pkgs; [
      cura-appimage # 3D printing slicer
      lycheeslicer # Resin 3D printing slicer
    ];
  };
}
