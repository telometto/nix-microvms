{ lib, config, ... }:
{
  options.microvmServices.firefox.enable = lib.mkEnableOption "the containerized Firefox MicroVM profile";
  config = lib.mkIf config.microvmServices.firefox.enable {
    microvmServices.volumes.firefox = import ./_state-volume.nix {
      inherit lib;
      name = "firefox";
      path = "/var/lib/firefox";
    };
    virtualisation.oci-containers = {
      backend = lib.mkDefault "podman";
      containers.firefox = {
        image = lib.mkDefault "lscr.io/linuxserver/firefox:latest";
        ports = lib.mkDefault [ "127.0.0.1:3000:3000" ];
        volumes = [ "${config.microvmServices.volumes.firefox.mountPoint}:/config" ];
        extraOptions = lib.mkDefault [ "--shm-size=1g" ];
      };
    };
  };
}
