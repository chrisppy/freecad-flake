# Changelog

All notable changes to freecad-flake are recorded here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

There are no tagged releases yet, so changes are grouped by date under
Unreleased. Routine flake input updates and formatting commits are left out.

## Unreleased

### 2026-12-27

#### Changed

- Its tack pins are marked `recomposable`, so a tack project that pins it can
  share its own nixpkgs and devfmt with `follows` instead of a second copy (and
  stops tracing "not marked recomposable" on every eval).

### 2026-12-15

#### Fixed

- FreeCAD 26.3's BIM tools (Column, for one) failing with "No module named
  defusedxml". nixpkgs' wrapper only puts its 1.1.x Python deps on
  PYTHONPATH, so the 26.3 override now adds defusedxml and typing-extensions,
  which upstream lists as runtime requirements.

### 2026-12-03

#### Changed

- FreeCAD 26.3 by default, built from nixpkgs' package with the 26.3 source
  until nixpkgs ships it (`packages/freecad.nix`). nixpkgs' PYTHONPATH patch
  is redone for 26.3 in `patches/`; its PySide 6.12 patch is already in 26.3.
  Adds 26.3's new build inputs (lark, Fontconfig, FreeType, HarfBuzz) and
  builds against nixpkgs' Coin and pivy rather than FreeCAD's bundled forks,
  without the unit tests (they now need a system GTest).
  Falls back to nixpkgs' package once it reaches 26.3.

#### Added

- A Check workflow (red-oxide/github-workflows' `check.yml`) that runs the
  flake checks on pull requests and master, now including a FreeCAD build
  (`checks.freecad`). Master builds go to the red-oxide Cachix.
- `programs.freecad.basePackage`, the FreeCAD build to wrap; set
  `pkgs.freecad` to stay on nixpkgs' version.

### 2026-12-01

#### Fixed

- `pythons` and `makeWrapperFlags` default to `[ ]` instead of `null`, which
  their list types rejected, so leaving either unset failed evaluation.

#### Added

- `programs.freecad.userCfg` and `systemCfg` also take a Nix attrset, rendered
  to FreeCAD's parameter XML (groups, `FCBool`, `FCInt`, `FCFloat`, `FCText`,
  and `FCUInt` through `lib.uint`). Attrsets from several modules merge.
- `programs.freecad.cfgMode`: `seed` (default, the old behavior) copies the
  files only when missing; `merge` writes the values set in Nix into the
  existing files on every launch and keeps everything else; `overwrite`
  replaces them on every launch.
- `lib.toCfg` and `lib.uint` flake outputs, and a `checks.cfg` test for the
  renderer.

### 2026-11-28

#### Changed

- `just update` runs tack from a dev shell (devfmt's plus tack), where it is a
  tack pin, instead of `nix run github:manic-systems/tack/v2.0.0`. That no
  longer asks to trust tack's `extra-substituters`, and the version moves with
  the other pins.

### 2026-11-27

#### Changed

- Inputs are pinned with [tack](https://github.com/manic-systems/tack) in
  `.tack/` instead of flake inputs; `flake.lock` is gone. Consumers should drop
  any `freecad-flake.inputs.*.follows`.
- Plugins are tack pins in the `plugins` group of `.tack/pins.toml` instead of
  `plugins/*.nix`, and follow upstream's versioned release tags
  (`V{version}-beta`, `v{version}`) instead of the moving `Last`/`last` tags.
- One daily `update-pins` workflow runs `tack update` and replaces both the
  `update-flake-lock` and `update-plugins` workflows.

#### Removed

- `plugins/*.nix` and `scripts/update-plugins.sh`.

### 2026-11-26

#### Added

- Daily `update-plugins` workflow that opens a PR when SheetMetal's or
  Fasteners' upstream release tag moves.

#### Changed

- SheetMetal and Fasteners are pinned to commits instead of upstream's moving
  `Last`/`last` tags, whose hashes broke on every upstream release.

### 2026-11-07

#### Added

- justfile.

#### Changed

- Usage and options moved from the README to [docs/usage.md](./docs/usage.md).

### 2026-10-25

#### Added

- README.

### 2026-10-17

#### Added

- Flake inputs are updated by a scheduled workflow.

### 2026-10-12

- Initial release: a FreeCAD wrapper module for NixOS and Home Manager built on
  `pkgs.freecad.customize`, with `user.cfg` and `system.cfg` injection and
  plugins discovered from `plugins/` (sheet-metal, fasteners, history).
