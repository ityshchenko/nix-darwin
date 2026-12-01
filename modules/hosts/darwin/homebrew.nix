{ inputs, ... }:

{
  flake.modules.darwin.homebrew =
    { config, ... }:
    {
      imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

      nix-homebrew = {
        # User who owns the Homebrew prefix
        user = config.host.user.name;

        # Migrate an existing Homebrew installation
        autoMigrate = true;

        enableRosetta = false;

        # Use pinned flake inputs instead of cloning taps at activation time
        mutableTaps = false;

        taps = {
          "homebrew/homebrew-core" = inputs.homebrew-core;
          "homebrew/homebrew-cask" = inputs.homebrew-cask;
          "nohajc/homebrew-anylinuxfs" = inputs.anylinuxfs;
        };
      };

      homebrew = {
        enable = true;

        # Make nix-darwin aware of the taps managed by nix-homebrew so that
        # `cleanup = "zap"` does not try to untap them.
        taps = builtins.attrNames config.nix-homebrew.taps;

        onActivation = {
          autoUpdate = false;
          cleanup = "zap"; # Uninstalls packages not defined here
          upgrade = true;
        };

        global = {
          brewfile = true;
          autoUpdate = false;
        };

        masApps = {
          "Windows App" = 1295203466;
          "uBlock Origin Lite" = 6745342698;
          "FastVPN: Secure and Private" = 1419729466;
          "Telegram" = 747648890;
          "Microsoft Word" = 462054704;
          "Microsoft Excel" = 462058435;
          "OneDrive" = 823766827;
        };

        brews = [
          "nohajc/anylinuxfs/anylinuxfs"
        ];

        casks = [
          "raspberry-pi-imager"
          "autodesk-fusion"
          "qflipper"
          { name = "battle-net"; greedy = true; }
          { name = "rustdesk"; greedy = true; }
          { name = "steam"; greedy = true; }
          { name = "freecad"; greedy = true; }
          { name = "orcaslicer"; greedy = true; }
          { name = "firefox"; greedy = true; }
          "jetbrains-toolbox"
          { name = "keepassxc"; greedy = true; }
          { name = "rancher"; greedy = true; }
          "keepingyouawake"
          { name = "openlogi"; greedy = true; }
        ];
      };
    };
}
