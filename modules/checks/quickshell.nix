# checks.qml-lint and checks.qml-test, plus the qml-check, qml-regen and
# qml-test commands that the dev shell runs against the working tree.
{self, ...}: {
  perSystem = {pkgs, ...}: let
    qmlImports = "${pkgs.qt6.qtdeclarative}/lib/qt-6/qml";

    # The real Colors.qml is generated at HM switch, so linting needs a
    # stand-in. It comes from the same _tokens.nix as quickshell/default.nix,
    # so the shapes cannot drift, and the repo's dev-run copy (qml-regen)
    # comes from the exact same bytes.
    theme = import ../features/theme/_theme.nix;
    devColors = pkgs.writeText "dev-Colors.qml" (import ../home/quickshell/_tokens.nix {
      colors = theme.palette;
      inherit (theme) font;
    });

    repoConfig = ''"$(${pkgs.git}/bin/git rev-parse --show-toplevel)/modules/home/quickshell/config"'';

    qml-lint = pkgs.writeShellScriptBin "qml-lint" ''
      set -euo pipefail
      CFG="''${1:?usage: qml-lint <config-dir>}"
      STAGE="$(mktemp -d)"
      trap 'rm -rf "''${STAGE}"' EXIT
      cp -r "''${CFG}/"* "''${STAGE}/"
      chmod -R u+w "''${STAGE}"
      # Quickshell resolves `qs.Commons` / `qs.Ui` against the config root.
      # qmllint has no such mapping, so expose the stage as its own `qs` root.
      ln -s "''${STAGE}" "''${STAGE}/qs"
      # Lint always reads the _tokens.nix stand-in, never the repo copy.
      cp -f "${devColors}" "''${STAGE}/Colors.qml"
      # Seam enforcement: local popups use ScreenPopup.qml; only the bar and
      # upstream Ui overlay primitives are separately allowlisted.
      SEAM_VIOLATIONS=$(
        grep -rlE 'ExclusionMode\.Ignore' "''${STAGE}" --include='*.qml' | grep -vE 'ScreenPopup\.qml|Ui/(OverlayWindow|SpeedTestOverlay)\.qml|plugins/bar/widgets/resonance/MediaWidget\.qml' || true
        grep -rl 'PanelWindow' "''${STAGE}" --include='*.qml' | grep -vE 'ScreenPopup\.qml|plugins/bar/Bar\.qml|Ui/(OverlayWindow|SpeedTestOverlay)\.qml|plugins/bar/widgets/resonance/MediaWidget\.qml' || true
        sort -u
      )
      if [ -n "''${SEAM_VIOLATIONS}" ]; then
        echo "qml-lint: FAIL — popup surface seam violated (PanelWindow/ExclusionMode outside ScreenPopup.qml, the bar, and upstream Ui overlay primitives):"
        echo "''${SEAM_VIOLATIONS}"
        exit 1
      fi
      OUT=$(${pkgs.qt6.qtdeclarative}/bin/qmllint -I "${pkgs.quickshell}/lib/qt-6/qml" -I "${qmlImports}" -I "''${STAGE}" $(find "''${STAGE}" -name '*.qml') 2>&1 || true)
      echo "''${OUT}"
      # Hard failures: syntax/parse errors or genuinely missing imports.
      # Known-benign (runtime-verified working): uncreatable-type
      # (PanelWindow/Singleton are backend-provided), unqualified/missing-property
      # (qmllint cannot see cross-file singletons), unresolved-type on margins
      # (grouped PanelWindow property), unresolved-type on rect (the grouped
      # PopupAnchor.rect in anchor {}), missing-type on Edges (runtime enum),
      # signal-handler-parameters on Process.onExited (QProcess type not in qmltypes),
      # "Warnings occurred while importing" aggregates (qmllint's own module-level
      # import noise; genuine per-type import failures carry their [import] tag
      # on their own Warning line and still fail below).
      if echo "''${OUT}" | grep -E '^Error' | grep -q .; then
        echo "qml-lint: FAIL"
        exit 1
      fi
      if echo "''${OUT}" | grep -E '^(Error|Warning):' | grep -E '\[(syntax|parse|import|missing-type|unresolved-alias|signal-handler-parameters|unresolved-type)\]' | grep -v -i -E 'edges|gravity|margins|adjustment|anchor|Type rect is used|AuthFlow|onexited|Warnings occurred while importing' | grep -q .; then
        echo "qml-lint: FAIL"
        exit 1
      fi
      echo "qml-lint: PASS"
    '';

    # qml-lint plus the drift check on the gitignored dev-run Colors.qml,
    # which only exists in a working tree.
    qml-check = pkgs.writeShellScriptBin "qml-check" ''
      set -euo pipefail
      CFG="''${1:-${repoConfig}}"
      if [ -f "''${CFG}/Colors.qml" ]; then
        if ! diff -q "${devColors}" "''${CFG}/Colors.qml" >/dev/null; then
          echo "qml-check: FAIL — repo Colors.qml drifted from _tokens.nix; run: qml-regen"
          diff "${devColors}" "''${CFG}/Colors.qml" || true
          exit 1
        fi
      else
        echo "qml-check: WARN — no repo Colors.qml under ''${CFG}; drift check skipped"
      fi
      exec ${qml-lint}/bin/qml-lint "''${CFG}"
    '';

    qml-regen = pkgs.writeShellScriptBin "qml-regen" ''
      set -euo pipefail
      CFG="''${1:-${repoConfig}}"
      cp -f "${devColors}" "''${CFG}/Colors.qml"
      echo "repo Colors.qml regenerated from _tokens.nix"
    '';

    qml-test = pkgs.writeShellScriptBin "qml-test" ''
      set -euo pipefail
      # Plain qml cannot load Quickshell's plugins, and the services and Ui
      # qmldirs name types that need them, so Lib.qml and PanelCursor.qml run
      # from staged copies with a qmldir of their own (qml-tests/lib). The
      # stage keeps the repo layout for run.qml's relative imports.
      # It runs the checkout it is called from, or the repo given as $1.
      REPO="''${1:-$(${pkgs.git}/bin/git rev-parse --show-toplevel)}"
      STAGE=$(mktemp -d)
      trap 'rm -rf "''${STAGE}"' EXIT
      mkdir -p "''${STAGE}/modules/home/quickshell"
      cp -r "''${REPO}/tests" "''${STAGE}/tests"
      cp -r "''${REPO}/modules/home/quickshell/config" "''${STAGE}/modules/home/quickshell/config"
      chmod -R u+w "''${STAGE}"
      cp "''${STAGE}/modules/home/quickshell/config/services/Lib.qml" "''${STAGE}/tests/qml-tests/lib/Lib.qml"
      cp "''${STAGE}/modules/home/quickshell/config/Ui/PanelCursor.qml" "''${STAGE}/tests/qml-tests/lib/PanelCursor.qml"
      # Qt logs to the journal when stderr is not a terminal; the verdict
      # below reads stderr. Only the runner's own Qt modules are imported.
      OUT=$(QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen \
        QML2_IMPORT_PATH="${qmlImports}" QML_IMPORT_PATH= \
        timeout 60 ${pkgs.qt6.qtdeclarative}/bin/qml "''${STAGE}/tests/qml-tests/run.qml" 2>&1 || true)
      echo "''${OUT}"
      if echo "''${OUT}" | grep -q FAIL || ! echo "''${OUT}" | grep -q "ALL PASSED"; then
        echo "qml-test: FAIL"
        exit 1
      fi
      echo "qml-test: PASS"
    '';
  in {
    packages = {inherit qml-lint qml-check qml-regen qml-test;};

    checks = {
      qml-lint = pkgs.runCommand "qml-lint" {} ''
        ${qml-lint}/bin/qml-lint ${self}/modules/home/quickshell/config
        touch $out
      '';
      qml-test = pkgs.runCommand "qml-test" {} ''
        HOME="$TMPDIR" ${qml-test}/bin/qml-test ${self}
        touch $out
      '';
    };
  };
}
