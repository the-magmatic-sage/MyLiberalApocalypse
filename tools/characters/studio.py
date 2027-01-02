"""Blender side: meshes in, three-point light, pictures out. Needs no graphics card (Cycles on the processor)."""
import bpy, math, os, pathlib, numpy as np
from mathutils import Vector
OUT=pathlib.Path(os.environ.get('RENDERS',pathlib.Path(__file__).resolve().parents[2]/'tmp/renders'))
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def yz(v): v=np.asarray(v,float); return np.stack([v[:,0],-v[:,2],v[:,1]],1)   # game axes to Blender axes
def mesh(name,v,f,mat=None,smooth=True,sub=0,uv=None):
    me=bpy.data.meshes.new(name); me.from_pydata(yz(v).tolist(),[],[list(map(int,a)) for a in f]); me.update()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    if sub: m=o.modifiers.new('Subdivide','SUBSURF'); m.levels=m.render_levels=sub
    if mat: me.materials.append(mat)
    return o
def lin(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]; return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1.,)
def material(name,col,rough=.6,sss=0.,coat=0.,attr=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=lin(col); b.inputs['Roughness'].default_value=rough; b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Scale'].default_value=.02; b.inputs['Coat Weight'].default_value=coat
    if attr:
        n=m.node_tree.nodes.new('ShaderNodeVertexColor'); n.layer_name=attr; m.node_tree.links.new(n.outputs['Color'],b.inputs['Base Color'])
    return m
def light(at,to,e,col,size):
    d=bpy.data.lights.new('L','AREA'); d.energy=e; d.color=col; d.size=size; o=bpy.data.objects.new('L',d); o.location=at
    o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler(); bpy.context.collection.objects.link(o)
def studio(samples=24):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - High Contrast'; s.view_settings.exposure=-.05
    w=s.world or bpy.data.worlds.new('W'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.18,.21,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.1
    light((2.2,-2.8,2.9),(0,0,1.1),95,(1,.95,.88),1.4); light((-2.8,-1.9,1.7),(0,0,1.1),45,(.8,.9,1),2.2); light((.6,2.6,2.6),(0,0,1.3),85,(1,.97,.92),1.); light((-2,2,1.9),(0,0,1.3),45,(.8,.9,1),.8)
def shoot(path,angle,centre,tall,res=(600,800),lens=85):
    """angle in degrees round the figure, 0 is the front. tall: how many metres fit in the picture."""
    s=bpy.context.scene; c=bpy.data.cameras.new('C'); c.lens=lens; c.sensor_fit='VERTICAL'; c.sensor_height=24; o=bpy.data.objects.new('C',c); bpy.context.collection.objects.link(o)
    far=tall*lens/24; a=math.radians(angle); cx,cy,cz=centre[0],-centre[2],centre[1]
    o.location=(cx+math.sin(a)*far,cy-math.cos(a)*far,cz+.05*tall); o.rotation_euler=(Vector((cx,cy,cz))-o.location).to_track_quat('-Z','Y').to_euler()
    s.camera=o; s.render.resolution_x,s.render.resolution_y=res; s.render.filepath=path; s.render.image_settings.file_format='PNG'; bpy.ops.render.render(write_still=True)
def sheet(out,shots,**k):
    from PIL import Image
    ims=[]
    for i,(a,c,t) in enumerate(shots): one=str(OUT/f'_{i}.png'); shoot(one,a,c,t,**k); ims.append(Image.open(one).convert('RGB')); os.remove(one)
    o=Image.new('RGB',(sum(i.width for i in ims),ims[0].height)); x=0
    for i in ims: o.paste(i,(x,0)); x+=i.width
    o.save(out)
