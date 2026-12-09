{
  # DevPod desktop with the AWS and Docker CLIs it drives, and the SSH agent
  # socket where DevPod looks for it.
  flake.homeModules.devpod = {pkgs, ...}: {
    services.ssh-agent.enable = true;

    systemd.user.services.devpod-ssh-symlink = {
      Unit = {
        Description = "Create SSH agent symlink for DevPod";
        After = ["ssh-agent.service"];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${pkgs.bash}/bin/bash -c 'mkdir -p %t/keyring && ln -sf %t/ssh-agent %t/keyring/ssh'";
        RemainAfterExit = true;
      };
      Install.WantedBy = ["default.target"];
    };

    home.packages = with pkgs; [
      devpod-desktop
      awscli2
      docker
    ];
  };
}
