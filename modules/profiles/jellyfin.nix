{ lib, config, ... }:
{
  options.microvmServices.jellyfin.enable = lib.mkEnableOption "the Jellyfin media server MicroVM profile";

  config = lib.mkIf config.microvmServices.jellyfin.enable {
    services.jellyfin.enable = lib.mkDefault true;
    microvmServices.volumes.jellyfin = import ./_state-volume.nix {
      inherit lib;
      name = "jellyfin";
      path = config.services.jellyfin.dataDir;
    };
  };
}
