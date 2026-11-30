{ inputs }:
{
  ipv4 = import ./ipv4.nix;
  mkMicrovmConfig = import ./mkMicrovmConfig.nix;
  mkMicrovm =
    args@{
      system ? "x86_64-linux",
      specialArgs ? { },
      modules ? [ ],
      ...
    }:
    let
      dependencies = args.inputs or inputs;
    in
    dependencies.nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [ dependencies.microvm.nixosModules.microvm ] ++ modules;
      specialArgs = {
        inputs = dependencies;
      }
      // specialArgs;
    };
}
