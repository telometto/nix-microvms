{
  inputs,
  modules,
  system ? "x86_64-linux",
}:
let
  library = import ../lib { inherit inputs; };
  alternateSource = builtins.path {
    path = inputs.microvm.outPath;
    name = "consumer-microvm-source";
  };
  consumerInputs = {
    inherit (inputs) nixpkgs;
    microvm.nixosModules.microvm = alternateSource + "/nixos-modules/microvm";
  };
  guest = library.mkMicrovm {
    inputs = consumerInputs;
    inherit system;
    modules = [
      modules.actual
      {
        system.stateVersion = "26.05";
        networking.hostName = "consumer-budget";
        microvmServices.actual.enable = true;
        microvm.mem = 3072;
      }
    ];
  };
  result = builtins.tryEval (
    builtins.deepSeq guest.config.microvm.mem guest.config.services.actual.enable
  );
in
{
  consumerMicrovmInputCanDiffer = result.success && result.value;
}
