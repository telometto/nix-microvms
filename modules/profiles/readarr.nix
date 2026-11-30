{ lib, config, ... }:
{
  options.microvmServices.readarr.enable = lib.mkEnableOption "the Readarr ebook management MicroVM profile";

  config = lib.mkIf config.microvmServices.readarr.enable {
    services.readarr.enable = lib.mkDefault true;
    microvmServices.volumes.readarr = import ./_state-volume.nix {
      inherit lib;
      name = "readarr";
      path = config.services.readarr.dataDir;
    };
  };
}
