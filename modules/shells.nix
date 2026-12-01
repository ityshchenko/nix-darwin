{ inputs, ... }:

{
  perSystem =
    { system, ... }:
    let
      pkgs = inputs.nixpkgs.legacyPackages.${system};
    in
    {
      # Encrypting/editing secrets: `nix develop` puts the age plugins on PATH.
      devShells.default = pkgs.mkShell {
        nativeBuildInputs = with pkgs; [
          bashInteractive
          git
          age
          age-plugin-se
          age-plugin-yubikey
          sops
        ];
        shellHook = ''
          export EDITOR=vim
        '';
      };
    };
}
