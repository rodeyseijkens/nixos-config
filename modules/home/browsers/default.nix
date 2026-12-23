{lib, ...}: {
  options.modules.defaultBrowser = lib.mkOption {
    type = lib.types.enum ["zen-beta" "google-chrome" "ardia"];
    default = "zen-beta";
    description = "Default browser for xdg defaults, BROWSER and the super+b binding";
  };
}
