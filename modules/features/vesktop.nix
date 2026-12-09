{
  # Vesktop (Discord). It opens discord:// links and joins the SUPER SHIFT+D
  # chat-and-games launcher.
  flake.homeModules.vesktop = {
    lib,
    pkgs,
    ...
  }: {
    home.packages = with pkgs; [
      vesktop
    ];
    modules.hyprland.chatAndGames = lib.mkBefore ["vesktop"];

    xdg.mimeApps = {
      associations.added."x-scheme-handler/discord" = ["vesktop.desktop"];
      defaultApplications."x-scheme-handler/discord" = ["vesktop.desktop"];
    };
  };
}
