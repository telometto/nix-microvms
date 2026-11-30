# Reusable MicroVMs Implementation Plan

> **For agentic workers:** Use the accepted design in `docs/design.md`; execute the independent tasks with explicit file ownership, then review and integrate.

**Goal:** Extract a public reusable MicroVM module library and consume it from nix-config while preserving personal deployment settings.

**Architecture:** Ordinary NixOS guest modules and typed options compose with upstream microvm.nix. Optional service profiles own reusable behavior; nix-config owns deployment data.

**Tech Stack:** Nix flakes, NixOS module system, microvm.nix, public evaluation and runtime checks.

**Spec:** `docs/design.md`

## Global Constraints

- No private flake inputs or dependencies on nix-config inside the public library.
- No secret-file inspection, no activation, no publication.
- Preserve nix-config's VM identities, filenames, paths and personal policies.
- No visible tool-created directories directly under HOME.
- Profiles are independently importable; disabled profiles have no service/storage effects.

## Review Focus

- Overridden service directories must remain consistent with generated persistent volumes.
- Empty or duplicate guest storage identities must fail clearly before deployment.
- A disabled optional integration must not require private arguments or undeclared options.
- Configured credentials must remain runtime file references.
- Multiple guest instances and host deployments must not inherit personal allocations.

### Task 1: Public module foundation

**Files:** flake.nix, flake.lock, modules/base.nix, lib/default.nix, lib/mkMicrovmConfig.nix, lib/ipv4.nix, tests/base.nix, tests/eval.nix, CI and public README/examples.
**Produces:** interface from docs/design.md and public evaluation entry point.

- [x] Write and run failing module contracts for overrides, named volumes, collisions, networking and optional administration.
- [x] Implement common base and constructors with no private arguments.
- [x] Run the contracts to green and add public flake checks.

### Task 2: Reusable service profiles

**Files:** modules/profiles/\*\*, tests/profiles.nix, docs/profiles.md.
**Consumes:** base module translating microvmServices.volumes.<name> into upstream volumes.
**Produces:** `{ inputs }: { <profile> = <NixOS module>; }` from modules/profiles/default.nix.

- [x] Establish failing real evaluation contracts for disabled and enabled profiles and overridden service data paths.
- [x] Add independently configurable profiles corresponding to existing VM workloads, using native upstream options and generic credential paths.
- [x] Verify each profile's evaluation and document required inputs and supported functionality honestly.

### Task 3: nix-config consumption

**Files:** nix-config flake.nix, vms/flake-microvms.nix, vms/mkMicrovmConfig.nix, related focused tests and documentation.
**Consumes:** new flake constructor and network helper; local development input until a real remote revision exists.

- [x] Establish focused public compatibility contracts against the existing guest-construction behavior.
- [x] Consume the new library, preserve existing deployment data, and document local source pinning.
- [x] Run applicable compatibility/static checks without reading private inputs.

### Task 4: Integration and review

- [x] Run public flake evaluation and applicable checks, formatting and diff checks.
- [x] Review the complete diff with a fresh reviewer; fix material findings and rerun affected checks.
- [x] Record checks and remaining environment limitations, branch names, local integration and stash recovery.

## Implementation decisions and validation

- All 29 public profiles are disabled by default and use native service options; guest module exports compose with the caller's chosen upstream MicroVM module.
- Native OCI containers replace the earlier optional Quadlet dependency. Trigger is explicitly a caller-supplied Compose deployment, not a complete bundled stack.
- The public package baseline was changed to locked nixos-unstable because stable's Immich package is marked insecure. No insecure exception was added.
- Native service disabling preserves the declared data disk for maintenance while removing service-only units and user-dependent tmpfiles rules.
- PostgreSQL mounts a dedicated parent of PGDATA; Prowlarr and other DynamicUser profiles preserve the actual backing directories.
- The consumer integration remains explicit opt-in until a reviewed public revision is selected and pinned, with its default helper preserved byte-for-byte. No mandatory new dependency was added to the normal flake.
- Public flake checks, the complete Actual MicroVM runner build, independent-input composition, formatter CI mode, and public 28-guest consumer compatibility passed. Independent review findings were addressed. See ../../validation.md for details.
- No private flake evaluation, boot, host activation, publication or application acceptance was performed.
