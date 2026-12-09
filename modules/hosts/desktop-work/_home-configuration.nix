{...}: {
  # Monitors and sound cards come from the home-rig machine module; Chrome,
  # DevPod and TigerVNC from the workstation feature.
  modules = {
    # Browser
    zen-browser.enable = true;

    # Code editors
    vscode.enable = true;
    zed-editor.enable = true;
    mitos-editor.enable = true;
    t3code.enable = true;
    herdr.enable = true;
    superwhisper.enable = true;

    # File managers
    nautilus.enable = true;

    # Misc
    spicetify.enable = true;
    vesktop.enable = true;
    telegram.enable = true;
  };
}
