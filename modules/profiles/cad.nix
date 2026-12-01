{
  # 3D printing and CAD. These are Homebrew casks: none of them build on nixpkgs for darwin.
  flake.modules.darwin.profile-cad = {
    homebrew.casks = [
      { name = "orcaslicer"; greedy = true; }
      { name = "freecad"; greedy = true; }
      "autodesk-fusion"
    ];
  };
}
