{
  inputs,
  system ? "x86_64-linux",
}:
let
  lib = inputs.nixpkgs.lib;
  publicLibrary = import ../lib { inherit inputs; };
  eval =
    modules:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        inputs.microvm.nixosModules.microvm
        ../modules/base.nix
        {
          system.stateVersion = "26.05";
          networking.hostName = "public-guest";
        }
      ]
      ++ modules;
    };
  valid = machine: builtins.all (a: a.assertion) machine.config.assertions;
  rejected =
    machine:
    let
      result = builtins.tryEval (valid machine);
    in
    !result.success || !result.value;
  baseline = eval [ ];
  custom = eval [
    {
      microvm.mem = 3072;
      microvm.vcpu = 3;
      microvmServices.volumes.app = {
        image = "custom-state.img";
        mountPoint = "/srv/application";
        size = 512;
      };
      microvmServices.volumes.disabled = {
        enable = false;
        image = "disabled.img";
        mountPoint = "/disabled";
        size = 64;
      };
    }
  ];
  duplicateImage = eval [
    {
      microvmServices.volumes = {
        one = {
          image = "same.img";
          mountPoint = "/one";
          size = 64;
        };
        two = {
          image = "same.img";
          mountPoint = "/two";
          size = 64;
        };
      };
    }
  ];
  duplicateMount = eval [
    {
      microvmServices.volumes = {
        one = {
          image = "one.img";
          mountPoint = "/same";
          size = 64;
        };
        two = {
          image = "two.img";
          mountPoint = "/same";
          size = 64;
        };
      };
    }
  ];
  badImage = eval [
    {
      microvmServices.volumes.app = {
        image = "../escape.img";
        mountPoint = "/app";
        size = 64;
      };
    }
  ];
  network = eval [
    {
      microvmServices.network = {
        ip = "192.0.2.2";
        prefixLength = 24;
        gateway = "192.0.2.1";
        mac = "02:00:00:00:04:02";
        tapId = "budget-tap";
        dns = [ "192.0.2.53" ];
      };
    }
  ];
  invalidGateway = eval [
    {
      microvmServices.network = {
        ip = "192.0.2.2";
        gateway = "198.51.100.1";
        mac = "02:00:00:00:04:02";
        tapId = "budget-tap";
      };
    }
  ];
  noGateway = eval [
    {
      microvmServices.network = {
        ip = "192.0.2.2";
        mac = "02:00:00:00:04:02";
        tapId = "budget-tap";
      };
    }
  ];
  admin = eval [
    {
      microvmServices.admin = {
        enable = true;
        name = "operator";
        authorizedKeys = [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPublicExampleOnly" ];
      };
    }
  ];
  runtimeShare = eval [
    {
      microvmServices.shares.media = {
        source = "/does-not-exist-on-evaluator/media";
        mountPoint = "/media";
        readOnly = true;
      };
    }
  ];
  collision = eval [
    {
      microvmServices.volumes.app = {
        image = "app.img";
        mountPoint = "/application";
        size = 64;
      };
      microvmServices.shares.app = {
        source = "/srv/application";
        mountPoint = "/application";
      };
    }
  ];
  noShare = eval [ { microvmServices.shareStore.enable = false; } ];
  helper = publicLibrary.mkMicrovm {
    inherit system;
    modules = [
      (publicLibrary.mkMicrovmConfig {
        name = "helper-guest";
        cid = 42;
        mac = "02:00:00:00:00:42";
        ip = "192.0.2.42";
        mem = 1024;
        tapId = "helper-tap";
        extraShares = [
          {
            source = "/does-not-exist-on-evaluator/data";
            mountPoint = "/data";
            tag = "data";
            proto = "virtiofs";
            readOnly = false;
          }
        ];
      })
      { system.stateVersion = "26.05"; }
    ];
  };
in
{
  publicConstruction = valid baseline;
  hardeningDefaultsResolve = baseline.config.boot.kernel.sysctl."kernel.kptr_restrict" == 2;
  hardeningUsesOrdinaryOverrides =
    (eval [ { boot.kernel.sysctl."kernel.kptr_restrict" = 1; } ])
    .config.boot.kernel.sysctl."kernel.kptr_restrict" == 1;
  noAdministrativeAccountByDefault =
    !(baseline.config.users.users ? admin) && !baseline.config.services.openssh.enable;
  disabledVolumesHaveNoEffects = builtins.length custom.config.microvm.volumes == 1;
  overriddenResources = custom.config.microvm.mem == 3072 && custom.config.microvm.vcpu == 3;
  namedStorage = builtins.any (
    v: v.image == "custom-state.img" && v.mountPoint == "/srv/application" && v.size == 512
  ) custom.config.microvm.volumes;
  duplicateImageRejected = !valid duplicateImage;
  duplicateMountRejected = !valid duplicateMount;
  unsafeImageRejected = !valid badImage;
  customNetwork =
    valid network
    && network.config.systemd.network.networks."20-lan".networkConfig.Address == [ "192.0.2.2/24" ]
    && (builtins.head network.config.microvm.interfaces).id == "budget-tap";
  offSubnetGatewayRejected = !valid invalidGateway;
  gatewayOptional =
    valid noGateway && !(noGateway.config.systemd.network.networks."20-lan".networkConfig ? Gateway);
  administrationExplicit =
    admin.config.services.openssh.enable
    &&
      admin.config.users.users.operator.openssh.authorizedKeys.keys
      == [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPublicExampleOnly" ];
  runtimeShareDoesNotReadHostData = builtins.any (
    share:
    share.source == "/does-not-exist-on-evaluator/media"
    && share.mountPoint == "/media"
    && share.readOnly
  ) runtimeShare.config.microvm.shares;
  volumeShareMountCollisionRejected = rejected collision;
  administrationIdentityPersists =
    builtins.any (v: v.mountPoint == "/persist/ssh") admin.config.microvm.volumes
    &&
      (builtins.head admin.config.services.openssh.hostKeys).path == "/persist/ssh/ssh_host_ed25519_key";
  storeShareOptional = noShare.config.microvm.shares == [ ];
  helperConstruction = valid helper;
  helperStoreShareReadOnly = builtins.any (
    share:
    share.source == "/nix/store"
    && share.mountPoint == "/nix/.ro-store"
    && share.tag == "ro-store"
    && share.readOnly
  ) helper.config.microvm.shares;
  helperExtraShareWritable = builtins.any (
    share:
    share.source == "/does-not-exist-on-evaluator/data"
    && share.mountPoint == "/data"
    && !share.readOnly
  ) helper.config.microvm.shares;
}
