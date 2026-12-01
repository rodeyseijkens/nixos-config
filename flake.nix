{
  description = "Rodey's nixos configuration";

  inputs = {
    # nixpkgs-unstable instead of nixos-unstable: linux_zen 7.3.4-zen2 fixes
    # the BH worker NULL-deref boot panic (NixOS/nixpkgs#587387, #586820).
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    caldir.url = "github:t4t5/caldir";
    caldir.inputs.nixpkgs.follows = "nixpkgs";
    nur.url = "github:nix-community/NUR";

    # CachyOS kernels. The release branch only moves once Hydra has filled the
    # binary cache. Its nixpkgs must not follow ours: the kernel patches are
    # pinned to that nixpkgs revision.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    alejandra.url = "github:kamadorueda/alejandra/4.0.0";

    nix-gaming.url = "github:fufexan/nix-gaming";
    nix-citizen = {
      url = "github:LovingMelody/nix-citizen";
      inputs.nix-gaming.follows = "nix-gaming";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprmag.url = "github:SIMULATAN/hyprmag";

    hypr-contrib = {
      url = "github:hyprwm/contrib";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };

    hyprpicker = {
      url = "github:hyprwm/hyprpicker";
      inputs.nixpkgs.follows = "hyprland/nixpkgs";
    };

    # Background computer use for agents (hyprctl hyprmasq, hyprmasq-input).
    # No follows: the plugin must stay on the Hyprland build it pins and tests.
    hyprmasq.url = "github:nyrda/hyprmasq";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:gerg-l/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gen-commit = {
      url = "github:rodeyseijkens/gen-commit";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    worktrunk.url = "github:max-sixty/worktrunk?ref=v0.37.0";

    elephant.url = "github:abenz1267/elephant";

    walker = {
      url = "github:abenz1267/walker";
      inputs.elephant.follows = "elephant";
    };

    mitos = {
      url = "github:rodeyseijkens/mitos-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    t3code = {
      url = "github:rodeyseijkens/t3code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    herdr-app = {
      url = "github:rodeyseijkens/herdr-app-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  # All outputs for the system (configs)
  outputs = {
    nixpkgs,
    self,
    stylix,
    ...
  } @ inputs: let
    username = "rodey";
    system = "x86_64-linux";
    # Centralized state version for NixOS and Home Manager
    stateVersion = "24.05";

    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };
    lib = nixpkgs.lib;

    # This lets us reuse the code to "create" a system
    # Credits go to sioodmy on this one!
    # https://github.com/sioodmy/dotfiles/blob/main/flake.nix
    mkSystem = pkgs: system: host:
      pkgs.lib.nixosSystem {
        system = system;
        modules = [
          # Hardware config (bootloader, kernel modules, filesystems, etc)
          # DO NOT USE MY HARDWARE CONFIG!! USE YOUR OWN!!
          ./hosts/${host}/hardware-configuration.nix
          # Stylix module
          stylix.nixosModules.stylix
          # General configuration (networking, sound, etc)
          ./modules/core
          # Host specific configuration and overrides
          ./hosts/${host}/configuration.nix
        ];
        specialArgs = {inherit inputs username host self stateVersion;};
      };
  in {
    nixosConfigurations = {
      # Now, defining a new system is can be done in one line
      #                                Architecture   Hostname
      desktop = mkSystem inputs.nixpkgs "x86_64-linux" "desktop";
      desktop-work = mkSystem inputs.nixpkgs "x86_64-linux" "desktop-work";
      desktop-office = mkSystem inputs.nixpkgs "x86_64-linux" "desktop-office";
    };

    # Formatter: use alejandra for consistent code formatting
    formatter.${system} = inputs.alejandra.packages.${system}.default;
  };
}
