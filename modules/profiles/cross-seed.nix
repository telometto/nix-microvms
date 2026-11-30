{ lib, config, ... }:
{
  options.microvmServices.cross-seed.enable = lib.mkEnableOption "the cross-seed MicroVM profile";

  config = lib.mkIf config.microvmServices.cross-seed.enable {
    services.cross-seed.enable = lib.mkDefault true;
    microvmServices.volumes.cross-seed = import ./_state-volume.nix {
      inherit lib;
      name = "cross-seed";
      path = config.services.cross-seed.configDir;
    };
  };
}
