# checks.hypr-<host>: each host's generated Hyprland config, checked against
# the hl.meta.lua schema of the Hyprland package that host deploys. Hosts come
# from self.nixosConfigurations, so a new host is checked without edits here.
{
  self,
  lib,
  config,
  ...
}: let
  inherit (config.nixosSpecialArgs) username;
in {
  perSystem = {
    pkgs,
    config,
    ...
  }: let
    inherit (config.packages) hyprvalidate;

    hyprCheck = host: let
      nixos = self.nixosConfigurations.${host}.config;
      hm = nixos.home-manager.users.${username};
      schema = "${nixos.programs.hyprland.package}/share/hypr/stubs/hl.meta.lua";
      hyprFiles = lib.filterAttrs (name: file: file.enable && lib.hasPrefix "hypr/" name) hm.xdg.configFile;
      configDir = pkgs.linkFarm "hypr-config-${host}" (lib.mapAttrsToList (name: file: {
          name = lib.removePrefix "hypr/" name;
          path = file.source;
        })
        hyprFiles);
    in
      pkgs.runCommand "hypr-${host}" {nativeBuildInputs = [hyprvalidate pkgs.lua-language-server];} ''
        set -uo pipefail
        STATUS=0

        # Without these inputs both tools would report nothing and pass.
        if [ ! -f ${schema} ]; then
          echo "no hl.meta.lua in ${nixos.programs.hyprland.package}"
          exit 1
        fi
        if [ ! -f ${configDir}/hyprland.lua ]; then
          echo "no hypr/hyprland.lua in ${host}'s Home Manager config"
          exit 1
        fi

        # Type check against the real schema; no mocks.
        WORK="$TMPDIR/luals"
        mkdir -p "$WORK"
        cp -L ${configDir}/*.lua "$WORK/"
        cp -L ${schema} "$WORK/hl.meta.lua"
        chmod -R u+w "$WORK"
        echo '{"workspace.library": ["."], "diagnostics.severity.undefined-field": "Warning"}' > "$WORK/.luarc.json"
        OUT=$(HOME="$TMPDIR" lua-language-server --check "$WORK" \
          --logpath "$TMPDIR/luals-log" --metapath "$TMPDIR/luals-meta" 2>&1 || true)
        if echo "$OUT" | grep -q 'Undefined field'; then
          echo "$OUT" | grep 'Undefined field'
          STATUS=1
        fi

        # hyprvalidate does not know the animation, bezier and workspace
        # keywords, so those reports are noise.
        ISSUES=$(hyprvalidate check ${configDir} --stub ${schema} 2>&1 \
          | grep "\[" \
          | grep -v "'animations\\.animation' is not a known" \
          | grep -v "'animations\\.bezier' is not a known" \
          | grep -v "'workspace' is not a known" \
          || true)
        if [ -n "$ISSUES" ]; then
          echo "$ISSUES"
          STATUS=1
        fi

        [ "$STATUS" -eq 0 ] && touch $out
        exit "$STATUS"
      '';
  in {
    packages.hyprvalidate = pkgs.callPackage ./_hyprvalidate.nix {};

    checks = lib.mapAttrs' (host: _: lib.nameValuePair "hypr-${host}" (hyprCheck host)) self.nixosConfigurations;
  };
}
