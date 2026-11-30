{ lib, config, ... }:
let
  cfg = config.services.paperless;
  within = parent: child: parent == child || lib.hasPrefix "${lib.removeSuffix "/" parent}/" child;
in
{
  options.microvmServices.paperless.enable = lib.mkEnableOption "the Paperless-ngx MicroVM profile";
  config = lib.mkIf config.microvmServices.paperless.enable (
    lib.mkMerge [
      {
        services.paperless.enable = lib.mkDefault true;
        microvmServices.volumes.paperless = import ./_state-volume.nix {
          inherit lib;
          name = "paperless";
          path = cfg.dataDir;
          size = 20480;
        };
      }
      (lib.mkIf (!(within cfg.dataDir cfg.mediaDir)) {
        microvmServices.volumes.paperless-media = import ./_state-volume.nix {
          inherit lib;
          name = "paperless-media";
          path = cfg.mediaDir;
          size = 20480;
        };
      })
      (lib.mkIf (!(within cfg.dataDir cfg.consumptionDir) && !(within cfg.mediaDir cfg.consumptionDir)) {
        microvmServices.volumes.paperless-consume = import ./_state-volume.nix {
          inherit lib;
          name = "paperless-consume";
          path = cfg.consumptionDir;
        };
      })
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
