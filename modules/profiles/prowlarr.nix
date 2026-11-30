{ lib, config, ... }:
{
  options.microvmServices.prowlarr.enable = lib.mkEnableOption "the Prowlarr indexers MicroVM profile";

  config = lib.mkIf config.microvmServices.prowlarr.enable {
    services.prowlarr.enable = lib.mkDefault true;
    microvmServices.volumes.prowlarr = import ./_state-volume.nix {
      inherit lib;
      name = "prowlarr";
      # Upstream binds custom directories into its fixed DynamicUser backing path.
      # The default instead needs the actual private backing directory persisted.
      path =
        if config.services.prowlarr.dataDir == "/var/lib/prowlarr" then
          "/var/lib/private/prowlarr"
        else
          config.services.prowlarr.dataDir;
    };
  };
}
