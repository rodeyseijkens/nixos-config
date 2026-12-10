# The theme's values, written once. ./default.nix feeds them to Stylix and
# modules/checks/quickshell.nix reads them for its Colors.qml stand-in. Every other module
# reads them back from Stylix: config.lib.stylix.colors and config.stylix.fonts.
{
  # base16, without the leading "#".
  palette = {
    base00 = "1D2021"; # ----
    base01 = "3C3836"; # ---
    base02 = "504945"; # --
    base03 = "665C54"; # -
    base04 = "BDAE93"; # +
    base05 = "D5C4A1"; # ++
    base06 = "EBDBB2"; # +++
    base07 = "FBF1C7"; # ++++
    base08 = "FB4934"; # red
    base09 = "FE8019"; # orange
    base0A = "D79921"; # yellow
    base0B = "458588"; # blue
    base0C = "689D6A"; # aqua/cyan
    base0D = "98971A"; # green
    base0E = "D16286"; # purple
    base0F = "D65D0E"; # dark orange
  };

  font = "Maple Mono NF CN";
  fontSize = 12;
}
