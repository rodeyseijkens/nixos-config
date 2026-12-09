{
  inputs,
  self,
  ...
}: {
  # Hyprland with the hyprmasq plugin, its portals, cache and lock screen.
  # Importing the NixOS module brings the Home Manager half along: the Lua
  # config, binds, window rules and hyprlock under ./_home.
  flake.nixosModules.hyprland = {
    lib,
    pkgs,
    ...
  }: {
    imports = [inputs.hyprmasq.nixosModules.default];

    nix.settings = {
      substituters = lib.mkAfter ["https://hyprland.cachix.org"];
      trusted-public-keys = lib.mkAfter ["hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="];
    };

    programs.hyprland = {
      enable = true;
    };

    # Sets programs.hyprland.package to the Hyprland build the plugin is pinned
    # to, and writes /etc/xdg/hypr/hyprmasq_plugin.lua, which the Home Manager
    # half loads (_home/hyprland.nix).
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

    security.pam.services.hyprlock.enableGnomeKeyring = true;

    home-manager.sharedModules = [self.homeModules.hyprland];
  };

  # import-tree filters on the path relative to ./_home, so the leading
  # underscore only hides the folder from the flake-parts tree.
  flake.homeModules.hyprland = {
    imports = [(inputs.import-tree ./_home)];
  };
}
