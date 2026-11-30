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

### Store-export follow-up

PR #1's six-point review found that `lib.mkMicrovmConfig` omitted exporter-side read-only enforcement on its fixed `/nix/store` share. The helper now sets `readOnly = true`, matching the base module. Host-store write impact was conditional on a writable backing mount and sufficient exporter permissions; default NixOS read-only store mounts mitigate the original omission. No successful host-store write was demonstrated.

Three new base contracts evaluate the exported helper without the base module, check that its guest assertions pass, require its store export to be read-only, and preserve a caller-supplied writable data share. The data source is a nonexistent runtime path, so evaluation does not require host data. Before the fix, base-contract evaluation failed specifically on `helperStoreShareReadOnly`; the two control contracts passed. After the fix, these checks passed with the locked public inputs on x86_64-linux:

```sh
nix flake check path:. --offline --no-write-lock-file --option builders '' --print-build-logs
nix eval --offline --no-write-lock-file --raw path:.#nixosConfigurations.example-actual.config.microvm.declaredRunner.drvPath
nix fmt --offline --no-write-lock-file -- --ci
git diff --check
git diff --cached --check
```

The public checks now cover 21 base contracts, 26 profile contracts, and one independent-input contract. This follow-up evaluated the full public flake and reused cached contract derivations; it did not rebuild a complete guest runner, boot a guest, test writes against a live export, evaluate private consumers, or activate a host.

## Formatter integration

The formatter now uses treefmt-nix with nixfmt, shfmt, yamlfmt, mdformat, jsonfmt, and Ruff, following the same policy as nix-config. The new public input follows the existing nixpkgs input; existing nixpkgs and MicroVM revisions are unchanged. Formatting is also a flake check.

Temporary fixtures verified all six languages, the `.bash` extension, Ruff's unused-import fix, lockfile and workflow exclusions, CI failure when formatting changes files, and a second CI pass with no changes. The formatter and documentation also passed a targeted `nix fmt -- --ci` and `git diff --check`.

The full public flake check passed on a temporary copy containing committed modules plus the formatter changes and Markdown normalization. That copy excluded the three pre-existing uncommitted edits in `examples/actual.nix`, `templates/actual/guest.nix`, and `tests/eval.nix`. Full-worktree formatting and flake validation remain blocked by the pre-existing syntax error in `examples/actual.nix` (line 23). No guest was rebuilt, booted, or activated for this formatter change.

## Remaining deployment work

The library and consumer preparation are reviewed separately. The existing deployment retains its original default implementation and an explicit library opt-in until a reviewed public revision is pinned and validated in the consumer's private CI. Personal guest configuration remains in the consumer; it supplies deployment choices rather than becoming a dependency of the public library.

Guests were not booted. Application acceptance, database migration, backup/restore, container availability, private service/host evaluation, and host activation were not performed. These checks preceded publication; no guest was deployed.
