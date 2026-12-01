# `nix flake check` test for cfg.nix: renders every value type and compares
# with the XML FreeCAD itself writes, then has xmllint parse it.
{ pkgs }:
let
  inherit (import ./cfg.nix { inherit (pkgs) lib; }) toCfg uint;

  got = toCfg {
    BaseApp = {
      Preferences = {
        Units = {
          UserSchema = 5;
          Decimals = 3;
        };
        General.LockToolBars = true;
        TreeView.PreSelection = false;
        Mod.Draft = {
          gridSpacing = ''6"'';
          textheight = 203.2;
          ClonePrefix = "";
          color = uint 4059297279;
        };
        Expression = { };
      };
      MainWindow.Toolbars."Individual Views" = false;
    };
    Plugins.parts_library = { };
  };

  expected = ''
    <?xml version="1.0" encoding="UTF-8" standalone="no" ?>
    <FCParameters>
      <FCParamGroup Name="Root">
        <FCParamGroup Name="BaseApp">
          <FCParamGroup Name="MainWindow">
            <FCParamGroup Name="Toolbars">
              <FCBool Name="Individual Views" Value="0"/>
            </FCParamGroup>
          </FCParamGroup>
          <FCParamGroup Name="Preferences">
            <FCParamGroup Name="Expression"/>
            <FCParamGroup Name="General">
              <FCBool Name="LockToolBars" Value="1"/>
            </FCParamGroup>
            <FCParamGroup Name="Mod">
              <FCParamGroup Name="Draft">
                <FCText Name="ClonePrefix"/>
                <FCUInt Name="color" Value="4059297279"/>
                <FCText Name="gridSpacing">6"</FCText>
                <FCFloat Name="textheight" Value="203.2"/>
              </FCParamGroup>
            </FCParamGroup>
            <FCParamGroup Name="TreeView">
              <FCBool Name="PreSelection" Value="0"/>
            </FCParamGroup>
            <FCParamGroup Name="Units">
              <FCInt Name="Decimals" Value="3"/>
              <FCInt Name="UserSchema" Value="5"/>
            </FCParamGroup>
          </FCParamGroup>
        </FCParamGroup>
        <FCParamGroup Name="Plugins">
          <FCParamGroup Name="parts_library"/>
        </FCParamGroup>
      </FCParamGroup>
    </FCParameters>
  '';
in
pkgs.runCommand "freecad-cfg-test"
  {
    nativeBuildInputs = [ pkgs.libxml2 ];
    passAsFile = [
      "got"
      "expected"
    ];
    inherit got expected;
  }
  ''
    diff -u "$expectedPath" "$gotPath"
    xmllint --noout "$gotPath"
    touch "$out"
  ''
