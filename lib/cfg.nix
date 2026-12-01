# Writes FreeCAD parameter files (user.cfg, system.cfg) from Nix attrsets.
#
#   attrset          -> <FCParamGroup>
#   true / false     -> <FCBool>
#   integer          -> <FCInt>
#   float            -> <FCFloat>
#   string           -> <FCText>
#   uint n           -> <FCUInt>  (colors are packed RGBA, e.g. 4059297279)
#
# The top-level attrset is FreeCAD's "Root" group, so paths read like the
# parameter editor: { BaseApp.Preferences.Units.Decimals = 3; }.
{ lib }:
let
  inherit (builtins)
    isAttrs
    isBool
    isFloat
    isInt
    isString
    toJSON
    ;

  uintType = "freecad-uint";
  isUint = v: isAttrs v && v._type or null == uintType;

  # Names go in attributes; text only needs &, < and > escaped, so values like
  # 6" stay readable.
  escName = lib.escapeXML;
  escText = builtins.replaceStrings [ "&" "<" ">" ] [ "&amp;" "&lt;" "&gt;" ];

  value =
    indent: name: v:
    let
      n = escName name;
      leaf = tag: val: ''${indent}<${tag} Name="${n}" Value="${val}"/>'';
    in
    if isUint v then
      leaf "FCUInt" (toString v.value)
    else if isBool v then
      leaf "FCBool" (if v then "1" else "0")
    else if isInt v then
      leaf "FCInt" (toString v)
    else if isFloat v then
      leaf "FCFloat" (toJSON v)
    else if isString v then
      if v == "" then
        ''${indent}<FCText Name="${n}"/>''
      else
        ''${indent}<FCText Name="${n}">${escText v}</FCText>''
    else if isAttrs v then
      group indent name v
    else
      throw "freecad-flake: ${name} has a value FreeCAD can't store (${builtins.typeOf v})";

  group =
    indent: name: attrs:
    if attrs == { } then
      ''${indent}<FCParamGroup Name="${escName name}"/>''
    else
      lib.concatStringsSep "\n" (
        [ ''${indent}<FCParamGroup Name="${escName name}">'' ]
        ++ lib.mapAttrsToList (value "${indent}  ") attrs
        ++ [ "${indent}</FCParamGroup>" ]
      );
in
{
  # Mark an integer as unsigned (FCUInt); FreeCAD stores colors this way.
  uint = v: {
    _type = uintType;
    value = v;
  };

  # Render an attrset as the text of a FreeCAD parameter file.
  toCfg = root: ''
    <?xml version="1.0" encoding="UTF-8" standalone="no" ?>
    <FCParameters>
    ${group "  " "Root" root}
    </FCParameters>
  '';
}
