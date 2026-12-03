# ./modules/freecad.nix
{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkOption
    mkEnableOption
    types
    mkIf
    ;
  cfg = config.programs.freecad;
  cfgLib = import ../lib/cfg.nix { inherit lib; };

  # A parameter file is a path to an existing .cfg, or an attrset rendered
  # with ../lib/cfg.nix. Attrsets from several modules merge recursively.
  cfgFileType = types.nullOr (types.either types.path (types.attrsOf types.anything));
  cfgFile =
    name: v: if builtins.isAttrs v then pkgs.writeText "freecad-${name}.cfg" (cfgLib.toCfg v) else v;

  # cfgMode "merge"/"overwrite": a launcher step that applies one file on
  # every start ("seed" leaves this to the wrapper's own userCfg instead).
  mergeCfg = pkgs.writeScript "freecad-merge-cfg" (
    "#!${pkgs.python3.interpreter}\n" + builtins.readFile ../lib/merge-cfg.py
  );
  applyCfg =
    name: v:
    let
      src = cfgFile name v;
      dst = ''"$HOME/.config/FreeCAD/${name}.cfg"'';
      script = pkgs.writeShellScript "freecad-${cfg.cfgMode}-${name}-cfg" (
        if cfg.cfgMode == "merge" then
          "${mergeCfg} ${src} ${dst}"
        else
          ''
            mkdir -p "$HOME/.config/FreeCAD"
            cp -f --no-preserve=mode,ownership ${src} ${dst}
          ''
      );
    in
    lib.optionals (v != null) [
      "--run"
      "${script}"
    ];
  seeding = cfg.cfgMode == "seed";

  # Plugins are the tack pins in the `plugins` group of ../.tack/pins.toml.
  # Pins are fetched lazily, so only enabled plugins are downloaded.
  pins = import ../.tack;
  pluginNames = builtins.attrNames (
    lib.filterAttrs (_name: meta: meta.group or null == "plugins") pins._meta
  );

  # Result shape: { fasteners = <source>; history = <source>; "sheet-metal" = <source>; }
  availablePlugins = lib.genAttrs pluginNames (name: pins.${name});
in
{
  options.programs.freecad = {
    enable = mkEnableOption "customized FreeCAD installation wrapper";

    # Dynamic boolean toggles generated automatically based on upstream plugin files!
    plugins = lib.genAttrs pluginNames (
      name:
      mkOption {
        type = types.bool;
        default = false;
        description = "Enable the custom upstream ${name} workbench plugin.";
      }
    );

    # Seeds for ~/.config/FreeCAD/{user,system}.cfg. The wrapper copies one
    # only when that file doesn't exist yet.
    userCfg = mkOption {
      type = cfgFileType;
      default = null;
      example = lib.literalExpression ''
        {
          BaseApp.Preferences.Units = {
            UserSchema = 5;
            Decimals = 3;
          };
        }
      '';
      description = ''
        Seed for user.cfg: a path to an existing file, or an attrset of
        FreeCAD parameters (groups are attrsets; bools, ints, floats and
        strings become FCBool, FCInt, FCFloat and FCText; use
        `freecad-flake.lib.uint` for FCUInt). Copied by the launcher wrapper
        only when ~/.config/FreeCAD/user.cfg doesn't exist yet.
      '';
    };
    systemCfg = mkOption {
      type = cfgFileType;
      default = null;
      description = "Seed for system.cfg, in the same forms as `userCfg`.";
    };
    cfgMode = mkOption {
      type = types.enum [
        "seed"
        "merge"
        "overwrite"
      ];
      default = "seed";
      description = ''
        How userCfg and systemCfg reach ~/.config/FreeCAD:
        - seed: copied once, only when the file doesn't exist yet; FreeCAD
          owns it from then on.
        - merge: on every launch, each value they set is written into the
          existing file; everything else in it (recent files, window layout,
          other preferences) is kept. Changes made in FreeCAD to those values
          are reset at the next launch.
        - overwrite: on every launch, the file is replaced, so anything not
          set here goes back to FreeCAD's default.
      '';
    };

    # Escape Hatch Parameters
    pythons = mkOption {
      type = types.listOf types.unspecified;
      default = [ ];
      description = "Python extensions package mappings.";
    };
    makeWrapperFlags = mkOption {
      type = types.listOf types.str;
      default = [ ];
    };

    basePackage = mkOption {
      type = types.package;
      default = import ../packages/freecad.nix { inherit pkgs; };
      defaultText = lib.literalExpression "FreeCAD 26.3 (nixpkgs' package, overridden until nixpkgs ships 26.3)";
      example = lib.literalExpression "pkgs.freecad";
      description = ''
        FreeCAD build to wrap. Must come from nixpkgs' FreeCAD package (it
        needs `customize`); set `pkgs.freecad` to go back to nixpkgs' version.
      '';
    };

    package = mkOption {
      type = types.package;
      readOnly = true;
      description = "The resulting customized FreeCAD package derivation.";
    };
  };

  config = mkIf cfg.enable {
    programs.freecad.package =
      let
        # Filter our availablePlugins map to find which options the user flagged 'true'
        selectedPlugins = lib.filterAttrs (name: _value: cfg.plugins.${name}) availablePlugins;
        enabledPluginPackages = builtins.attrValues selectedPlugins;
      in
      cfg.basePackage.customize {
        name = "freecad-custom";
        inherit (cfg) pythons;
        makeWrapperFlags =
          cfg.makeWrapperFlags
          ++ lib.optionals (!seeding) (applyCfg "user" cfg.userCfg ++ applyCfg "system" cfg.systemCfg);
        userCfg = if seeding then cfgFile "user" cfg.userCfg else null;
        systemCfg = if seeding then cfgFile "system" cfg.systemCfg else null;

        # Merge manual items with programmatically enabled upstream plugin hashes
        modules = enabledPluginPackages;
      };

    # Inject package directly into the standard profile path tracking arrays
    environment.systemPackages = [ cfg.package ];
  };
}
