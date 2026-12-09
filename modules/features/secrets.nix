{
  inputs,
  self,
  ...
}: {
  # sops-nix with the shared secrets file, and the git credentials it holds.
  # Importing the NixOS module brings the Home Manager half along: the git
  # credential helper and the nix-update alias, both reading the secret from
  # the path sops-nix reports.
  flake.nixosModules.secrets = {
    lib,
    username,
    ...
  }: let
    sharedSecretsFile = ../../secrets/secrets.yaml;
  in {
    imports = [
      inputs.sops-nix.nixosModules.sops
    ];

    sops = {
      defaultSopsFile = sharedSecretsFile;
      # Use age for encryption (more modern than GPG)
      age = {
        # Automatically import host SSH keys as age keys
        sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
        # Path where age keys are stored
        keyFile = "/var/lib/sops-nix/key.txt";
        # Generate the key file if it doesn't exist
        generateKey = true;
      };

      # Materialized only when secrets/secrets.yaml exists (a fresh clone has
      # only secrets.yaml.example).
      secrets = lib.mkIf (builtins.pathExists sharedSecretsFile) {
        git-credentials = {
          sopsFile = sharedSecretsFile;
          owner = username;
          mode = "0400";
        };
      };
    };

    home-manager.sharedModules = [self.homeModules.secrets];
  };

  flake.homeModules.secrets = {
    lib,
    pkgs,
    osConfig,
    ...
  }: let
    gitCredentials = osConfig.sops.secrets.git-credentials.path;

    # Read-only git credential helper: sops-nix manages the file, so store and
    # erase do nothing.
    git-credential-sops = pkgs.writeShellScriptBin "git-credential-sops" ''
      set -eu

      store_file="${gitCredentials}"
      action="''${1:-}"

      case "$action" in
        get)
          if [ -r "$store_file" ]; then
            git credential-store --file "$store_file" get
          fi
          ;;
        *)
          exit 0
          ;;
      esac
    '';
  in
    lib.mkIf (osConfig.sops.secrets ? git-credentials) {
      home.packages = [git-credential-sops];

      programs.git.settings.credential.helper = "sops";

      programs.zsh.shellAliases = {
        nix-update = ''nix flake update --option access-tokens "github.com=$(sed -n 's#https://[^:]*:\([^@]*\)@github\.com#\1#p' ${gitCredentials} | head -n1)"'';
        nix-update-commit = "nix-update && git add flake.lock && git commit -m 'chore: :package: update flake.lock'";
      };
    };
}
