{
  description = "Rodey's nixos configuration";

  inputs = {
    # nixpkgs-unstable instead of nixos-unstable: linux_zen 7.3.4-zen2 fixes
    # the BH worker NULL-deref boot panic (NixOS/nixpkgs#587387, #586820).
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Dendritic layout: every file under modules/ is a flake-parts module.
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";
    caldir.url = "github:t4t5/caldir";
    caldir.inputs.nixpkgs.follows = "nixpkgs";

    # CachyOS kernels. The release branch only moves once Hydra has filled the
    # binary cache. Its nixpkgs must not follow ours: the kernel patches are
    # pinned to that nixpkgs revision.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    alejandra.url = "github:kamadorueda/alejandra/5.0.0";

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

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Ardia's own flake, which packages the official Linux tarball.
    ardia = {
      url = "github:ardia-browser/ardia";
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

    hex = {
      url = "github:anomalyco/hex";
      # Only its Home Manager module is used; features/hex.nix packages the
      # prebuilt release.
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    herdr-app = {
      url = "github:rodeyseijkens/herdr-app-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Every .nix file under modules/ is a flake-parts module (see modules/flake/).
  # modules/core and modules/home are still plain NixOS and Home Manager trees:
  # nixosModules.base and core/user.nix import them until their features move
  # into modules/features/.
  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;}
    (inputs.import-tree.matchNot "/(core|home)/.*" ./modules);
}
