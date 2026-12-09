{
  inputs,
  self,
  ...
}: let
  theme = import ./_theme.nix;
in {
  # Stylix with the Gruvbox palette, Maple Mono, Bibata cursors and Papirus
  # icons. Importing the NixOS module brings the Home Manager half along.
  flake.nixosModules.theme = {
    lib,
    pkgs,
    ...
  }: let
    font = {
      package = pkgs.maple-mono.NF-CN;
      name = theme.font;
    };
  in {
    imports = [inputs.stylix.nixosModules.stylix];

    stylix = {
      enable = true;
      autoEnable = lib.mkDefault true;
      polarity = "dark";

      base16Scheme = {
        system = "base16";
        name = "Rodey Gruvb0x";
        author = "Rodey";
        variant = "dark";
        palette = lib.mapAttrs (_: hex: "#${hex}") theme.palette;
      };

      cursor = {
        name = "Bibata-Modern-Ice";
        package = pkgs.bibata-cursors;
        size = 24;
      };

      fonts = {
        serif = font;
        sansSerif = font;
        monospace = font;
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Emoji";
        };
        sizes = {
          applications = theme.fontSize;
          desktop = theme.fontSize;
          popups = theme.fontSize;
          terminal = theme.fontSize;
        };
      };

      opacity = {
        terminal = 0.85;
      };
    };

    home-manager.sharedModules = [self.homeModules.theme];
  };

  flake.homeModules.theme = {pkgs, ...}: {
    stylix = {
      icons = {
        enable = true;
        package = pkgs.papirus-icon-theme;
        light = "Papirus-Dark";
        dark = "Papirus-Dark";
      };
      targets.zen-browser = {
        profileNames = ["default"];
      };
    };
  };
}
