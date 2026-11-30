{ lib, config, ... }:
{
  options.microvmServices.ombi.enable = lib.mkEnableOption "the Ombi media requests MicroVM profile";

  config = lib.mkIf config.microvmServices.ombi.enable {
    services.ombi.enable = lib.mkDefault true;
    microvmServices.volumes.ombi = import ./_state-volume.nix {
      inherit lib;
      name = "ombi";
      path = config.services.ombi.dataDir;
    };
  };
}
