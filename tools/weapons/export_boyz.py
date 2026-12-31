"""Exports assets/weapons/boyz.glb: one mesh per gun Jakob's Boyz have made,
named by item id, baked the same way as the melee weapons (export_models.py).

    /tmp/bpyvenv/bin/python tools/weapons/export_boyz.py
"""

import os

import export_models
import models
import boyz

if __name__ == "__main__":
    export_models.OUT = os.path.join(export_models.ROOT, "assets", "weapons", "boyz.glb")
    export_models.SIZE = {"slam_gun": 1024, "rattler": 1024, "final_notice": 1024, "rivets": 256}
    models.ORDER = boyz.ORDER
    models.build = boyz.build
    export_models.main()
