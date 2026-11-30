# Actual Budget guest

This template configures a standalone guest output using nix-microvms. Choose network identities, state filenames/sizes and system.stateVersion before first deployment. The documentation addresses in guest.nix must be replaced with your own network configuration, and the corresponding host TAP/bridge must exist. For host-managed deployment, import the same guest module into `microvm.vms.budget.config` on a host using upstream microvm.nix.

After the nix-microvms repository is published, build with:

```sh
nix build .#nixosConfigurations.budget.config.microvm.declaredRunner
```

Before publication, explicitly override the library source with its canonical absolute checkout path and use `--no-write-lock-file` for temporary development.
