{ lib, config, ... }:
{
  options.microvmServices.actual.enable = lib.mkEnableOption "the Actual Budget MicroVM profile";
  config = lib.mkIf config.microvmServices.actual.enable (
    lib.mkMerge [
      { services.actual.enable = lib.mkDefault true; }
      (import ./_dynamic-state.nix {
        inherit lib config;
        name = "actual";
        enabled = config.services.actual.enable;
        dynamic = config.services.actual.user == null;
        path = config.services.actual.settings.dataDir;
      })
    ]
  );
}
