{
  # Everyday browsers, security, comms and CLI tools.
  flake.modules.darwin.profile-common =
    { config, pkgs, ... }:
    {
      home-manager.users.${config.host.user.name}.home.packages = with pkgs; [
        firefox
        google-chrome
        keepassxc
        vscode
        signal-desktop
        teams
        keka

        github-cli
        sops
        age
        age-plugin-se
        age-plugin-yubikey
        yubikey-manager
        yq-go
        pwgen
        claude-code
        inetutils
        mas
      ];

      homebrew.casks = [
        "keepingyouawake"
        { name = "openlogi"; greedy = true; }
      ];
    };
}
