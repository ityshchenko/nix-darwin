{ inputs, ... }:

{
  # Shared home-manager wiring. Packages come from the profiles in modules/profiles/.
  flake.modules.darwin.home =
    { config, ... }:
    let
      user = config.host.user.name;
    in
    {
      imports = [ inputs.home-manager.darwinModules.home-manager ];

      users.users.${user}.home = "/Users/${user}";

      home-manager = {
        useGlobalPkgs = true;
        # Install user packages into /etc/profiles/per-user/<user>, on PATH for that user.
        useUserPackages = true;

        users.${user}.home.stateVersion = "26.05";
      };
    };
}
