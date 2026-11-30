{ lib, config, ... }:
{
  options.microvmServices.radarr.enable = lib.mkEnableOption "the Radarr movie management MicroVM profile";

  config = lib.mkIf config.microvmServices.radarr.enable {
    services.radarr.enable = lib.mkDefault true;
    microvmServices.volumes.radarr = import ./_state-volume.nix {
      inherit lib;
      name = "radarr";
      path = config.services.radarr.dataDir;
    };
  };
}
