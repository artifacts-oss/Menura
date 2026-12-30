#!/usr/bin/env python3
"""Prints the notes of the newest <release> of the metainfo as Markdown, in English."""

import pathlib
import sys
import xml.etree.ElementTree as ET

LANG = "{http://www.w3.org/XML/1998/namespace}lang"
METAINFO = pathlib.Path(__file__).parent.parent / "data/mx.artifacts.Menura.metainfo.xml"


def text(node):
    return " ".join("".join(node.itertext()).split())


def notes(release):
    blocks = []
    for node in release.findall("description/*"):
        if LANG in node.attrib:
            continue
        if node.tag in ("ul", "ol"):
            mark = "-" if node.tag == "ul" else "1."
            blocks.append("\n".join(f"{mark} {text(li)}" for li in node.findall("li") if LANG not in li.attrib))
        else:
            blocks.append(text(node))
    return "\n\n".join(blocks)


release = ET.parse(METAINFO).find("releases/release")
result = notes(release) if release is not None else ""
if not result:
    sys.exit("release-notes: the first <release> of the metainfo has no description")
print(result)
