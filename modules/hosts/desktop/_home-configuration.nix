{...}: {
  # Monitors and sound cards come from the home-rig machine module.
  modules = {
    # Browser
    zen-browser = {
      enable = true;
      initialSpawnWorkspace = "10";
    };

    # Code editors
    vscode.enable = true;
    zed-editor.enable = true;
    mitos-editor.enable = true;
    t3code.enable = true;
    herdr.enable = true;

    # File managers
    nautilus.enable = true;

    # Misc
    spicetify.enable = true;
    vesktop.enable = true;
    obs-studio.enable = true;
    printing3d.enable = true;
    tiled.enable = true;
    superwhisper.enable = true;
    telegram.enable = true;
  };
}
