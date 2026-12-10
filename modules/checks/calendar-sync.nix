# checks.calendar-sync: tests/calendar-sync/run.sh in the build sandbox. The
# test already answers from a fake caldir, so it needs no network.
{self, ...}: {
  perSystem = {pkgs, ...}: {
    checks.calendar-sync =
      pkgs.runCommand "calendar-sync" {
        nativeBuildInputs = with pkgs; [jq gawk tzdata];
      } ''
        mkdir -p repo/modules/home/quickshell/config/plugins/panels/calendar repo/tests
        cp -r ${self}/modules/home/quickshell/config/plugins/panels/calendar/sync repo/modules/home/quickshell/config/plugins/panels/calendar/
        cp -r ${self}/tests/calendar-sync repo/tests/
        chmod -R u+w repo
        patchShebangs repo
        CALENDAR_SYNC_TEST_SHELL=1 TZDIR=${pkgs.tzdata}/share/zoneinfo bash repo/tests/calendar-sync/run.sh
        touch $out
      '';
  };
}
