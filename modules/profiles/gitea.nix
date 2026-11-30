{ lib, config, ... }:
{
  options.microvmServices.gitea.enable = lib.mkEnableOption "the Gitea forge MicroVM profile";

  config = lib.mkIf config.microvmServices.gitea.enable (
    lib.mkMerge [
      {
        services.gitea.enable = lib.mkDefault true;
        microvmServices.volumes.gitea = import ./_state-volume.nix {
          inherit lib;
          name = "gitea";
          path = config.services.gitea.stateDir;
        };
      }
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
