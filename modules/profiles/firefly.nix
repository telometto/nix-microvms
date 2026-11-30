{ lib, config, ... }:
{
  options.microvmServices.firefly.enable = lib.mkEnableOption "the Firefly III finance MicroVM profile";

  config = lib.mkIf config.microvmServices.firefly.enable (
    lib.mkMerge [
      {
        services.firefly-iii.enable = lib.mkDefault true;
        services.firefly-iii.enableNginx = lib.mkDefault true;
        microvmServices.volumes.firefly = import ./_state-volume.nix {
          inherit lib;
          name = "firefly";
          path = config.services.firefly-iii.dataDir;
        };
      }
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
