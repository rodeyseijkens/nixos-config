{
  pkgs,
  inputs,
  username,
  stateVersion,
  ...
}: {
  imports = [inputs.home-manager.nixosModules.home-manager];
  home-manager = {
    useUserPackages = true;
    useGlobalPkgs = true;
    backupFileExtension = "backup";
    extraSpecialArgs = {inherit inputs username stateVersion;};
    users.${username} = {
      # Every module under modules/home; the host adds its own home config.
      imports = [(inputs.import-tree ../home)];
      home.username = "${username}";
      home.homeDirectory = "/home/${username}";
      home.stateVersion = stateVersion;
      programs.home-manager.enable = true;
    };
  };

  users.users.${username} = {
    isNormalUser = true;
    description = "${username}";
    extraGroups = [
      "networkmanager"
      "wheel"
      # Access to input devices
      "input"
    ];
    shell = pkgs.zsh;
  };

  nix = {
    settings = {
      allowed-users = ["${username}"];
    };
  };
}
