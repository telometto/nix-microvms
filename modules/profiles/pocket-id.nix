{ lib, config, ... }:
{
  options.microvmServices.pocket-id.enable = lib.mkEnableOption "the Pocket ID identity provider MicroVM profile";
  config = lib.mkIf config.microvmServices.pocket-id.enable {
    services.pocket-id.enable = lib.mkDefault true;
    microvmServices.volumes.pocket-id = import ./_state-volume.nix {
      inherit lib;
      name = "pocket-id";
      path = config.services.pocket-id.dataDir;
      size = 2048;
    };
  };
}
