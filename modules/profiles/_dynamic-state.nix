# systemd backs DynamicUser StateDirectory paths with /var/lib/private.
# Keep that backing mount and the logical service directory in agreement.
{
  lib,
  config,
  name,
  unit ? name,
  path,
  dynamic ? true,
  enabled,
  size ? 10240,
}:
let
  directory = lib.removeSuffix "/" (toString path);
  underVarLib = lib.hasPrefix "/var/lib/" directory;
  relative = lib.removePrefix "/var/lib/" directory;
in
{
  assertions = [
    {
      assertion = !config.microvmServices.volumes.${name}.enable || !dynamic || underVarLib;
      message = "microvmServices.${name}: default DynamicUser persistence requires state below /var/lib. For other locations use a supported native static user, or disable this profile volume and provide caller-managed persistence and service permissions.";
    }
  ];
  microvmServices.volumes.${name} = import ./_state-volume.nix {
    inherit lib name size;
    path = if dynamic && underVarLib then "/var/lib/private/${relative}" else directory;
  };
  # Override the upstream fixed directory while allowing an explicit mkForce.
  systemd.services = lib.mkIf enabled {
    ${unit}.serviceConfig.StateDirectory = lib.mkIf underVarLib (lib.mkOverride 90 relative);
  };
}
