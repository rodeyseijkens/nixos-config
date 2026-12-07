{
  config,
  lib,
  pkgs,
  username,
  ...
}: let
  cfg = config.modules.portless;
  userHome = config.users.users.${username}.home;
  stateDir = "${userHome}/.portless";
  managedCa = ./portless-ca.pem;
  managedCaKey = config.sops.secrets.portless-ca-key.path;
in {
  options.modules.portless.enable = lib.mkEnableOption "portless local HTTPS proxy";

  config = lib.mkIf cfg.enable {
    # Keep the trust anchor in the flake, and its signing key in SOPS. The
    # activation script seeds Portless's state from these managed files.
    security.pki.certificateFiles = [managedCa];

    sops.secrets.portless-ca-key = {
      sopsFile = ../../../secrets/portless-ca-key.yaml;
      key = "portless-ca-key";
      format = "yaml";
      owner = username;
      mode = "0400";
    };

    # Allow portless to bind HTTPS/HTTP ports without sudo.
    boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 0;

    # Portless generates per-host certificates under its state directory. If
    # another host has a different local CA, preserve those certificates before
    # seeding the shared CA so Portless will generate new ones under that CA.
    # NixOS runs user activation scripts through the user's nixos-activation unit.
    system.userActivationScripts.portlessCaSetup = {
      text = ''
        if [ "$(id -un)" = "${username}" ]; then
          stateDir="${stateDir}"
          ca="${managedCa}"
          caKey="${managedCaKey}"
          # Portless treats the CA as trusted when this file contains its SHA-256.
          marker="$stateDir/ca.trusted"

          if [ ! -r "$caKey" ]; then
            ${pkgs.coreutils}/bin/echo "portless: $caKey is missing; skipping CA setup" >&2
          else
            ${pkgs.coreutils}/bin/mkdir -p -m 0700 "$stateDir"

            # Preserve any previous local CA and certificates before replacing them.
            if ! ${pkgs.diffutils}/bin/cmp -s "$stateDir/ca.pem" "$ca" || \
              ! ${pkgs.diffutils}/bin/cmp -s "$stateDir/ca-key.pem" "$caKey"; then
              if [ -e "$stateDir/ca.pem" ] || [ -e "$stateDir/ca-key.pem" ] || \
                [ -e "$stateDir/server.pem" ] || [ -e "$stateDir/server-key.pem" ] || \
                [ -e "$stateDir/ca.srl" ] || [ -d "$stateDir/host-certs" ]; then
                backupDir="$(${pkgs.coreutils}/bin/mktemp -d "$stateDir/previous-ca.XXXXXXXX")"
                for file in ca.pem ca-key.pem server.pem server-key.pem ca.srl; do
                  if [ -e "$stateDir/$file" ]; then
                    ${pkgs.coreutils}/bin/mv "$stateDir/$file" "$backupDir/$file"
                  fi
                done
                if [ -d "$stateDir/host-certs" ]; then
                  ${pkgs.coreutils}/bin/mv "$stateDir/host-certs" "$backupDir/host-certs"
                fi
              fi
            fi

            ${pkgs.coreutils}/bin/install -m 0644 "$ca" "$stateDir/ca.pem.tmp"
            ${pkgs.coreutils}/bin/mv "$stateDir/ca.pem.tmp" "$stateDir/ca.pem"
            ${pkgs.coreutils}/bin/install -m 0600 "$caKey" "$stateDir/ca-key.pem.tmp"
            ${pkgs.coreutils}/bin/mv "$stateDir/ca-key.pem.tmp" "$stateDir/ca-key.pem"
            ${pkgs.coreutils}/bin/sha256sum "$stateDir/ca.pem" \
              | ${pkgs.coreutils}/bin/cut -d' ' -f1 > "$marker.tmp"
            ${pkgs.coreutils}/bin/mv "$marker.tmp" "$marker"
          fi
        fi
      '';
    };
  };
}
