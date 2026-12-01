{
  flake.modules.darwin.base =
    { lib, ... }:
    {
      options.host = {
        name = lib.mkOption {
          type = lib.types.str;
          default = "Ivans-MacBook-Pro";
        };
        user.name = lib.mkOption {
          type = lib.types.str;
          default = "tihon";
        };
        system = lib.mkOption {
          type = lib.types.str;
          default = "aarch64-darwin";
        };
      };
    };
}
