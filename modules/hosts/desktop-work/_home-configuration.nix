{...}: {
  # Monitors and sound cards come from the home-rig machine module.
  modules = {
    # Browser
    defaultBrowser = "google-chrome";
    zen-browser.enable = true;
    google-chrome = {
      enable = true;
      initialSpawnWorkspace = "10";
    };

    # Code editors
    vscode.enable = true;
    zed-editor.enable = true;
    mitos-editor.enable = true;
    t3code.enable = true;
    herdr.enable = true;
    superwhisper.enable = true;

    # DevPod
    devpod.enable = true;

    # File managers
    nautilus.enable = true;

    # Misc
    spicetify.enable = true;
    vesktop.enable = true;
    tigervnc.enable = true;
    telegram.enable = true;
  };
}
