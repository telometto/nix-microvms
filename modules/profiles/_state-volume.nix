# Defaults for one named state volume. Callers override microvmServices.volumes.<name>.
{
  lib,
  name,
  path,
  size ? 10240,
}:
{
  image = lib.mkDefault "${name}-state.img";
  mountPoint = lib.mkDefault (lib.removeSuffix "/" (toString path));
  size = lib.mkDefault size;
}
