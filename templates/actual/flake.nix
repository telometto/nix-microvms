{
  description = "An Actual Budget MicroVM configured by this deployment";
  inputs = {
    nix-microvms.url = "github:telometto/nix-microvms";
    nixpkgs.follows = "nix-microvms/nixpkgs";
    microvm.follows = "nix-microvms/microvm";
  };
  outputs = inputs: {
    nixosConfigurations.budget = inputs.nix-microvms.lib.mkMicrovm {
      inherit inputs;
      system = "x86_64-linux";
      modules = [
        inputs.nix-microvms.nixosModules.actual
        ./guest.nix
      ];
    };
  };
}
