_: {
  networking.hostName = "budget";
  system.stateVersion = "26.05";

  microvm = {
    mem = 1024;
    vcpu = 1;
    vsock.cid = 42; # Allocate a unique CID for each concurrently running guest.
  };

  microvmServices = {
    admin.enable = false; # Administration is opt-in; supply your own public keys before enabling it.

    actual.enable = true;

    # Configure the host's matching TAP/bridge separately. These are documentation addresses.
    network = {
      ip = "192.0.2.2";
      prefixLength = 24;
      gateway = "192.0.2.1";
      dns = [ "192.0.2.1" ];
      mac = "02:00:00:00:00:02";
      tapId = "budget-tap";
    };

    volumes.actual.size = 2048;
  };

  services.actual.settings = {
    port = 5006;
    # Native service changes also drive this profile's persistent mount point.
    dataDir = "/var/lib/budget";
  };
}
