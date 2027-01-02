"""Exports assets/weapons/drax.glb: the rifle Drax Industries' contractors carry,
named by item id, baked the same way as the melee weapons (export_models.py).

    /tmp/bpyvenv/bin/python tools/weapons/export_drax.py
"""

import os

import export_models
import models
import drax

if __name__ == "__main__":
    export_models.OUT = os.path.join(export_models.ROOT, "assets", "weapons", "drax.glb")
    export_models.SIZE = {"drax_carbine": 1024}
    models.ORDER = drax.ORDER
    models.build = drax.build
    export_models.main()
