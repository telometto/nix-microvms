{ lib, config, ... }:
{
  options.microvmServices.flaresolverr.enable = lib.mkEnableOption "the stateless FlareSolverr MicroVM profile";
  config = lib.mkIf config.microvmServices.flaresolverr.enable {
    services.flaresolverr.enable = lib.mkDefault true;
  };
}
