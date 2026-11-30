{ lib, config, ... }:
{
  options.microvmServices.brave.enable = lib.mkEnableOption "the containerized Brave MicroVM profile";
  config = lib.mkIf config.microvmServices.brave.enable {
    microvmServices.volumes.brave = import ./_state-volume.nix {
      inherit lib;
      name = "brave";
      path = "/var/lib/brave";
    };
    virtualisation.oci-containers = {
      backend = lib.mkDefault "podman";
      containers.brave = {
        image = lib.mkDefault "lscr.io/linuxserver/brave:latest";
        ports = lib.mkDefault [ "127.0.0.1:3000:3000" ];
        volumes = [ "${config.microvmServices.volumes.brave.mountPoint}:/config" ];
        extraOptions = lib.mkDefault [ "--shm-size=1g" ];
      };
    };
  };
}
