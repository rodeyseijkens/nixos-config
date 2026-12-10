{...}: {
  # GPU, boot loader, CPU governor and monitors come from the office-rig machine
  # module.
  networking.firewall.allowedTCPPortsCustom = [];
}
