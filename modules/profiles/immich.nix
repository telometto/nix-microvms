{ lib, config, ... }:
{
  options.microvmServices.immich.enable = lib.mkEnableOption "the Immich photos MicroVM profile";
  config = lib.mkIf config.microvmServices.immich.enable (
    lib.mkMerge [
      {
        services.immich.enable = lib.mkDefault true;
        microvmServices.volumes.immich = import ./_state-volume.nix {
          inherit lib;
          name = "immich";
          path = config.services.immich.mediaLocation;
          size = 51200;
        };
        systemd.tmpfiles.settings = lib.mkIf config.services.immich.enable {
          microvm-immich.${config.services.immich.mediaLocation}.d = {
            inherit (config.services.immich) user group;
            mode = "0700";
          };
        };
      }
      (lib.mkIf
        (
          config.services.immich.enable
          && config.services.immich.redis.enable
          && config.services.redis.servers.immich.enable
        )
        {
          microvmServices.volumes.immich-redis = import ./_state-volume.nix {
            inherit lib;
            name = "immich-redis";
            path = "/var/lib/redis-immich";
            size = 2048;
          };
        }
      )
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
