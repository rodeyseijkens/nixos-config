{inputs, ...}: {
  # Hex local voice dictation (github:anomalyco/hex), built from its flake and
  # run by its Home Manager module as a user service. Hyprland grants Hex's
  # portal shortcuts no key, so the binds come from binds.nix: hold Right Alt
  # to talk, SUPER + period to toggle. A host takes this or superwhisper, not
  # both.
  flake.homeModules.hex = {
    imports = [inputs.hex.homeManagerModules.hex];

    programs.hex = {
      enable = true;
      autostart = true;
      # Downloads the selected model at login when it is missing, so the
      # first dictation doesn't wait on it.
      installModel = true;
    };

    modules.hyprland.dictation = {
      toggle = "hex dictation toggle";
      holdStart = "hex dictation start";
      holdStop = "hex dictation stop";
    };
  };
}
