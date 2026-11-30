# Validation record — 2026-11-30

The initial public module extraction was validated locally on branch `codex/reusable-microvms`. This records implementation evidence, not a production deployment.

## Public dependencies and scope

- nixpkgs: nixos-unstable, `e713fda5ec9fad59317d86214b1ee646a11896ea`.
- microvm.nix: `430a46d03ef15f1b8b715fafa85f21847960b783`.
- Platform checked: x86_64-linux.
- License: Apache-2.0, selected by the repository owner.
- No nix-config or nix-secrets dependency exists in library implementation or tests.

## Passed

```sh
nix flake check path:. --print-build-logs
nix build --builders '' --no-link path:.#nixosConfigurations.example-actual.config.microvm.declaredRunner
nix fmt -- --ci
git diff --check
git diff --cached --check
```

The three public check groups cover 18 base contracts, 26 profile contracts, and one independent-input contract. All 29 profiles force real upstream service-unit generation. The checks cover disabled profiles, native service disabling, native overrides, generated volumes and ownership, runtime credential references, malformed storage/network inputs, and a distinct upstream MicroVM module identity supplied by the caller.

The complete Actual guest/runner was built, not merely evaluated:

```text
/nix/store/ply39bxkhdlkg5cnv3vxqg0mrz1y25jl-microvm-cloud-hypervisor-budget
```

The corresponding 28-guest public consumer compatibility check also built successfully from nix-config, using an explicit canonical path to this repository. It compared all existing infrastructure allocations, custom storage/routes/shares, invalid-input behavior and constructor module assembly against the preserved legacy implementation. It was checked on both the initial stable public inputs and the final public unstable inputs.

## Review fixes

A fresh read-only reviewer identified and rechecked corrections for Prowlarr's DynamicUser backing mount, PostgreSQL's fresh-filesystem parent/child layout, native-disable ghost units, and duplicate upstream-module imports with independently pinned inputs. Full runner evaluation additionally caught a conflicting upstream sysctl default; the hardening default now permits ordinary overrides.

## Remaining deployment work

The library and consumer preparation are reviewed separately. The existing deployment retains its original default implementation and an explicit library opt-in until a reviewed public revision is pinned and validated in the consumer's private CI. Personal guest configuration remains in the consumer; it supplies deployment choices rather than becoming a dependency of the public library.

Guests were not booted. Application acceptance, database migration, backup/restore, container availability, private service/host evaluation, and host activation were not performed. These checks preceded publication; no guest was deployed.
