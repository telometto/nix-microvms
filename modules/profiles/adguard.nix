{ lib, config, ... }:
{
  options.microvmServices.adguard.enable = lib.mkEnableOption "the AdGuard Home MicroVM profile";
  config = lib.mkIf config.microvmServices.adguard.enable {
    services.adguardhome.enable = lib.mkDefault true;
    microvmServices.volumes.adguard = import ./_state-volume.nix {
      inherit lib;
      name = "adguard";
      path = "/var/lib/private/AdGuardHome";
    };
  };
}
