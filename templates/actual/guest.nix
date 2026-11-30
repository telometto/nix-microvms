{ ... }:
{
  networking.hostName = "budget";
  system.stateVersion = "26.05";
  microvmServices.actual.enable = true;
  microvm.mem = 1024;
  microvm.vcpu = 1;
  microvm.vsock.cid = 42; # Allocate a unique CID for each concurrently running guest.
  # Configure the host's matching TAP/bridge separately. These are documentation addresses.
  microvmServices.network = {
    ip = "192.0.2.2";
    prefixLength = 24;
    gateway = "192.0.2.1";
    dns = [ "192.0.2.1" ];
    mac = "02:00:00:00:00:02";
    tapId = "budget-tap";
  };
  services.actual.settings.port = 5006;
  # Native service changes also drive this profile's persistent mount point.
  services.actual.settings.dataDir = "/var/lib/budget";
  microvmServices.volumes.actual.size = 2048;
  # Administration is opt-in; supply your own public keys before enabling it.
  microvmServices.admin.enable = false;
}
