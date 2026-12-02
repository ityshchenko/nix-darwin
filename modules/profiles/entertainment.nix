{
  # Video, media download and games.
  flake.modules.darwin.profile-entertainment =
    { config, pkgs, ... }:
    let
      # SVP needs a libmpv built with VapourSynth. IINA bundles its own libmpv,
      # so replace that file with one from an mpv that has VapourSynth enabled.
      mpvVapoursynth = pkgs.mpv-unwrapped.override { vapoursynthSupport = true; };

      iinaSvp = pkgs.iina.overrideAttrs (old: {
        # iina defines its own installPhase, so postInstall would never run.
        installPhase = old.installPhase + ''
          ln -sf ${mpvVapoursynth}/lib/libmpv.2.dylib \
            "$out/Applications/IINA.app/Contents/Frameworks/libmpv.2.dylib"
        '';
      });
    in
    {
      home-manager.users.${config.host.user.name}.home.packages = [
        iinaSvp
        pkgs.vlc-bin-universal
        pkgs.yt-dlp
        pkgs.ffmpeg-headless
      ];

      homebrew.casks = [
        { name = "steam"; greedy = true; }
        { name = "battle-net"; greedy = true; }
      ];
    };
}
