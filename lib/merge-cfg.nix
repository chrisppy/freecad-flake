# Launch-time merge for cfgMode = "merge": writes every value of a rendered
# .cfg into the user's copy and keeps everything else in it.
{ pkgs }:
pkgs.writeScript "freecad-merge-cfg" ''
  #!${pkgs.python3.interpreter}
  """Merge one FreeCAD parameter file into another.

  Usage: merge-cfg.py SRC DST

  Every value in SRC is written into DST at the same group path, replacing any
  value of the same name there. Groups and values that exist only in DST are
  kept. If DST is missing or can't be parsed, SRC is copied over it (a broken
  DST is kept as DST.bak).
  """

  import os
  import shutil
  import sys
  import xml.etree.ElementTree as ET


  def merge(src_group, dst_group):
      for item in src_group:
          name = item.get("Name")
          match = next(
              (c for c in dst_group if c.get("Name") == name and (c.tag == "FCParamGroup") == (item.tag == "FCParamGroup")),
              None,
          )
          if item.tag == "FCParamGroup":
              if match is None:
                  match = ET.SubElement(dst_group, "FCParamGroup", Name=name)
              merge(item, match)
          else:
              if match is not None:
                  dst_group.remove(match)
              dst_group.append(item)


  def copy(src, dst):
      shutil.copyfile(src, dst)
      os.chmod(dst, 0o644)


  def main(src, dst):
      os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
      if not os.path.exists(dst):
          copy(src, dst)
          return
      try:
          dst_tree = ET.parse(dst)
      except ET.ParseError:
          os.replace(dst, dst + ".bak")
          copy(src, dst)
          return
      merge(ET.parse(src).getroot(), dst_tree.getroot())
      ET.indent(dst_tree, space="  ")
      tmp = dst + ".tmp"
      dst_tree.write(tmp, encoding="UTF-8", xml_declaration=True)
      os.replace(tmp, dst)


  if __name__ == "__main__":
      main(sys.argv[1], sys.argv[2])
''
