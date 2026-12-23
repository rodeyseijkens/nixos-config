{
  pkgs,
  inputs,
  ...
}: {
  # Ardia, a Chromium-based browser, installed next to Zen. The stable build
  # from Ardia's flake; use .nightly for the nightly channel. It needs Vulkan
  # (hardware.graphics) and a Secret Service provider (gnome-keyring), which
  # every host already has.
  home.packages = [
    inputs.ardia.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
