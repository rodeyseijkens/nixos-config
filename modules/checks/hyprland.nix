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
      # hyprvalidate runs luac for its syntax gate: lua5_5 is the Lua that
      # Hyprland links.
      pkgs.runCommand "hypr-${host}" {nativeBuildInputs = [hyprvalidate pkgs.lua5_5 pkgs.lua-language-server];} ''
        # stdenv runs builders with -e; both tools exit non-zero on findings,
        # so STATUS collects the verdict instead. Here-strings, not pipes, feed
        # grep -q: an early match would SIGPIPE the echo and, under pipefail,
        # turn a hit into a miss.
        set +e -uo pipefail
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
        if ! grep -q 'Diagnosis complete' <<<"$OUT"; then
          echo "$OUT"
          echo "lua-language-server did not finish its check"
          STATUS=1
        elif grep -q 'Undefined field' <<<"$OUT"; then
          grep 'Undefined field' <<<"$OUT"
          STATUS=1
        fi

        # Exit 0 is clean, 1 is findings, anything else (a syntax error, a
        # missing tool) fails outright, and so does a crash. Three findings are hyprvalidate's own
        # mistakes: the schema defines hl.on as __HL_API.on, the second
        # SUPER + SHIFT + CTRL + HOME bind is the one that leaves the clean
        # submap, and the second Alt_R bind is hold-to-talk's release, which
        # hyprvalidate doesn't tell from the press.
        HV=$(hyprvalidate check ${configDir} --stub ${schema} 2>&1)
        case $? in
          0) ;;
          1)
            # A Python traceback also exits 1, without findings.
            if ! grep -q 'issue(s) found\.' <<<"$HV"; then
              echo "$HV"
              STATUS=1
            fi
            ISSUES=$(grep '\[' <<<"$HV" \
              | grep -v -F -e "hl.on: 'on' is not a member of HL.API" \
                -e "'SUPER + SHIFT + CTRL + HOME' is bound more than once" \
                -e "'Alt_R' is bound more than once" \
              || true)
            if [ -n "$ISSUES" ]; then
              echo "$ISSUES"
              STATUS=1
            fi
            ;;
          *)
            echo "$HV"
            STATUS=1
            ;;
        esac

        [ "$STATUS" -eq 0 ] && touch $out
        exit "$STATUS"
      '';
  in {
    packages.hyprvalidate = pkgs.callPackage ./_hyprvalidate.nix {};

    checks = lib.mapAttrs' (host: _: lib.nameValuePair "hypr-${host}" (hyprCheck host)) self.nixosConfigurations;
  };
}
