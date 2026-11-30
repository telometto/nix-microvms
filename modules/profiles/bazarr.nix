{ lib, config, ... }:
{
  options.microvmServices.bazarr.enable = lib.mkEnableOption "the Bazarr subtitles MicroVM profile";

  config = lib.mkIf config.microvmServices.bazarr.enable {
    services.bazarr.enable = lib.mkDefault true;
    microvmServices.volumes.bazarr = import ./_state-volume.nix {
      inherit lib;
      name = "bazarr";
      path = config.services.bazarr.dataDir;
    };
  };
}
