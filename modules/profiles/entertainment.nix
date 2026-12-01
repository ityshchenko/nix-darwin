{
  # Video, media download and games.
  flake.modules.darwin.profile-entertainment =
    { config, pkgs, ... }:
    {
      home-manager.users.${config.host.user.name}.home.packages = with pkgs; [
        iina
        vlc-bin-universal
        yt-dlp
        ffmpeg-headless
      ];

      homebrew.casks = [
        { name = "steam"; greedy = true; }
        { name = "battle-net"; greedy = true; }
      ];
    };
}
