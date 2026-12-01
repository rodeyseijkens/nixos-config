{
  host,
  lib,
  config,
  ...
}: {
  options = {
    networking.firewall.allowedTCPPortsCustom = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [];
      description = "Additional TCP ports to open in the firewall (host-specific)";
    };
    networking.firewall.allowedUDPPortsCustom = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [];
      description = "Additional UDP ports to open in the firewall (host-specific)";
    };
  };

  config = {
    networking = {
      hostName = "${host}";
      networkmanager.enable = true;
      nameservers = ["1.1.1.1" "1.0.0.1"];
      firewall = {
        enable = true;
        allowedTCPPorts = config.networking.firewall.allowedTCPPortsCustom;
        allowedUDPPorts = config.networking.firewall.allowedUDPPortsCustom;
      };
      enableIPv6 = false;
    };

    # Allow ipv4 https to work for vercel portless
    boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 0;

    # Without a country the kernel falls back to the "world" regulatory domain,
    # which disables every 6 GHz channel and only allows passive scans on 5 GHz.
    # The Steam Frame dongle then can never find the headset's hidden network.
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom=NL
    '';
  };
}
