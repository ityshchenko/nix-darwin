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
      # Profiles for this personal laptop: package groups for user tihon.
      profile-common
      profile-entertainment
      profile-cad
      profile-python
      profile-homelab
    ];
  };
}
