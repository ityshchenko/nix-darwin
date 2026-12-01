{
  # Python development. uv is pinned to the interpreters installed here.
  flake.modules.darwin.profile-python =
    { config, pkgs, ... }:
    let
      # Every interpreter ships bin/idle, bin/pydoc, etc., which collide in one profile.
      # Expose only the versioned executables (python3.X, not -config).
      versionedBin =
        py:
        pkgs.runCommand "${py.name}-versioned-bin" { } ''
          mkdir -p $out/bin
          for f in ${py}/bin/*; do
            name=$(basename "$f")
            case "$name" in
              python3.[0-9]*-config) ;;
              python3.[0-9]*) ln -s "$f" "$out/bin/$name" ;;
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
      home-manager.users.${config.host.user.name}.home.packages = [
        pkgs.uv
        pkgs.cloc
        pkgs.platformio
      ]
      ++ map versionedBin interpreters;

      # Make uv use only the interpreters installed above and never download its own.
      environment.variables = {
        UV_PYTHON_PREFERENCE = "only-system";
        UV_PYTHON_DOWNLOADS = "never";
      };

      homebrew.casks = [
        "jetbrains-toolbox"
      ];
    };
}
