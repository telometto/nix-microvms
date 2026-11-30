{ inputs }: # Reserved for optional public module integrations.
{
  actual = import ./actual.nix;
  adguard = import ./adguard.nix;
  bazarr = import ./bazarr.nix;
  brave = import ./brave.nix;
  cross-seed = import ./cross-seed.nix;
  firefly = import ./firefly.nix;
  firefly-importer = import ./firefly-importer.nix;
  firefox = import ./firefox.nix;
  flaresolverr = import ./flaresolverr.nix;
  gitea = import ./gitea.nix;
  immich = import ./immich.nix;
  jellyfin = import ./jellyfin.nix;
  lidarr = import ./lidarr.nix;
  matrix-synapse = import ./matrix-synapse.nix;
  mealie = import ./mealie.nix;
  ombi = import ./ombi.nix;
  paperless = import ./paperless.nix;
  pocket-id = import ./pocket-id.nix;
  prowlarr = import ./prowlarr.nix;
  qbittorrent = import ./qbittorrent.nix;
  radarr = import ./radarr.nix;
  readarr = import ./readarr.nix;
  sabnzbd = import ./sabnzbd.nix;
  searx = import ./searx.nix;
  seerr = import ./seerr.nix;
  sonarr = import ./sonarr.nix;
  tautulli = import ./tautulli.nix;
  trigger = import ./trigger.nix;
  wireguard = import ./wireguard.nix;
}
