{
  flake.modules.darwin.packages =
    { pkgs, ... }:
    {
      # System-wide tools. Per-user tools live in modules/hosts/darwin/home.nix.
      environment.systemPackages = [
        pkgs.vim
        pkgs.git
        pkgs.openssh
        pkgs.curlFull
        pkgs.python3
      ];
    };
}
