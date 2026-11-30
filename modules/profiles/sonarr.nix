{ lib, config, ... }:
{
  options.microvmServices.sonarr.enable = lib.mkEnableOption "the Sonarr series management MicroVM profile";

  config = lib.mkIf config.microvmServices.sonarr.enable {
    services.sonarr.enable = lib.mkDefault true;
    microvmServices.volumes.sonarr = import ./_state-volume.nix {
      inherit lib;
      name = "sonarr";
      path = config.services.sonarr.dataDir;
    };
    systemd.tmpfiles.settings = lib.mkIf config.services.sonarr.enable {
      microvm-sonarr.${config.services.sonarr.dataDir}.d = {
        inherit (config.services.sonarr) user group;
        mode = "0700";
      };
    };
  };
}
