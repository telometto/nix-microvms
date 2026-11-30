{ lib, config, ... }:
{
  options.microvmServices.lidarr.enable = lib.mkEnableOption "the Lidarr music management MicroVM profile";

  config = lib.mkIf config.microvmServices.lidarr.enable {
    services.lidarr.enable = lib.mkDefault true;
    microvmServices.volumes.lidarr = import ./_state-volume.nix {
      inherit lib;
      name = "lidarr";
      path = config.services.lidarr.dataDir;
    };
  };
}
