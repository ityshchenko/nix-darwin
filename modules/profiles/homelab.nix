{
  # Homelab: Kubernetes, infrastructure, network and hardware tinkering.
  flake.modules.darwin.profile-homelab =
    { config, pkgs, ... }:
    {
      home-manager.users.${config.host.user.name}.home.packages = with pkgs; [
        kubectl
        krew
        opentofu
        freelens-bin
        winbox
        nmap
        picocom
        proxmark3
      ];

      homebrew.casks = [
        # nixpkgs' "rancher" is only the Rancher Server CLI; the desktop app is a cask.
        { name = "rancher"; greedy = true; }
        { name = "rustdesk"; greedy = true; }
        "raspberry-pi-imager"
        "qflipper"
      ];
    };
}
