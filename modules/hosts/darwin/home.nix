{ inputs, ... }:

{
  flake.modules.darwin.home =
    { config, pkgs, ... }:
    let
      user = config.host.user.name;

      # Every interpreter ships bin/idle, bin/pydoc, etc., which collide in one profile.
      # Expose only the versioned executables (python3.X, pypy3.X, not -config).
      versionedBin =
        py:
        pkgs.runCommand "${py.name}-versioned-bin" { } ''
          mkdir -p $out/bin
          for f in ${py}/bin/*; do
            name=$(basename "$f")
            case "$name" in
              python3.[0-9]*-config|pypy3.[0-9]*-config) ;;
              python3.[0-9]*|pypy3.[0-9]*) ln -s "$f" "$out/bin/$name" ;;
            esac
          done
        '';
      interpreters = with pkgs; [
        python312
        python313
        python314
        python315
      ];
    in
    {
      imports = [ inputs.home-manager.darwinModules.home-manager ];

      users.users.${user}.home = "/Users/${user}";

      home-manager = {
        useGlobalPkgs = true;
        # Install user packages into /etc/profiles/per-user/<user>, on PATH for that user.
        useUserPackages = true;

        users.${user} = {
          home.stateVersion = "26.05";

          # Per-user tools. System-wide tools stay in modules/hosts/darwin/packages.nix.
          home.packages = (with pkgs; [
            # Secrets and crypto
            sops
            age
            age-plugin-se
            age-plugin-yubikey
            yubikey-manager

            # Dev and CLI
            github-cli
            yq-go
            kubectl
            krew
            uv
            platformio
            opentofu
            claude-code
            picocom
            proxmark3
            cloc
            pwgen
            nmap
            yt-dlp
            ffmpeg-headless
            inetutils
            mas

            # GUI apps. copyApps puts them in ~/Applications/Home Manager Apps (Spotlight-visible).
            vscode
            google-chrome
            signal-desktop
            keka
            iina
            vlc-bin-universal
            teams
            winbox
            freelens-bin
          ]) ++ map versionedBin interpreters;
        };
      };

      # Make uv use only the interpreters installed above and never download its own.
      environment.variables = {
        UV_PYTHON_PREFERENCE = "only-system";
        UV_PYTHON_DOWNLOADS = "never";
      };
    };
}
