{
  pkgs,
  config,
  lib,
  inputs,
  ...
}: let
  cachyos = config.boot.kernelVariant == "cachyos";
in {
  options = {
    boot.kernelVariant = lib.mkOption {
      type = lib.types.str;
      default = "zen";
      description = "Kernel variant to use (zen, latest, lts, cachyos, etc.)";
    };
  };

  config = lib.mkMerge [
    {
      boot.loader.efi.canTouchEfiVariables = lib.mkIf config.boot.loader.systemd-boot.enable true;
      boot.loader.systemd-boot.configurationLimit = lib.mkIf config.boot.loader.systemd-boot.enable 5;

      # Kernel selection based on variant option
      boot.kernelPackages =
        if config.boot.kernelVariant == "zen"
        then pkgs.linuxPackages_zen
        else if config.boot.kernelVariant == "latest"
        then pkgs.linuxPackages_latest
        else if config.boot.kernelVariant == "lts"
        then pkgs.linuxPackages
        else if cachyos
        # BORE scheduler, Clang ThinLTO, built for x86-64-v3 (Zen 3 and newer).
        then pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto-x86_64-v3
        else pkgs.linuxPackages_zen; # default fallback

      boot.supportedFilesystems = ["ntfs"];
    }

    (lib.mkIf cachyos {
      # pinned builds against the flake's own nixpkgs so kernels come from the
      # binary cache below instead of compiling locally.
      nixpkgs.overlays = [inputs.nix-cachyos-kernel.overlays.pinned];

      nix.settings = {
        substituters = ["https://cache.lantian.pub/lantian"];
        trusted-public-keys = ["lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="];
      };
    })
  ];
}
