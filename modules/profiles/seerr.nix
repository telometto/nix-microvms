{ lib, config, ... }:
{
  options.microvmServices.seerr.enable = lib.mkEnableOption "the Seerr media requests MicroVM profile";
  config = lib.mkIf config.microvmServices.seerr.enable (
    lib.mkMerge [
      { services.seerr.enable = lib.mkDefault true; }
      (import ./_dynamic-state.nix {
        inherit lib config;
        name = "seerr";
        enabled = config.services.seerr.enable;
        path = config.services.seerr.configDir;
      })
    ]
  );
}
