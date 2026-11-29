{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.hyprmasq.nixosModules.default];

  programs.hyprland = {
    enable = true;
  };

  # Sets programs.hyprland.package to the Hyprland build the plugin is pinned
  # to, and writes /etc/xdg/hypr/hyprmasq_plugin.lua, which hyprland.lua loads.
  programs.hyprmasq.enable = true;

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    config = {
      common.default = ["gtk"];
      hyprland.default = [
        "gtk"
        "hyprland"
      ];
    };

    extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
}
