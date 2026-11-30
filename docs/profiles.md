# Service profiles

Each `nixosModules.<profile>` export includes this library's base and one
profile. The constructor, host guest evaluator, or your explicit imports supply
the upstream MicroVM module. Importing a profile leaves it disabled. Set
`microvmServices.<profile>.enable = true` to select it. The aggregate
`nixosModules.default` declares every profile and leaves them all disabled.

Use native NixOS service options for packages, listener addresses, ports, users,
configuration, and runtime credential files. Profiles add service enablement and
persistent guest disk defaults. They do not configure host routing, ingress,
firewall exceptions, media shares, administrative users, backups, or secret
provisioning. Supply network and storage integration in the caller.

```nix
{
  imports = [ inputs.nix-microvms.nixosModules.sonarr ];
  microvmServices.sonarr.enable = true;
  services.sonarr = {
    dataDir = "/srv/sonarr-state";
    settings.server.port = 8989;
    openFirewall = true;
  };
  microvmServices.volumes.sonarr = {
    image = "series-state.img";
    size = 20480; # MiB
  };
  # Configure your own microvm interfaces, shares, and host deployment.
}
```

A native `services.<name>.enable = false` override stops the service while keeping
its profile's declared disk available for maintenance. It does not create a
replacement service unit or tmpfiles rules referring to absent service users.
To remove the entire profile's effects, disable `microvmServices.<profile>.enable`.

State volumes use `microvmServices.volumes.<name>`. Override `image`, `size`, or
`enable` there; `enable = false` permits a caller-managed share or another
persistence mechanism. The mount point normally follows the native service's
data directory. When moving a native directory, set that native option so both
the service and persistence move together. Changing just the volume mount point
for a native service does not move the service. Container profile bind mounts
are an exception: they explicitly follow their named volume mount point.

The default disk size is 10 GiB unless listed below. Sizes are provisioning
defaults, not capacity estimates or automatic resizing. Moving an existing data
directory or changing an image filename does not migrate data. Native service
options that move additional files outside the main data directory require
additional caller-managed volumes or shares.

## Native services

| Profile | Native configuration | Persistent volume and required setup |
| --- | --- | --- |
| `actual` | `services.actual` | `actual`: follows `settings.dataDir`; credentials can use upstream `_secret` file references. |
| `adguard` | `services.adguardhome` | `adguard`: backs the upstream `/var/lib/private/AdGuardHome` state directory. Caller selects DNS settings, upstreams, and DHCP/network policy. |
| `searx` | `services.searx` | Stateless profile. Requires `environmentFile`; default `settings.server.secret_key = "$SEARXNG_SECRET"` is substituted at startup. Supply that variable through a runtime environment file. Override native settings for public-instance policy and optional local Redis. |
| `seerr` | `services.seerr` | `seerr`: follows native `configDir`, including the upstream state-revision default. No personal Overseerr naming is retained. |
| `ombi` | `services.ombi` | `ombi`: follows `dataDir`. |
| `tautulli` | `services.tautulli` | `tautulli`: follows `dataDir`; the default `configFile` follows the same directory. |
| `gitea` | `services.gitea` | `gitea`: follows `stateDir`; requires native `settings.server.ROOT_URL`. Uses the native database selection and persists local PostgreSQL when enabled. |
| `sonarr` | `services.sonarr` | `sonarr`: follows `dataDir`; creates the directory using the native service identity. |
| `radarr` | `services.radarr` | `radarr`: follows `dataDir`. |
| `readarr` | `services.readarr` | `readarr`: follows `dataDir`; package availability and upstream project maintenance follow the caller's nixpkgs revision. |
| `lidarr` | `services.lidarr` | `lidarr`: follows `dataDir`. |
| `bazarr` | `services.bazarr` | `bazarr`: follows `dataDir`; use native `listenPort` for its port. |
| `pocket-id` | `services.pocket-id` | `pocket-id`: follows `dataDir` (2 GiB). Configure native `settings.APP_URL` and provision a stable `credentials.ENCRYPTION_KEY` or runtime `environmentFile`; select the deployment authentication/registration policy in native settings. |
| `prowlarr` | `services.prowlarr` | `prowlarr`: persists `/var/lib/private/prowlarr` for the native default; a custom `dataDir` is persisted directly and the upstream bind mount keeps the service namespace aligned. FlareSolverr is a separate opt-in profile. |
| `qbittorrent` | `services.qbittorrent` | `qbittorrent`: follows `profileDir`. Downloads outside that directory need caller-provided storage. No VPN or gateway is selected. |
| `cross-seed` | `services.cross-seed` | `cross-seed`: follows `configDir`. Supply working indexer/client settings and runtime `settingsFile` for credentials; media, torrent, and link paths remain caller-owned. |
| `sabnzbd` | `services.sabnzbd` | `sabnzbd`: follows `/var/lib/<stateDir>`; `stateDir` is the native relative directory option. Supply providers and credentials through native settings/secret files. The upstream package includes unfree `unrar`; select an explicit nixpkgs license policy or an alternative native package. |
| `matrix-synapse` | `services.matrix-synapse` | `matrix-synapse`: follows `dataDir`; requires native `settings.server_name` and a working database configuration. Caller configures local PostgreSQL or an external database; local PostgreSQL is persisted when enabled. Runtime `extraConfigFiles` may carry secrets. Authentication services, bridges, ingress, retention, and backups are caller integrations. |
| `paperless` | `services.paperless` | `paperless`: follows `dataDir`, defaults to 20 GiB. Separate `paperless-media` (20 GiB) and `paperless-consume` volumes are created when those directories move outside an already persisted directory. Provision an account using native `passwordFile` or the upstream management command. |
| `firefly` | `services.firefly-iii` | `firefly`: follows `dataDir`. Requires native `settings.APP_KEY_FILE`, a runtime file. Nginx is enabled by default; select `virtualHost`, `settings.APP_URL`, and database settings. SQLite remains the upstream default. |
| `firefly-importer` | `services.firefly-iii-data-importer` | `firefly-importer`: follows `dataDir`. Nginx is enabled by default. Supply Firefly URLs, tokens, callbacks, and optional banking integrations through native settings and `_FILE` runtime references. |
| `immich` | `services.immich` | `immich`: follows `mediaLocation`, defaults to 50 GiB; local PostgreSQL and Redis each have separate persistence. The profile creates the media directory using the native identity. Native settings select external services and machine learning. |
| `jellyfin` | `services.jellyfin` | `jellyfin`: follows `dataDir`; media shares, device passthrough, and optional external config/log directories remain caller-owned. |
| `mealie` | `services.mealie` | `mealie`: follows `settings.DATA_DIR` or `/var/lib/mealie`; native `credentialsFile` supports runtime credentials. Local PostgreSQL is persisted when enabled. |
| `flaresolverr` | `services.flaresolverr` | Stateless optional profile. Keeps the upstream runtime directory and exposes no firewall exception by default. |

Actual, Seerr, Mealie, AdGuard Home, and Prowlarr use systemd `DynamicUser`
by default.
Their default persistent disks mount at the backing `/var/lib/private/...`
directory, while services use their normal `/var/lib/...` paths. Prowlarr's native
custom-directory bind mount is preserved as described in the table. Actual, Seerr, and Mealie
also adjust systemd `StateDirectory` when the native logical directory changes.
The automatically adapted dynamic-user directories for Actual, Seerr, and
Mealie must remain below `/var/lib`. Actual also supports a static native service
user, with caller-provided accounts and permissions. Advanced static systemd
identities or paths outside `/var/lib` for Seerr and Mealie require disabling the
profile volume and providing caller-managed persistence, service accounts,
directories, and permissions. Prowlarr's native custom `dataDir` supports paths
outside `/var/lib` through its upstream bind mount.

Profiles with a local PostgreSQL integration share the `postgresql` named volume
(default 20 GiB). It mounts the **parent** of `services.postgresql.dataDir`, with
PGDATA in a child directory. This keeps filesystem metadata such as ext4's
`lost+found` out of PGDATA, allowing `initdb` on a new disk. For example,
`services.postgresql.dataDir = "/srv/photo-db/data"` creates a volume at
`/srv/photo-db` and a `postgres:postgres` child directory with mode `0700` at
`/srv/photo-db/data`. Select a dedicated parent directory; it becomes the disk
mount point. You can override `microvmServices.volumes.postgresql.mountPoint`,
but an enabled volume must strictly contain PGDATA. Existing contents are never
automatically removed or migrated. External database contents are outside the
guest persistence contract. Redis for Immich uses an
`immich-redis` disk (2 GiB). Caches and model downloads are not backed up by these
profiles.

## Firefox and Brave

`microvmServices.firefox.enable` and `microvmServices.brave.enable` use the native
`virtualisation.oci-containers` module. Podman is the default backend. Each binds
its named state volume to `/config`; the default web port maps guest loopback
`127.0.0.1:3000` to container port 3000. Configure access, extra volumes, graphics,
ports, environment variables, and runtime authentication environment files on
the native container. Both profiles use the LinuxServer `latest` image tag as an
initial default; callers should pin their chosen image digest for repeatable
container contents.

```nix
{
  microvmServices.firefox.enable = true;
  microvmServices.volumes.firefox.mountPoint = "/srv/browser-profile";
  virtualisation.oci-containers.containers.firefox = {
    image = "lscr.io/linuxserver/firefox@sha256:<chosen-digest>";
    ports = [ "127.0.0.1:8080:3000" ];
    environmentFiles = [ "/run/credentials/browser.env" ];
    # Provision LinuxServer CUSTOM_USER and PASSWORD at runtime.
  };
}
```

Both browsers use the same default port because they normally run in separate
guests. Override the native port maps if composing them into one guest. Browser
session state is persisted; download locations outside `/config` need a caller
volume or share. These profiles do not grant host administrative access or
provision browser credentials.

## WireGuard

`microvmServices.wireguard.enable` supplies WireGuard tools and requires at least
one caller-configured `networking.wg-quick.interfaces` entry. Use a runtime
`privateKeyFile` or `configFile`; the profile rejects inline private keys. Native
interface options select all addresses, peers, keys, routes, and hooks. Host
forwarding/NAT, firewall policy, and private-key provisioning are caller-owned.
There is no default tunnel, endpoint, or persistent key image.

## Trigger.dev

`microvmServices.trigger.enable` is a runner for a caller-supplied complete
Docker Compose deployment. It is not a packaged Trigger.dev application stack.
Supply absolute runtime paths in `microvmServices.trigger.composeFiles`; the
profile fails an assertion when this list is empty. Optional `environmentFiles`
are passed to Compose at runtime, and `projectName` defaults to `trigger`.

```nix
{
  microvmServices.trigger = {
    enable = true;
    composeFiles = [ "/run/trigger/compose.yaml" ];
    environmentFiles = [ "/run/credentials/trigger.env" ];
  };
}
```

The profile enables Docker and `trigger-compose.service`. Startup runs
`docker compose up --detach --remove-orphans`; shutdown runs `docker compose
down` without deleting volumes. The `trigger-docker` image (50 GiB by default)
follows native `virtualisation.docker.daemon.settings.data-root`, so named Docker
volumes and downloaded images persist. Bind mounts outside Docker's data root
need separate caller persistence. Provision Compose/environment files and order
`trigger-compose.service` after their provisioning units. Caller files must
define compatible images, dependencies, health checks, credentials, network
policy, restart policies, and any application-specific bootstrap or upgrades.

## Validation boundary

The evaluated baseline is the flake's public `nixos-unstable` pin
`e713fda5ec9fad59317d86214b1ee646a11896ea`. Native option and package
compatibility follows the caller's chosen nixpkgs input. Older inputs can expose
unsupported packages; the library does not permit insecure packages implicitly.

`tests/profiles.nix` evaluates independently selected profiles against the real
pinned NixOS modules. Contracts exercise disabled profiles, service generation,
required settings, native overrides, dynamic-user backing directories, Prowlarr's native bind mounts, PostgreSQL
parent volumes and child-directory ownership, separate document paths, browser overrides, and disabling a
named volume. Credentials in tests are paths that are never opened. The SABnzbd
fixture explicitly permits only its upstream `unrar` dependency; the library does
not change the caller's package-license policy.

Module evaluation checks composition and declared settings. It does not prove
service startup, migrations, image availability, external integrations, or
backup/restore. Runtime validation and data migration remain deployment work.
