import sys; sys.path.insert(0, "/tmp/character-build")
import common, bpy
for z in sys.argv[sys.argv.index("--")+1:]:
    print(z, bpy.ops.mpfb.load_pack(filepath=z))
