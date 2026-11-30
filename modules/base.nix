{ config, lib, ... }:
let
  inherit (lib)
    mkOption
    mkEnableOption
    mkIf
    mkMerge
    mkDefault
    types
    ;
  cfg = config.microvmServices;
  enabledVolumes = lib.filterAttrs (_: volume: volume.enable) cfg.volumes;
  enabledShares = lib.filterAttrs (_: share: share.enable) cfg.shares;
  volumeModule = { name, ... }: {
    options = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Create and attach this persistent volume.";
      };
      image = mkOption {
        type = types.str;
        default = "${name}.img";
        description = "Image filename relative to this guest's host state directory.";
      };
      mountPoint = mkOption {
        type = types.str;
        description = "Absolute mount point inside the guest.";
      };
      size = mkOption {
        type = types.ints.positive;
        default = 10240;
        description = "Initial image size in MiB; changing it does not resize an existing image.";
      };
      direct = mkOption {
        type = types.bool;
        default = false;
        description = "Use direct I/O for this volume.";
      };
      fsType = mkOption {
        type = types.str;
        default = "ext4";
        description = "Filesystem used when creating the image.";
      };
    };
  };
  shareModule = { name, ... }: {
    options = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Attach this host directory to the guest.";
      };
      source = mkOption {
        type = types.str;
        description = "Absolute host runtime directory; contents are not read during evaluation.";
      };
      mountPoint = mkOption {
        type = types.str;
        description = "Absolute mount point inside the guest.";
      };
      tag = mkOption {
        type = types.str;
        default = name;
        description = "Unique share tag.";
      };
      proto = mkOption {
        type = types.enum [
          "virtiofs"
          "9p"
        ];
        default = "virtiofs";
        description = "Sharing protocol.";
      };
      readOnly = mkOption {
        type = types.bool;
        default = false;
        description = "Expose the share without write access.";
      };
      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Additional virtiofsd arguments.";
      };
    };
  };
  networkModule = {
    options = {
      ip = mkOption {
        type = types.str;
        description = "Static guest IPv4 address.";
      };
      prefixLength = mkOption {
        type = types.ints.between 1 31;
        default = 24;
        description = "IPv4 subnet prefix length.";
      };
      gateway = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional IPv4 gateway on the guest subnet.";
      };
      dns = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "DNS servers available to the guest.";
      };
      mac = mkOption {
        type = types.strMatching "([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}";
        description = "MAC address of the guest interface.";
      };
      tapId = mkOption {
        type = types.str;
        description = "Unique host TAP interface name, up to 15 characters.";
      };
      interface = mkOption {
        type = types.str;
        default = "microvm0";
        description = "Stable interface name inside the guest.";
      };
      routes = mkOption {
        type = types.listOf types.attrs;
        default = [ ];
        description = "Additional systemd-networkd route definitions.";
      };
    };
  };
  networkConfig =
    if cfg.network == null then
      {
        assertions = [ ];
        systemd = { };
        networking = { };
        microvm.interfaces = [ ];
      }
    else
      (import ../lib/mkMicrovmConfig.nix {
        name = config.networking.hostName;
        cid = 3;
        mem = 1024;
        inherit (cfg.network)
          ip
          prefixLength
          gateway
          dns
          mac
          tapId
          ;
        extraRoutes = cfg.network.routes;
        persistVolume = null;
        networkDefaults = {
          guestInterface = cfg.network.interface;
          defaultPrefixLength = 24;
          defaultGateway = null;
          sharedBridge = null;
        };
      })
        { inherit lib; };
  namedVolumes = lib.mapAttrsToList (
    _: volume: builtins.removeAttrs volume [ "enable" ]
  ) enabledVolumes;
  mountPoints =
    map (volume: toString volume.mountPoint) (
      builtins.filter (volume: volume.mountPoint != null) config.microvm.volumes
    )
    ++ map (share: toString share.mountPoint) config.microvm.shares;
  unique = values: builtins.length values == builtins.length (lib.unique values);
in
{
  options.microvmServices = {
    volumes = mkOption {
      type = types.attrsOf (types.submodule volumeModule);
      default = { };
      description = "Named persistent guest volumes; native microvm.volumes remains available.";
    };
    shares = mkOption {
      type = types.attrsOf (types.submodule shareModule);
      default = { };
      description = "Named host runtime directory shares.";
    };
    network = mkOption {
      type = types.nullOr (types.submodule networkModule);
      default = null;
      description = "Optional TAP/static IPv4 setup. A host-side bridge and forwarding are configured separately.";
    };
    shareStore.enable = mkOption {
      type = types.bool;
      default = true;
      description = "Share the host Nix store read-only with the guest.";
    };
    hardening.enable = mkOption {
      type = types.bool;
      default = true;
      description = "Apply overridable security defaults for a service guest.";
    };
    admin = {
      enable = mkEnableOption "an SSH administrative account";
      name = mkOption {
        type = types.str;
        default = "admin";
        description = "Guest administrative account name.";
      };
      authorizedKeys = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "SSH public keys supplied by the consumer.";
      };
    };
  };
  config = mkMerge [
    {
      microvm = {
        hypervisor = mkDefault "cloud-hypervisor";
        mem = mkDefault 1024;
        vcpu = mkDefault 1;
        volumes = namedVolumes;
        shares =
          lib.mapAttrsToList (_: share: builtins.removeAttrs share [ "enable" ]) enabledShares
          ++ lib.optional cfg.shareStore.enable {
            source = "/nix/store";
            mountPoint = "/nix/.ro-store";
            tag = "ro-store";
            proto = "virtiofs";
            readOnly = true;
          };
      };
      networking.firewall.enable = mkDefault true;
      time.timeZone = mkDefault "UTC";
      assertions = [
        {
          assertion = unique mountPoints;
          message = "microvmServices: volumes and shares must have unique guest mount points.";
        }
        {
          assertion = lib.all (v: lib.hasPrefix "/" v.mountPoint) (builtins.attrValues enabledVolumes);
          message = "microvmServices: volume mount points must be absolute runtime paths.";
        }
        {
          assertion = lib.all (
            v: v.image != "" && v.image != "." && v.image != ".." && !(lib.hasInfix "/" v.image)
          ) (builtins.attrValues enabledVolumes);
          message = "microvmServices: named volume images must be filenames inside the guest state directory.";
        }
        {
          assertion = lib.all (s: lib.hasPrefix "/" s.source && lib.hasPrefix "/" s.mountPoint) (
            builtins.attrValues enabledShares
          );
          message = "microvmServices: share source and mountPoint must be absolute runtime paths.";
        }
        {
          assertion = !cfg.admin.enable || cfg.admin.authorizedKeys != [ ];
          message = "microvmServices: enabled SSH administration requires authorizedKeys.";
        }
      ];
    }
    (mkIf (cfg.network != null) {
      inherit (networkConfig) assertions systemd;
      networking = builtins.removeAttrs networkConfig.networking [ "hostName" ];
      microvm.interfaces = networkConfig.microvm.interfaces;
    })
    (mkIf cfg.hardening.enable {
      boot.kernel.sysctl = {
        "net.ipv4.conf.all.rp_filter" = mkDefault 1;
        "net.ipv4.conf.default.rp_filter" = mkDefault 1;
        "net.ipv4.conf.all.accept_redirects" = mkDefault 0;
        "net.ipv4.conf.default.accept_redirects" = mkDefault 0;
        "kernel.dmesg_restrict" = mkDefault 1;
        "kernel.kptr_restrict" = lib.mkOverride 900 2;
      };
      security.sudo.wheelNeedsPassword = mkDefault true;
      systemd.coredump.enable = mkDefault false;
      zramSwap = {
        enable = mkDefault true;
        algorithm = mkDefault "zstd";
        memoryPercent = mkDefault 25;
      };
    })
    (mkIf cfg.admin.enable {
      microvmServices.volumes.ssh = {
        image = mkDefault "ssh-host-keys.img";
        mountPoint = mkDefault "/persist/ssh";
        size = mkDefault 64;
      };
      services.openssh = {
        enable = mkDefault true;
        hostKeys = lib.mkDefault [
          {
            type = "ed25519";
            path = "${cfg.volumes.ssh.mountPoint}/ssh_host_ed25519_key";
          }
        ];
        settings = {
          PermitRootLogin = mkDefault "no";
          PasswordAuthentication = mkDefault false;
          KbdInteractiveAuthentication = mkDefault false;
        };
      };
      users.users.${cfg.admin.name} = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        openssh.authorizedKeys.keys = cfg.admin.authorizedKeys;
      };
    })
  ];
}
