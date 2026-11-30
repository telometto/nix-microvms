# nix-microvms

Reusable NixOS guest modules and service profiles for [microvm.nix](https://github.com/microvm-nix/microvm.nix).

This library owns guest setup and persistence defaults. Your flake owns deployment identities, network topology, storage locations, package policy, credentials, and host integrations. There is no dependency on nix-config, nix-secrets, personal domains, or any particular secret manager.

## Current status

This is the initial implementation, prepared for review as a pull request. Until it is merged, use the PR branch or an explicit commit pin as the flake input. The examples and template use the default branch for normal consumption after merge. The existing nix-config deployment has an explicit opt-in integration; making it the default requires selecting a reviewed revision, pinning it, and validating the private deployment in CI.

The public profile set covers the existing guest workloads, using upstream NixOS modules where available. Profiles are configurable starting points; service-specific provisioning is documented in [docs/profiles.md](docs/profiles.md). Trigger requires a caller-provided complete Compose deployment. No profile is claimed to have been deployed merely because its evaluation passes.

## Use a guest module

Add these inputs to your own flake, using an explicit reviewed commit when appropriate:

```nix
inputs = {
  nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  microvm = {
    url = "github:microvm-nix/microvm.nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  nix-microvms = {
    url = "github:telometto/nix-microvms";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.microvm.follows = "microvm";
  };
};
```

The guest modules use the upstream MicroVM module supplied by `lib.mkMicrovm`, your host's `microvm.vms.<name>.config` evaluator, or your explicit NixOS imports. The modules are **guest modules**: import them inside a guest configuration, not directly into a physical host configuration.

```nix
# In a NixOS host that imports microvm.nixosModules.host:
microvm.vms.budget.config = {
  imports = [ inputs.nix-microvms.nixosModules.actual ];

  system.stateVersion = "26.05";
  networking.hostName = "budget";
  microvmServices.actual.enable = true;

  microvm.mem = 2048;
  microvm.vcpu = 2;
  microvm.vsock.cid = 42;
  services.actual.settings.port = 5006;
  services.actual.settings.dataDir = "/var/lib/budget";
  microvmServices.volumes.actual.size = 2048;

  microvmServices.network = {
    ip = "192.0.2.2";
    prefixLength = 24;
    gateway = "192.0.2.1";
    dns = [ "192.0.2.1" ];
    mac = "02:00:00:00:00:02";
    tapId = "budget-tap";
  };
};
```

Configure the matching host TAP/bridge, routing, DNS, and firewall policy in your host configuration. These example addresses are reserved for documentation. Allocate unique TAP names, MACs, IPs and vsock CIDs for concurrently running guests. With `microvmServices.network = null` (the default), the library leaves networking to your native NixOS and MicroVM settings.

For a standalone guest output:

```nix
nixosConfigurations.budget = inputs.nix-microvms.lib.mkMicrovm {
  inherit system;
  modules = [
    inputs.nix-microvms.nixosModules.actual
    ./budget.nix
  ];
};
```

`lib.mkMicrovm` includes the upstream MicroVM module and accepts ordinary NixOS modules and `specialArgs`. Pass `inputs = yourInputs;` to construct using your own nixpkgs and microvm inputs. Those inputs must supply `nixpkgs` and `microvm`; ordinary `nixpkgs.overlays`, service `package` options, and `microvm` options remain available.

## Module interface

- `nixosModules.base`: optional static networking, named volumes/shares, optional SSH administration, store sharing, and overridable hardening defaults.
- `nixosModules.<profile>`: base plus one disabled-by-default profile; select it with `microvmServices.<profile>.enable = true`.
- `nixosModules.default`: base plus declarations for all profiles; profiles remain disabled until enabled explicitly.
- `lib.mkMicrovmConfig`: lower-level guest infrastructure helper, including compatibility support for caller-supplied network defaults.
- `lib.ipv4`: pure address/subnet validation helpers.
- `templates.default`: a standalone Actual Budget guest flake, ready to customize.

Use native `services.<name>.*` options for normal application configuration. Profiles add persistence at `microvmServices.volumes.<name>`. Image size is the initial size in MiB; changing the value does not resize an existing image. Preserve image filenames and mount points when migrating existing data. Disabling a generated volume leaves persistence management to the caller.

```nix
microvmServices.shares.media = {
  source = "/srv/media";       # Host runtime directory, never read during evaluation.
  mountPoint = "/media";      # Guest runtime directory.
  readOnly = true;
};
```

Named volume options are `enable`, `image`, `mountPoint`, `size`, `direct`, and `fsType`. Named share options are `enable`, `source`, `mountPoint`, `tag`, `proto`, `readOnly`, and `extraArgs`. Native `microvm.volumes`, `microvm.shares`, and `microvm.devices` remain available. Duplicate storage mount points are rejected. Neither named shares nor credential paths cause host data to be copied into the Nix store.

`microvmServices.shareStore.enable` defaults to true and shares `/nix/store` read-only. Set it false when configuring a different store arrangement. `microvmServices.hardening.enable` controls a small set of overridable kernel, coredump and zram defaults.

## Credentials and administration

Configure credentials through the native service's runtime file options. Your deployment can use SOPS, agenix, systemd credentials, or another mechanism to populate those paths. The library does not inspect secret contents or impose secret names, recipients, or an encrypted-file layout.

SSH administration is disabled by default. To enable it, configure `microvmServices.admin.enable`, `name`, and `authorizedKeys`. The library persists generated host keys on a named `ssh` volume (64 MiB, `/persist/ssh` by default). Use native `users.users.<name>` and sudo options to choose account authentication and privilege policy; SSH keys alone do not grant passwordless sudo. There are no default authorized keys or passwords.

## Validation and development

`nix fmt` runs [treefmt-nix](https://github.com/numtide/treefmt-nix), configured in `treefmt.nix`, with nixfmt for Nix, shfmt for shell scripts (two-space indentation, `-ci`, `-sr`), yamlfmt for YAML, mdformat for Markdown, jsonfmt for JSON, and Ruff for Python formatting and linting. Lockfiles and GitHub Actions workflows are excluded. Run `nix fmt -- --ci` for a fresh formatting pass that fails if any files change; `nix flake check` checks the same formatting policy on a separate copy of the source.

The lockfile contains only public inputs. The checked package baseline is the locked nixos-unstable revision on x86_64-linux; other architectures/package baselines are configurable but are not covered by the current checks. The initial stable pin was replaced because it rejected its outdated Immich package as insecure; the library does not weaken nixpkgs security or licensing policy.

```sh
nix flake check path:. --print-build-logs
nix eval --raw path:.#nixosConfigurations.example-actual.config.microvm.declaredRunner.drvPath
nix fmt -- --ci
git diff --check
```

Contracts evaluate real upstream NixOS/MicroVM modules, disabled profiles, service-unit generation, native overrides, named-volume derivation, runtime credential references, and malformed storage/network configuration. These are evaluation contracts, not boot or application-acceptance tests. The example runner command also forces complete guest/runner derivation evaluation. Building or booting a guest is a separate operation.

See [docs/profiles.md](docs/profiles.md) for application requirements and [docs/design.md](docs/design.md) for the extraction architecture.

## License

Copyright 2026 nix-microvms contributors. Licensed under the [Apache License, Version 2.0](LICENSE).
