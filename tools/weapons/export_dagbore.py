"""Exports assets/weapons/dagbore.glb: the tools Dagbore's outlet sells, one
mesh each, named by item id and baked like the other melee weapons
(export_models.py).

    /tmp/bpyvenv/bin/python tools/weapons/export_dagbore.py
"""

import os

import export_models  # First: it puts render.py on the path.
import dagbore
import models

if __name__ == "__main__":
    export_models.OUT = os.path.join(export_models.ROOT, "assets", "weapons", "dagbore.glb")
    export_models.SIZE = {}
    models.ORDER = dagbore.ORDER
    models.build = dagbore.build
    export_models.main()
