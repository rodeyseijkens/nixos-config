{...}: {
  imports = [
    ./drivers/amd-drivers.nix
    ./drivers/nvidia-drivers.nix
    ./bootloader.nix
    ./aarambh
    ./hardware.nix
    ./xserver.nix
    ./network.nix
    ./secrets.nix
    ./nh.nix
    ./pipewire.nix
    ./portless
    ./program.nix
    ./security.nix
    ./services.nix
    ./system.nix
    ./flatpak.nix
    ./user.nix
    ./wayland.nix
    ./stylix.nix

    # gaming
    ./gaming/steam.nix
    ./gaming/star-citizen.nix
  ];
}
