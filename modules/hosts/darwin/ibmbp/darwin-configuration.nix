{ inputs, ... }:

{
  flake.modules.darwin.ibmbp =
    { config, pkgs, ... }:
    let
      user = config.host.user.name;
    in
    {
      services.tailscale.enable = true;

      environment.systemPath = [
        "/opt/homebrew/bin"
        "/opt/homebrew/sbin"
      ];

      environment.variables = {
        EDITOR = "vim";
        VISUAL = "vim";
        SOPS_AGE_KEY_FILE = "$HOME/.config/sops/age/keys.txt";
      };

      system.primaryUser = user;

      # Enable alternative shell support in nix-darwin.
      # programs.fish.enable = true;
      programs.zsh.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";

      system.defaults = {
        dock = {
          autohide = true;
          autohide-delay = 0.2;
          autohide-time-modifier = 0.1;
          orientation = "right";
          showhidden = false;
          show-recents = false;
          tilesize = 48;
        };
        NSGlobalDomain = {
          AppleShowAllExtensions = true;
          InitialKeyRepeat = 15;
          KeyRepeat = 2;
          "com.apple.keyboard.fnState" = true;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
        };
        finder = {
          ShowPathbar = true;
          ShowStatusBar = true;
        };
        CustomUserPreferences = {
          "com.apple.finder" = {
            NewWindowTargetPath = "file:///Users/${user}/";
            NewWindowTarget = "PfHm";
            FXDefaultSearchScope = "SCcf";
          };
          "com.apple.desktopservices" = {
            # Disable creating .DS_Store files in network an USB volumes
            DSDontWriteNetworkStores = true;
            DSDontWriteUSBStores = true;
          };
        };
      };

      # Custom/Unmapped preferences go here
      system.defaults.CustomUserPreferences = {
        NSGlobalDomain = {
          # This bypasses the strict option check and writes directly to global defaults
          NSAllowContinuousSpellChecking = false;
          # Inline text completion / predictions and smart substitutions
          NSAutomaticTextCompletionEnabled = false;
          NSAutomaticInlinePredictionEnabled = false;
          NSAutomaticQuoteSubstitutionEnabled = false;
          NSAutomaticDashSubstitutionEnabled = false;
          # WebKit-based apps (Safari, Mail, etc.)
          WebAutomaticSpellingCorrectionEnabled = false;
          WebContinuousSpellCheckingEnabled = false;
          WebAutomaticTextReplacementEnabled = false;
          WebAutomaticQuoteSubstitutionEnabled = false;
          WebAutomaticDashSubstitutionEnabled = false;
        };

        # Keep your universal control configurations alongside it
        "com.apple.universalcontrol" = {
          DisableMagicEdges = true;
          SuspendPairing = true;
        };
      };

      # Allow sudo with TouchID
      security.pam.services.sudo_local.touchIdAuth = true;
      # Fix for tmux/screen
      security.pam.services.sudo_local.reattach = true;

      # Nix daemon is managed automatically when nix.enable is on.
    };
}
