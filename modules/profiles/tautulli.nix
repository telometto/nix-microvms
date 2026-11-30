{ lib, config, ... }:
{
  options.microvmServices.tautulli.enable = lib.mkEnableOption "the Tautulli Plex statistics MicroVM profile";

  config = lib.mkIf config.microvmServices.tautulli.enable {
    services.tautulli.enable = lib.mkDefault true;
    microvmServices.volumes.tautulli = import ./_state-volume.nix {
      inherit lib;
      name = "tautulli";
      path = config.services.tautulli.dataDir;
    };
    services.tautulli.configFile = lib.mkDefault "${config.services.tautulli.dataDir}/config.ini";
  };
}
