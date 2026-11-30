{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.microvmServices.trigger;
  composeArgs =
    lib.concatMap (path: [
      "--file"
      path
    ]) cfg.composeFiles
    ++ lib.concatMap (path: [
      "--env-file"
      path
    ]) cfg.environmentFiles
    ++ [
      "--project-name"
      cfg.projectName
    ];
  compose = "${lib.getExe config.virtualisation.docker.package} compose ${lib.escapeShellArgs composeArgs}";
in
{
  options.microvmServices.trigger = {
    enable = lib.mkEnableOption "the caller-supplied Trigger.dev Compose MicroVM profile";
    composeFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Absolute runtime paths to Compose files describing your complete Trigger.dev deployment. Files are read by Docker at startup, never during Nix evaluation.";
    };
    environmentFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Absolute runtime paths to Compose environment files, including caller-provisioned credentials.";
    };
    projectName = lib.mkOption {
      type = lib.types.strMatching "[a-z0-9][a-z0-9_-]*";
      default = "trigger";
      description = "Docker Compose project name used for both startup and shutdown.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.composeFiles != [ ];
        message = "microvmServices.trigger requires caller-supplied composeFiles for the complete Trigger.dev stack.";
      }
      {
        assertion = lib.all (lib.hasPrefix "/") (cfg.composeFiles ++ cfg.environmentFiles);
        message = "microvmServices.trigger composeFiles and environmentFiles must be absolute runtime paths.";
      }
    ];
    virtualisation.docker = {
      enable = lib.mkDefault true;
      daemon.settings.data-root = lib.mkDefault "/var/lib/docker";
    };
    microvmServices.volumes.trigger-docker = import ./_state-volume.nix {
      inherit lib;
      name = "trigger-docker";
      path = config.virtualisation.docker.daemon.settings.data-root;
      size = 51200;
    };
    systemd.services.trigger-compose = {
      description = "Caller-supplied Trigger.dev Compose deployment";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [
        "docker.service"
        "network-online.target"
      ];
      requires = [ "docker.service" ];
      path = [ pkgs.docker-compose ];
      unitConfig.RequiresMountsFor = [ config.microvmServices.volumes.trigger-docker.mountPoint ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${compose} up --detach --remove-orphans";
        ExecStop = "${compose} down";
        TimeoutStartSec = "infinity";
        TimeoutStopSec = "120";
      };
    };
  };
}
