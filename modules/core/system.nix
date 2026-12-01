{
  self,
  pkgs,
  lib,
  inputs,
  username,
  stateVersion,
  ...
}: {
  nix = {
    settings = {
      cores = 8; # CPU cores per build job
      max-jobs = 10; # Max parallel build jobs
      auto-optimise-store = true;
      experimental-features = ["nix-command" "flakes"];
      substituters = lib.mkAfter [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://nix-gaming.cachix.org"
        "https://hyprland.cachix.org"
        "https://nix-citizen.cachix.org"
        "https://walker.cachix.org"
        "https://walker-git.cachix.org"
        "https://cache.numtide.com"
        "https://cache.lantian.pub/lantian"
      ];
      trusted-public-keys = lib.mkAfter [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="
        "walker.cachix.org-1:fG8q+uAaMqhsMxWjwvk0IMb4mFPFLqHjuvfwQxE4oJM="
        "walker-git.cachix.org-1:vmC0ocfPWh0S/vRAQGtChuiZBTAe4wiKDeyyXM0/7pM="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
    };
  };
  nixpkgs = {
    overlays = [
      inputs.nur.overlays.default
      inputs.gen-commit.overlays.default
    ];
  };

  environment.systemPackages = with pkgs; [
    wget
    git
    ntfs3g
    # Build toolchain for `mise` to compile Node/Ruby/Python/etc. from source
    # when a prebuilt binary isn't available for the current platform/version.
    gcc
    gnumake
  ];

  time.timeZone = lib.mkDefault "Europe/Amsterdam";
  i18n.defaultLocale = "en_US.UTF-8";
  nixpkgs.config.allowUnfree = true;
  system.stateVersion = stateVersion;
}
