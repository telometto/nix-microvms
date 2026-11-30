{
  description = "Reusable NixOS MicroVM guest modules and service profiles";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{ self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forSystems = nixpkgs.lib.genAttrs systems;
      treefmtEval = forSystems (
        system: inputs.treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix
      );
      profiles = import ./modules/profiles { inherit inputs; };
      base = ./modules/base.nix;
      publicLibrary = import ./lib { inherit inputs; };
      contractCheck =
        system: name: cases:
        let
          failures = builtins.filter (key: !cases.${key}) (builtins.attrNames cases);
          pkgs = nixpkgs.legacyPackages.${system};
        in
        assert nixpkgs.lib.assertMsg (
          failures == [ ]
        ) "${name} contracts failed: ${builtins.concatStringsSep ", " failures}";
        pkgs.runCommand name { } "touch $out";
    in
    {
      lib = publicLibrary;
      nixosModules = {
        inherit base;
        default = {
          imports = [ base ] ++ builtins.attrValues profiles;
        };
      }
      // builtins.mapAttrs (_: profile: {
        imports = [
          base
          profile
        ];
      }) profiles;
      formatter = forSystems (system: treefmtEval.${system}.config.build.wrapper);
      checks = forSystems (system: {
        formatting = treefmtEval.${system}.config.build.check self;
        base-contracts = contractCheck system "base-contracts" (
          import ./tests/base.nix { inherit inputs system; }
        );
        consumer-inputs = contractCheck system "consumer-inputs" (
          import ./tests/consumer-inputs.nix {
            inherit inputs system;
            modules = self.nixosModules;
          }
        );
        profile-contracts = contractCheck system "profile-contracts" (
          import ./tests/profiles.nix { inherit inputs system; }
        );
      });
      templates.default = {
        path = ./templates/actual;
        description = "An Actual Budget guest using reusable MicroVM modules";
      };
      nixosConfigurations.example-actual = publicLibrary.mkMicrovm {
        modules = [
          self.nixosModules.actual
          ./examples/actual.nix
        ];
      };
    };
}
