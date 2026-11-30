{ lib, config, ... }:
{
  options.microvmServices.qbittorrent.enable = lib.mkEnableOption "the qBittorrent MicroVM profile";

  config = lib.mkIf config.microvmServices.qbittorrent.enable {
    services.qbittorrent.enable = lib.mkDefault true;
    microvmServices.volumes.qbittorrent = import ./_state-volume.nix {
      inherit lib;
      name = "qbittorrent";
      path = config.services.qbittorrent.profileDir;
    };
  };
}
