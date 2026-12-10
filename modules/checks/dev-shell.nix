# `nix develop`: the tools behind the checks, to run them on the working tree.
{
  perSystem = {
    pkgs,
    config,
    ...
  }: {
    devShells.default = pkgs.mkShell {
      packages = with config.packages;
        [qml-check qml-lint qml-regen qml-test hyprvalidate]
        ++ (with pkgs; [lua5_5 lua-language-server quickshell qt6.qtdeclarative]);
      shellHook = ''
        echo "nix flake check          run every check (hypr-<host>, qml-lint, qml-test, calendar-sync)"
        echo "qml-check [config-dir]   lint the working tree's QML and check Colors.qml drift"
        echo "qml-regen [config-dir]   regenerate the gitignored dev-run Colors.qml from _tokens.nix"
        echo "qml-test [repo]          run the headless QML unit tests (tests/qml-tests)"
        echo "tests/aarambh/run.sh     boot test in QEMU (not a flake check: it needs KVM)"
      '';
    };
  };
}
