# Repository guidance

This flake provides reusable NixOS MicroVM guest modules. Keep the implementation independent of private repositories, personal domains, addresses, user accounts, secret schemas, and caller source trees.

Use upstream NixOS options where they already express the setting. New options belong under `microvmServices` and must have types and documentation. Credentials are runtime file paths; never read their contents during evaluation. Integrations with secret managers, reverse proxies, host network policy, and monitoring are optional.

Keep development output in XDG cache/config/state locations or mktemp scratch directories; do not create visible directories directly under HOME. Do not inspect secret files. Do not activate configurations or publish changes unless explicitly authorized.

Validate with public-only Nix evaluation, focused contract checks, formatting, and `git diff --check`. Document supported profiles and actual validation limits.
