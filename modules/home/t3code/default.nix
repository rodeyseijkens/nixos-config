{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
with lib;
let
  cfg = config.modules.t3code;
  system = pkgs.stdenv.hostPlatform.system;
  versions = import "${inputs.t3code.outPath}/versions.nix";

  # Local override: T3 Code's diff/code syntax is hardcoded to the Pierre
  # palettes and ignores the selected theme. _package.nix swaps in the Gruvbox
  # palettes (and Codey's Gruvbox diff accents) during the AppImage extraction.
  t3codeGruvbox = pkgs.callPackage ./_package.nix {
    inherit (versions.stable) version hash url;
  };

  # T3 Code's "Open in" menu is a hardcoded list that shows an editor when its
  # command is on PATH. This borrows the unused Trae entry to open Codey in
  # Ghostty. T3 Code calls it as one of:
  #   trae --new-window <dir> | trae --goto <file:line[:col]> | trae <path>
  # Codey reviews a whole repo, so files open the repo that contains them.
  codeyEditor = pkgs.writeShellScriptBin "trae" ''
    case "''${1:-}" in --new-window | --goto) shift ;; esac
    target=''${1:-$PWD}

    if [ ! -e "$target" ] && [[ $target =~ ^(.+):[0-9]+$ ]]; then
      target=''${BASH_REMATCH[1]}
      if [ ! -e "$target" ] && [[ $target =~ ^(.+):[0-9]+$ ]]; then
        target=''${BASH_REMATCH[1]}
      fi
    fi
    while [ ! -d "$target" ]; do target=$(dirname -- "$target"); done

    exec ghostty --working-directory="$target" -e codey
  '';
in {
  options.modules.t3code = {
    gruvboxSyntax = mkOption {
      type = types.bool;
      default = true;
      description = "Use Gruvbox colors for T3 Code's diff/code syntax highlighting.";
    };
  };

  config = {
    home.packages = [
      (
        if cfg.gruvboxSyntax
        then t3codeGruvbox
        else inputs.t3code.packages.${system}.t3code
      )
      codeyEditor
    ];

    # Kilo only enables its `question` tool for app/cli/desktop/vscode and has
    # no ACP bridge for it. `kilo acp` sets KILO_CLIENT too late, so the ACP
    # session inherits the `cli` default and gets a tool it can never answer.
    xdg.desktopEntries.t3code = {
      name = "T3 Code (Beta)";
      comment = "Control surface for coding agents";
      exec = "env KILO_CLIENT=acp t3code %U";
      icon = "t3code";
      categories = ["Development"];
      settings.StartupWMClass = "t3code";
    };
  };
}
