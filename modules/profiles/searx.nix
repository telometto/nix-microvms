{ lib, config, ... }:
{
  options.microvmServices.searx.enable = lib.mkEnableOption "the SearxNG MicroVM profile";
  config = lib.mkIf config.microvmServices.searx.enable {
    services.searx = {
      enable = lib.mkDefault true;
      settings.server.secret_key = lib.mkDefault "$SEARXNG_SECRET";
    };
    assertions = [
      {
        assertion = !config.services.searx.enable || config.services.searx.environmentFile != null;
        message = "microvmServices.searx requires services.searx.environmentFile containing SEARXNG_SECRET (or the variables referenced by your settings).";
      }
    ];
  };
}
