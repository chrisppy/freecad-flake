# FreeCAD 26.3 on top of nixpkgs' FreeCAD package, until nixpkgs ships it.
# Once nixpkgs has 26.3 or newer, its own package is used unchanged and this
# override can be deleted.
{ pkgs }:
let
  inherit (pkgs) lib;
  version = "26.3";
in
if lib.versionAtLeast pkgs.freecad.version version then
  pkgs.freecad
else
  pkgs.freecad.overrideAttrs (old: {
    inherit version;

    src = pkgs.fetchFromGitHub {
      owner = "FreeCAD";
      repo = "FreeCAD";
      tag = version;
      hash = "sha256-1k41ieCuHppbJJ1obbg0FowaMXXGGFhwaO1qUvRQgQo=";
      fetchSubmodules = true;
    };

    # nixpkgs' PYTHONPATH patch, redone against 26.3. Its other patch (PySide
    # 6.12 include, FreeCAD#33408) is already in 26.3.
    patches = [ ../patches/0001-NIXOS-don-t-ignore-PYTHONPATH.patch ];

    buildInputs = old.buildInputs ++ [
      # New in 26.3: lark builds the BIM SQL parser at configure time, the
      # Sketcher GUI links Fontconfig, and FreeType now needs HarfBuzz.
      pkgs.python3Packages.lark
      pkgs.fontconfig
      pkgs.freetype
      pkgs.harfbuzz
    ];

    # nixpkgs bakes its 1.1.x Python deps into the wrapper's PYTHONPATH.
    # 26.3 also imports defusedxml at runtime (BIM, e.g. Column) and
    # typing-extensions, both runtime Requires in upstream's Fedora spec.
    qtWrapperArgs = old.qtWrapperArgs ++ [
      "--prefix"
      "PYTHONPATH"
      ":"
      (pkgs.python3Packages.makePythonPath (
        with pkgs.python3Packages;
        [
          defusedxml
          typing-extensions
        ]
      ))
    ];

    cmakeFlags = old.cmakeFlags ++ [
      # 26.3 bundles FreeCAD's own Coin and pivy forks and builds them by
      # default. Use nixpkgs' (same versions, 4.0.10 and 0.6.11) as 1.1.x did,
      # so only one Coin is loaded with nixpkgs' pivy on PYTHONPATH.
      (lib.cmakeBool "FREECAD_USE_EXTERNAL_COIN_PIVY" true)
      # 26.3's unit tests need a system GTest (1.1.x bundled googletest).
      # nixpkgs' package never runs them, so don't build them.
      (lib.cmakeBool "ENABLE_DEVELOPER_TESTS" false)
    ];
  })
