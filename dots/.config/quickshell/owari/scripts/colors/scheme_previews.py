#!/usr/bin/env python3
"""Print the main colors of every Material scheme as JSON, for the previews in the settings.

Usage: scheme_previews.py <dark|light> <#RRGGBB>
"""
import json
import sys
from importlib import import_module

from materialyoucolor.dynamiccolor.material_dynamic_colors import MaterialDynamicColors
from materialyoucolor.hct import Hct
from materialyoucolor.utils.color_utils import argb_from_rgb

SCHEMES = ["content", "expressive", "fidelity", "fruit-salad", "monochrome", "neutral", "rainbow", "tonal-spot"]
COLORS = ["primary", "secondaryContainer", "tertiary"]

dark = sys.argv[1] == "dark"
rgb = bytes.fromhex(sys.argv[2].lstrip("#"))
source = Hct.from_int(argb_from_rgb(*rgb))

result = {}
for name in SCHEMES:
    class_name = "Scheme" + name.title().replace("-", "")
    module = import_module("materialyoucolor.scheme.scheme_" + name.replace("-", "_"))
    scheme = getattr(module, class_name)(source, dark, 0.0)
    result["scheme-" + name] = [
        "#{:02X}{:02X}{:02X}".format(*getattr(MaterialDynamicColors, color).get_hct(scheme).to_rgba()[:3])
        for color in COLORS
    ]
print(json.dumps(result))
