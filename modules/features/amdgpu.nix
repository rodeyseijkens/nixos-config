{
  # AMD GPU: the amdgpu X driver and ROCm's HIP runtime at /opt/rocm/hip.
  flake.nixosModules.amdgpu = {pkgs, ...}: {
    systemd.tmpfiles.rules = ["L+    /opt/rocm/hip   -    -    -     -    ${pkgs.rocmPackages.clr}"];
    services.xserver.videoDrivers = ["amdgpu"];
  };
}
