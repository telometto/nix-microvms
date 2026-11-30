{ lib, config, ... }:
{
  options.microvmServices.mealie.enable = lib.mkEnableOption "the Mealie recipes MicroVM profile";
  config = lib.mkIf config.microvmServices.mealie.enable (
    lib.mkMerge [
      { services.mealie.enable = lib.mkDefault true; }
      (import ./_dynamic-state.nix {
        inherit lib config;
        name = "mealie";
        enabled = config.services.mealie.enable;
        path = config.services.mealie.settings.DATA_DIR or "/var/lib/mealie";
      })
      (import ./_postgresql.nix { inherit lib config; })
    ]
  );
}
