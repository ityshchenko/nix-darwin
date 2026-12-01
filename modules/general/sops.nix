{ inputs, ... }:

{
  flake.modules.darwin.sops =
    { config, ... }:
    let
      user = config.host.user.name;
    in
    {
      imports = [ inputs.sops-nix.darwinModules.sops ];

      # Activation-time decryption uses a dedicated host key (root-only), because
      # Touch ID (Secure Enclave) and YubiKey cannot be used by root during
      # darwin-rebuild. Edit secrets interactively with the SE or YubiKey identity
      # in ~/.config/sops/age/keys.txt. See README.md.
      sops = {
        defaultSopsFile = ../../secrets.yaml;
        validateSopsFiles = true;

        age = {
          sshKeyPaths = [ ];
          keyFile = "/var/lib/sops-nix/key.txt";
        };

        secrets = {
          # Wire into nix.extraOptions only after a real token is stored (see README).
          nix-access-tokens = {
            owner = "root";
            mode = "0400";
          };
          tailscale-authkey = {
            owner = user;
            group = "staff";
            mode = "0400";
          };
          example = {
            owner = user;
            group = "staff";
            mode = "0400";
          };
        };
      };
    };
}
