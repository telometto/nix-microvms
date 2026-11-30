{
  source ? ../.,
}:
let
  flake = builtins.getFlake (toString source);
  inherit (flake) inputs;
in
{
  base = import ./base.nix { inherit inputs; };
  consumer = import ./consumer-inputs.nix {
    inherit inputs;
    modules = flake.nixosModules;
  };
  profiles = import ./profiles.nix { inherit inputs; };
}
