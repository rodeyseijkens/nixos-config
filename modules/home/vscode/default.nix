{
  lib,
  config,
  ...
}: {
  config = {
    # Writable settings and keybindings using out-of-store symlinks
    home.file.".config/Code/User/settings.json".source = lib.mkForce (
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/modules/home/vscode/settings.json"
    );
    home.file.".config/Code/User/keybindings.json".source = lib.mkForce (
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/modules/home/vscode/keybindings.json"
    );

    stylix.targets.vscode.enable = false;

    # Extensions come from VS Code Settings Sync, not Nix.
    programs.vscode.enable = true;
  };
}
