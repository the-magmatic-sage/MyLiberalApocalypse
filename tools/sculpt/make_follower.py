"""Makes the Follower's game files: python3 tools/sculpt/make_follower.py
Writes one light mesh, a colour texture with the eyes marked by half alpha, and a normal map.
Needs: pip install numpy scipy scikit-image xatlas fast-simplification trimesh pillow"""
import pathlib, sys, tempfile
import numpy as np, trimesh
from PIL import Image
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import chars, sdf

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/models"
TRIANGLES, TEXTURE = 1400, 512
make, bounds, _, _, step = chars.C["follower_d"]
with tempfile.TemporaryDirectory() as tmp:
    path = f"{tmp}/follower.glb"
    sdf.bake(make(), *bounds, TRIANGLES, TEXTURE, path, step=step)
    mesh = next(iter(trimesh.load(path).geometry.values()))
look = mesh.visual.material
glow = np.asarray(look.emissiveTexture.convert("L")) > 60
colour = np.dstack([np.asarray(look.baseColorTexture.convert("RGB")), np.where(glow, 128, 255).astype(np.uint8)])
Image.fromarray(colour, "RGBA").save(OUT / "follower_colour.png", optimize=True)
look.normalTexture.convert("RGB").save(OUT / "follower_normal.png", optimize=True)
plain = trimesh.visual.TextureVisuals(uv=mesh.visual.uv, material=trimesh.visual.material.PBRMaterial())
trimesh.Trimesh(mesh.vertices, mesh.faces, vertex_normals=mesh.vertex_normals, visual=plain, process=False).export(OUT / "follower.glb")
