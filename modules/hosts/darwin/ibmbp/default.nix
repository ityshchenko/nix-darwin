{ config, inputs, ... }:

{
  # Build with: darwin-rebuild build --flake .#Ivans-MacBook-Pro
  flake.darwinConfigurations."Ivans-MacBook-Pro" = inputs.nix-darwin.lib.darwinSystem {
    system = "aarch64-darwin";
    specialArgs = { inherit inputs; };
    modules = with config.flake.modules.darwin; [
      base
      sops
      packages
      home
      homebrew
      ibmbp
    ];
  };
}
