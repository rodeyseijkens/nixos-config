{
  inputs,
  self,
  ...
}: {
  # Steam with gamescope and Proton GE. Importing the NixOS module brings the
  # Home Manager half along, so the window rules and bind only exist where
  # Steam does.
  flake.nixosModules.gaming = {
    lib,
    pkgs,
    ...
  }: {
    imports = [
      inputs.nix-gaming.nixosModules.platformOptimizations
    ];

    nix.settings = {
      substituters = lib.mkAfter ["https://nix-gaming.cachix.org"];
      trusted-public-keys = lib.mkAfter ["nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="];
    };

    programs = {
      steam = {
        enable = true;

        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = false;

        gamescopeSession.enable = true;

        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];

        platformOptimizations.enable = true;
      };

      gamescope = {
        enable = true;
        # Workaround for nixpkgs issue #523200 / bubblewrap 0.11.2.
        # With Steam gamescope sessions enabled, capSysNice=true makes Steam
        # try setuid bubblewrap, which now fails to start.
        capSysNice = false;
        args = [
          "--rt"
          "--expose-wayland"
        ];
      };
    };

    environment.systemPackages = with pkgs; [
      protonplus
    ];

    home-manager.sharedModules = [self.homeModules.gaming];
  };

  flake.homeModules.gaming = {lib, ...}: {
    modules.hyprland.chatAndGames = lib.mkAfter ["steam"];

    wayland.windowManager.hyprland.settings.window_rule = [
      {
        match.class = "^(steam)$";
        workspace = "9";
      }
      {
        match.float = true;
        match.title = "^(Steam)$";
        center = true;
      }
      # Workspace 5 is the gaming workspace.
      {
        match.class = "^(dota2)$";
        workspace = "5";
      }
      {
        match.class = "^(steam_app_3164500)$";
        workspace = "5";
      }
      # Games launched through gamescope (e.g. Deadlock) use gamescope as their
      # window class, so send any of them to the gaming workspace.
      {
        match.class = "(?i).*gamescope.*";
        workspace = "5";
      }
    ];
  };
}
