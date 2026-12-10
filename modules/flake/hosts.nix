{
  inputs,
  self,
  config,
  lib,
  ...
}: let
  inherit (lib) mkOption types;
in {
  # The module lists are raw rather than deferredModule: deferredModule wraps
  # each entry one import level deeper, and the module system collects imports
  # breadth-first, so list options such as nix.settings.substituters would merge
  # in a different order.
  options.hosts = mkOption {
    description = ''
      One entry per NixOS host, named by its hostname. Each becomes
      flake.nixosConfigurations.<name>, built from base, the host's NixOS
      modules and its Home Manager modules for the user.
    '';
    default = {};
    type = types.attrsOf (types.submodule {
      options = {
        modules = mkOption {
          type = types.listOf types.raw;
          default = [];
          description = "NixOS modules for the host, on top of base.";
        };
        homeModules = mkOption {
          type = types.listOf types.raw;
          default = [];
          description = "Home Manager modules for the host's user.";
        };
      };
    });
  };

  config.flake.nixosConfigurations =
    lib.mapAttrs (name: host:
      inputs.nixpkgs.lib.nixosSystem {
        specialArgs = config.nixosSpecialArgs;
        modules =
          [self.nixosModules.base]
          ++ host.modules
          ++ [
            ({username, ...}: {
              networking.hostName = name;
              home-manager.users.${username}.imports = host.homeModules;
            })
          ];
      })
    config.hosts;
}
