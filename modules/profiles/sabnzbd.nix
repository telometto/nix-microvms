{ lib, config, ... }:
{
  options.microvmServices.sabnzbd.enable = lib.mkEnableOption "the SABnzbd MicroVM profile";

  config = lib.mkIf config.microvmServices.sabnzbd.enable {
    services.sabnzbd.enable = lib.mkDefault true;
    microvmServices.volumes.sabnzbd = import ./_state-volume.nix {
      inherit lib;
      name = "sabnzbd";
      path = "/var/lib/${config.services.sabnzbd.stateDir}";
    };
  };
}
