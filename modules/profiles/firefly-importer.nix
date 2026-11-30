{ lib, config, ... }:
{
  options.microvmServices.firefly-importer.enable = lib.mkEnableOption "the Firefly III data importer MicroVM profile";

  config = lib.mkIf config.microvmServices.firefly-importer.enable {
    services.firefly-iii-data-importer.enable = lib.mkDefault true;
    services.firefly-iii-data-importer.enableNginx = lib.mkDefault true;
    microvmServices.volumes.firefly-importer = import ./_state-volume.nix {
      inherit lib;
      name = "firefly-importer";
      path = config.services.firefly-iii-data-importer.dataDir;
    };
  };
}
