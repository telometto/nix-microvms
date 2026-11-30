{ lib, config, ... }:
{
  options.microvmServices.matrix-synapse.enable = lib.mkEnableOption "the Matrix Synapse MicroVM profile";

  config = lib.mkIf config.microvmServices.matrix-synapse.enable (
    lib.mkMerge [
      {
        services.matrix-synapse.enable = lib.mkDefault true;
        microvmServices.volumes.matrix-synapse = import ./_state-volume.nix {
          inherit lib;
          name = "matrix-synapse";
          path = config.services.matrix-synapse.dataDir;
        };
      }
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
