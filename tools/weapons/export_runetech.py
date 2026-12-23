"""Exports assets/weapons/runetech.glb: one mesh per thing RuneTech sells,
named by item id, baked the same way as the melee weapons (export_models.py).

    /tmp/bpyvenv/bin/python tools/weapons/export_runetech.py
"""

import os

import export_models
import models
import runetech

if __name__ == "__main__":
    export_models.OUT = os.path.join(export_models.ROOT, "assets", "weapons", "runetech.glb")
    export_models.SIZE = {"rune_shotgun": 1024, "rune_smg": 1024, "plate_vest": 1024, "padded_vest": 1024}
    models.ORDER = runetech.ORDER
    models.build = runetech.build
    export_models.main()
