{
  inputs,
  system ? "x86_64-linux",
}:
let
  lib = inputs.nixpkgs.lib;
  names = [
    "actual"
    "adguard"
    "searx"
    "seerr"
    "ombi"
    "tautulli"
    "gitea"
    "sonarr"
    "radarr"
    "readarr"
    "lidarr"
    "bazarr"
    "prowlarr"
    "qbittorrent"
    "cross-seed"
    "sabnzbd"
    "firefox"
    "brave"
    "wireguard"
    "matrix-synapse"
    "paperless"
    "firefly"
    "firefly-importer"
    "immich"
    "jellyfin"
    "mealie"
    "trigger"
    "flaresolverr"
    "pocket-id"
  ];
  profiles =
    if builtins.pathExists ../modules/profiles/default.nix then
      import ../modules/profiles { inherit inputs; }
    else
      { };
  evaluate =
    modules:
    (import (inputs.nixpkgs + "/nixos/lib/eval-config.nix") {
      inherit system;
      modules = [
        inputs.microvm.nixosModules.microvm
        ../modules/base.nix
        {
          networking.hostName = "profile-test";
          system.stateVersion = "26.05";
        }
      ]
      ++ modules;
    }).config;
  selected =
    name: extra:
    evaluate [
      profiles.${name}
      {
        microvmServices.${name}.enable = true;
      }
      extra
    ];
  required = {
    wireguard.networking.wg-quick.interfaces.wg0 = {
      address = [ "192.0.2.2/32" ];
      privateKeyFile = "/run/credentials/wireguard-key";
      peers = [
        {
          publicKey = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          allowedIPs = [ "0.0.0.0/0" ];
        }
      ];
    };
    # SABnzbd's upstream default includes unrar. This policy is local to the test.
    sabnzbd.nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "unrar";
    searx.services.searx.environmentFile = "/run/credentials/searx.env";
    pocket-id.services.pocket-id = {
      settings.APP_URL = "https://id.example.test";
      credentials.ENCRYPTION_KEY = "/run/credentials/pocket-id-key";
    };
    gitea.services.gitea.settings.server.ROOT_URL = "https://git.example.test/";
    matrix-synapse.services.matrix-synapse.settings = {
      server_name = "matrix.example.test";
      database.name = "sqlite3";
    };
    firefly.services.firefly-iii.settings.APP_KEY_FILE = "/run/credentials/app-key";
    trigger.microvmServices.trigger.composeFiles = [ "/run/trigger/compose.yaml" ];
  };
  enabled = lib.genAttrs names (name: selected name (required.${name} or { }));
  serviceNames = {
    adguard = "adguardhome";
    firefly = "firefly-iii";
    firefly-importer = "firefly-iii-data-importer";
  };
  serviceEnabled =
    name: cfg:
    if name == "firefox" || name == "brave" then
      builtins.hasAttr name cfg.virtualisation.oci-containers.containers
    else if name == "trigger" then
      cfg.systemd.services.trigger-compose.enable
    else if name == "wireguard" then
      builtins.hasAttr "wg0" cfg.networking.wg-quick.interfaces
    else
      cfg.services.${serviceNames.${name} or name}.enable;
  disabled = evaluate (builtins.attrValues profiles);
  defaults = lib.genAttrs names (name: evaluate [ profiles.${name} ]);
  volumeAt = cfg: mountPoint: lib.any (volume: volume.mountPoint == mountPoint) cfg.microvm.volumes;
  withSonarr = selected "sonarr" {
    services.sonarr.dataDir = "/srv/series-state";
    services.sonarr.settings.server.port = 18089;
    microvmServices.volumes.sonarr = {
      image = "custom-series.img";
      size = 2048;
    };
  };
  prowlarr = selected "prowlarr" { };
  customProwlarr = selected "prowlarr" { services.prowlarr.dataDir = "/srv/indexers"; };
  actual = selected "actual" {
    services.actual.settings = {
      dataDir = "/var/lib/budget";
      port = 18090;
    };
  };
  seerr = selected "seerr" { services.seerr.configDir = "/var/lib/requests"; };
  staticSeerr = selected "seerr" {
    services.seerr.configDir = "/srv/requests";
    microvmServices.volumes = {
      seerr.enable = false;
      requests = {
        image = "requests.img";
        mountPoint = "/srv/requests";
        size = 2048;
      };
    };
    systemd.services.seerr.serviceConfig = {
      DynamicUser = false;
      User = "requests";
      Group = "requests";
      ReadWritePaths = [ "/srv/requests" ];
    };
    users.users.requests = {
      isSystemUser = true;
      group = "requests";
    };
    users.groups.requests = { };
    systemd.tmpfiles.settings.requests."/srv/requests".d = {
      user = "requests";
      group = "requests";
      mode = "0700";
    };
  };
  postgres = selected "immich" { services.postgresql.dataDir = "/srv/photo-db/data"; };
  invalidPostgresRoot = selected "immich" {
    services.postgresql.dataDir = "/srv/photo-db/data";
    microvmServices.volumes.postgresql.mountPoint = "/srv/unrelated";
  };
  paperless = selected "paperless" {
    services.paperless = {
      dataDir = "/srv/documents";
      mediaDir = "/srv/document-media";
      consumptionDir = "/srv/incoming";
    };
  };
  browser = selected "firefox" {
    microvmServices.volumes.firefox.mountPoint = "/srv/browser-profile";
    virtualisation.oci-containers.containers.firefox = {
      image = "registry.example.test/browser@sha256:example";
      environmentFiles = [ "/run/credentials/browser.env" ];
    };
  };
  noVolume = selected "sonarr" { microvmServices.volumes.sonarr.enable = false; };
  wireguard = selected "wireguard" {
    networking.wg-quick.interfaces.wg0 = {
      address = [ "192.0.2.2/32" ];
      privateKeyFile = "/run/credentials/wireguard-key";
      peers = [
        {
          publicKey = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          allowedIPs = [ "0.0.0.0/0" ];
        }
      ];
    };
  };
  units = {
    adguard = "adguardhome";
    firefox = "podman-firefox";
    brave = "podman-brave";
    firefly = "firefly-iii-setup";
    firefly-importer = "firefly-iii-data-importer-setup";
    matrix-synapse = "matrix-synapse";
    immich = "immich-server";
    paperless = "paperless-web";
    trigger = "trigger-compose";
    wireguard = "wg-quick-wg0";
  };
  nativeDisabled = lib.genAttrs (lib.subtractLists [
    "firefox"
    "brave"
    "wireguard"
    "trigger"
  ] names) (name: selected name { services.${serviceNames.${name} or name}.enable = false; });
  disabledEffects =
    cfg:
    cfg.microvm.volumes == [ ]
    && cfg.virtualisation.oci-containers.containers == { }
    && !cfg.virtualisation.docker.enable
    && !cfg.virtualisation.podman.enable
    && cfg.networking.wg-quick.interfaces == { }
    && lib.all (name: !cfg.services.${serviceNames.${name} or name}.enable) (
      lib.subtractLists [ "firefox" "brave" "wireguard" "trigger" ] names
    );
in
{
  exportsProfiles = lib.all (name: builtins.hasAttr name profiles) names;
  aggregateDisabledHasNoEffects = disabledEffects disabled;
  eachDisabledHasNoEffects = lib.all (
    name: !defaults.${name}.microvmServices.${name}.enable && disabledEffects defaults.${name}
  ) names;
  enabledProfilesUseRealModules = lib.all (name: serviceEnabled name enabled.${name}) names;
  enabledProfilesProduceServiceUnits = lib.all (
    name:
    enabled.${name}.systemd.services.${units.${name} or name}.enable
    && toString enabled.${name}.systemd.services.${units.${name} or name}.serviceConfig.ExecStart != ""
  ) names;
  enabledProfilesHaveValidAssertions = lib.all (
    name: lib.all (entry: entry.assertion) enabled.${name}.assertions
  ) names;
  independentSelection =
    withSonarr.services.sonarr.enable
    && !withSonarr.services.radarr.enable
    && !withSonarr.services.actual.enable;
  prowlarrDefaultPersistsDynamicUserBacking =
    volumeAt prowlarr "/var/lib/private/prowlarr"
    && !volumeAt prowlarr "/var/lib/prowlarr"
    && prowlarr.systemd.services.prowlarr.serviceConfig.DynamicUser;
  prowlarrCustomDirectoryPreservesUpstreamBindMount =
    volumeAt customProwlarr "/srv/indexers"
    && lib.any (
      mount:
      mount.what == "/srv/indexers"
      && mount.where == "/var/lib/private/prowlarr"
      && mount.options == "bind"
    ) customProwlarr.systemd.mounts;
  nativeServiceDisableDoesNotLeaveGhostUnits = lib.all (
    name: !(builtins.hasAttr (units.${name} or name) nativeDisabled.${name}.systemd.services)
  ) (builtins.attrNames nativeDisabled);
  nativeServiceDisableDoesNotLeaveUserTmpfiles =
    !(nativeDisabled.sonarr.systemd.tmpfiles.settings ? microvm-sonarr)
    && !(nativeDisabled.immich.systemd.tmpfiles.settings ? microvm-immich);
  nativeOverridesSurvive =
    withSonarr.services.sonarr.settings.server.port == 18089
    && withSonarr.services.sonarr.dataDir == "/srv/series-state";
  stateFollowsNativeDirectory = volumeAt withSonarr "/srv/series-state";
  stateImageAndSizeOverridesSurvive = lib.any (
    volume: volume.image == "custom-series.img" && volume.size == 2048
  ) withSonarr.microvm.volumes;
  dynamicUserStateUsesPrivateBackingDirectory =
    volumeAt actual "/var/lib/private/budget"
    && actual.systemd.services.actual.serviceConfig.StateDirectory == "budget"
    && actual.services.actual.settings.port == 18090;
  seerrNativeDirectoryPersists =
    volumeAt seerr "/var/lib/private/requests"
    && seerr.systemd.services.seerr.serviceConfig.StateDirectory == "requests";
  staticIdentitySupportsCallerOwnedPersistence =
    volumeAt staticSeerr "/srv/requests" && lib.all (entry: entry.assertion) staticSeerr.assertions;
  postgresDataDirectoryHasDedicatedParentVolume =
    volumeAt postgres "/srv/photo-db" && !volumeAt postgres "/srv/photo-db/data";
  postgresDefaultUsesParentVolume =
    volumeAt enabled.immich (builtins.dirOf (toString enabled.immich.services.postgresql.dataDir))
    && !volumeAt enabled.immich (toString enabled.immich.services.postgresql.dataDir);
  postgresChildDirectoryHasOwnership =
    postgres.systemd.tmpfiles.settings.microvm-postgresql."/srv/photo-db/data".d.user == "postgres"
    && postgres.systemd.tmpfiles.settings.microvm-postgresql."/srv/photo-db/data".d.group == "postgres"
    && postgres.systemd.tmpfiles.settings.microvm-postgresql."/srv/photo-db/data".d.mode == "0700";
  postgresRejectsUnrelatedVolumeRoot = lib.any (
    entry: !entry.assertion
  ) invalidPostgresRoot.assertions;
  separateDocumentDirectoriesPersist = lib.all (volumeAt paperless) [
    "/srv/documents"
    "/srv/document-media"
    "/srv/incoming"
  ];
  browserUsesNativeContainerOverrides =
    browser.virtualisation.oci-containers.containers.firefox.image
    == "registry.example.test/browser@sha256:example"
    &&
      browser.virtualisation.oci-containers.containers.firefox.environmentFiles
      == [ "/run/credentials/browser.env" ]
    && lib.elem "/srv/browser-profile:/config" browser.virtualisation.oci-containers.containers.firefox.volumes;
  persistenceCanBeDisabled = noVolume.microvm.volumes == [ ] && noVolume.services.sonarr.enable;
  wireguardUsesSuppliedRuntimeKey =
    wireguard.networking.wg-quick.interfaces.wg0.privateKeyFile == "/run/credentials/wireguard-key"
    && lib.all (entry: entry.assertion) wireguard.assertions;
  triggerRequiresCallerCompose =
    lib.any (entry: !entry.assertion)
      (selected "trigger" { }).assertions;
}
