{inputs, ...}: {
  # The RSI launcher from nix-citizen, with the file limit Star Citizen needs.
  flake.nixosModules.star-citizen = {
    lib,
    pkgs,
    ...
  }: {
    nix.settings = {
      substituters = lib.mkAfter ["https://nix-citizen.cachix.org"];
      trusted-public-keys = lib.mkAfter ["nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="];
    };

    environment.systemPackages = [
      inputs.nix-citizen.packages.${pkgs.stdenv.hostPlatform.system}.rsi-launcher
    ];

    boot.kernel.sysctl = {
      "fs.file-max" = 524288;
    };
  };
}
