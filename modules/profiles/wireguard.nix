{
  lib,
  config,
  pkgs,
  ...
}:
{
  options.microvmServices.wireguard.enable = lib.mkEnableOption "the WireGuard MicroVM profile";
  config = lib.mkIf config.microvmServices.wireguard.enable {
    environment.systemPackages = [ pkgs.wireguard-tools ];
    assertions = [
      {
        assertion = config.networking.wg-quick.interfaces != { };
        message = "microvmServices.wireguard requires networking.wg-quick.interfaces with caller-selected addresses, peers, and a runtime privateKeyFile or configFile.";
      }
      {
        assertion = lib.all (
          interface:
          interface.privateKey == null && (interface.privateKeyFile != null || interface.configFile != null)
        ) (builtins.attrValues config.networking.wg-quick.interfaces);
        message = "microvmServices.wireguard requires runtime privateKeyFile or configFile paths; do not put private keys in Nix expressions.";
      }
    ];
  };
}
