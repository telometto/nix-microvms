# PostgreSQL initializes a child directory so a new ext4 volume's lost+found
# never makes PGDATA nonempty. Callers can override the dedicated volume root.
{ lib, config }:
let
  dataDir = lib.removeSuffix "/" (toString config.services.postgresql.dataDir);
  volume = config.microvmServices.volumes.postgresql;
  volumeRoot = lib.removeSuffix "/" volume.mountPoint;
in
lib.mkIf config.services.postgresql.enable {
  assertions = [
    {
      assertion = !volume.enable || (dataDir != volumeRoot && lib.hasPrefix "${volumeRoot}/" dataDir);
      message = "The PostgreSQL dataDir must be strictly below microvmServices.volumes.postgresql.mountPoint. Use a dedicated parent volume and a child PGDATA directory so filesystem metadata cannot prevent initdb.";
    }
  ];
  microvmServices.volumes.postgresql = import ./_state-volume.nix {
    inherit lib;
    name = "postgresql";
    path = builtins.dirOf dataDir;
    size = 20480;
  };
  systemd.tmpfiles.settings.microvm-postgresql.${dataDir}.d = {
    user = "postgres";
    group = config.users.users.postgres.group;
    mode = "0700";
  };
}
