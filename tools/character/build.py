import sys; sys.path.insert(0, "/tmp/character-build")
import common, bpy, json
from bl_ext.user_default.mpfb.services.humanservice import HumanService

cfg = json.load(open(sys.argv[sys.argv.index("--")+1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
info = HumanService._create_default_human_info_dict()
info.update(cfg["info"])
info["phenotype"].update(cfg.get("phenotype", {}))
settings = HumanService.get_default_deserialization_settings()
settings["subdiv_levels"] = 0
settings["override_skin_model"] = "PRESET"
body = HumanService.deserialize_from_dict(info, settings)
bpy.ops.wm.save_as_mainfile(filepath=cfg["out"])
print("OBJECTS:", [(o.name, o.type, len(o.data.polygons) if o.type == 'MESH' else 0) for o in bpy.data.objects])
