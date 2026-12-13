"""Shared metric mesh, wheel, validation and export tools for the Greyhaven fleet."""
from pathlib import Path
from math import cos,sin,pi,exp,sqrt
import bpy
from mathutils import Vector

HERE=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
# Design coordinates in Godot metres, nose at -Z; convert once on mesh creation.
materials={}
def material(name,hex_color,metal=0.,rough=.35,emission=0.):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    c=tuple((int(hex_color[i:i+2],16)/255.)**2.2 for i in [0,2,4])+(1.,)
    m.diffuse_color=c
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    if emission:
        p.inputs['Emission Color'].default_value=c
        p.inputs['Emission Strength'].default_value=emission
    materials[name]=m
material('Enamel','ff5022',.46,.21)
material('Glazing','1d3448',.52,.11)
material('Carbon','181c22',.24,.39)
material('Intake','0b1014',.03,.58)
material('Alloy','bbc3cc',.72,.23)
material('Wheel','b3bfc9',.71,.23)
material('Rubber','17191f',0,.74)
material('Brake','ff1533',.1,.24,2)
material('LED','ceefff',.1,.18,4)
material('Left','ffa129',.1,.21,.3)
material('Right','ffa129',.1,.21,.3)
material('Caliper','f1bd45',.22,.3)
E,G,C,I,A,W='Enamel','Glazing','Carbon','Intake','Alloy','Wheel'
verts=[]; faces=[]; slots=[]; smooth=[]
def point(p):
    verts.append((p[0],-p[2],p[1]))
    return len(verts)-1
def face(m,indices,soft=True):
    faces.append(indices); slots.append(m); smooth.append(soft)
def grid(m,rows,flip=False,soft=True):
    old=None
    for row in rows:
        new=[point(p) for p in row]
        if old:
            for j in range(len(new)-1):
                f=[old[j],old[j+1],new[j+1],new[j]]
                face(m if isinstance(m,str) else m[j],f[::-1] if flip else f,soft)
        old=new
def finish(name,loc=(0,0,0)):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=(loc[0],-loc[2],loc[1])
    keys=list(dict.fromkeys(slots))
    for k in keys:mesh.materials.append(materials[k])
    mesh.update()
    uv=mesh.uv_layers.new(name='Planar')
    for f,m,soft in zip(mesh.polygons,slots,smooth):
        f.use_smooth=soft
        f.material_index=keys.index(m)
        axis=max(range(3),key=lambda j:abs(f.normal[j]))
        for li in f.loop_indices:
            p=mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv=(.5+.2*p[(axis+1)%3],.5+.2*p[(axis+2)%3])
    print(name,len(mesh.polygons),'polygons')
    verts.clear(); faces.clear(); slots.clear(); smooth.clear()
    return obj

def tube(m,path,r,n=6):
    pts=list(map(Vector,path))
    rings=[]
    for j,p in enumerate(pts):
        d=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
        if j==0: u=d.orthogonal()
        v=d.cross(u).normalized()
        u=v.cross(d).normalized()
        rings.append([p+r*(u*cos(i*2*pi/n)+v*sin(i*2*pi/n)) for i in range(n+1)])
    grid(m,rings)
def box(m,p,size,angle=0):
    x,y,z=p; w,h,d=[q*.5 for q in size]
    ids=[point((x+a*cos(angle)+c*sin(angle),y+b,z+c*cos(angle)-a*sin(angle))) for c in (-d,d) for b in (-h,h) for a in (-w,w)]
    for q in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]:
        face(m,[ids[k] for k in q],False)
def lerp(z,keys):
    for (a,x),(b,y) in zip(keys,keys[1:]):
        if z<=b:return x+(y-x)*(z-a)/(b-a)
    return keys[-1][1]

def badge(text,x,y,z,size):
    # Stamped model names in the sheet metal. Segment coordinates are local.
    glyph={
        "A":[[(0,0),(.5,1),(1,0)],[(.26,.45),(.74,.45)]],
        "T":[[(0,1),(1,1)],[(.5,1),(.5,0)]],
        "L":[[(0,1),(0,0),(1,0)]],
        "S":[[(1,1),(.17,1),(0,.86),(0,.63),(.15,.5),(.85,.5),(1,.35),(1,.15),(.85,0),(0,0)]],
        "V":[[(0,1),(.5,0),(1,1)]],
        "E":[[(1,1),(0,1),(0,0),(1,0)],[(0,.49),(.75,.49)]],
        "R":[[(0,0),(0,1),(.82,1),(1,.8),(1,.65),(.83,.5),(0,.5)],[(.45,.5),(1,0)]],
        "3":[[(0,1),(.85,1),(1,.85),(.6,.5),(1,.4),(1,.15),(.8,0),(0,0)]],
        "2":[[(0,1),(.85,1),(1,.8),(0,0),(1,0)]],
        "0":[[(0,0),(0,1),(1,1),(1,0),(0,0)]]
    }
    for i,letter in enumerate(text):
        for stroke in glyph[letter]:
            tube(A,[(x+size*(1.55*(i-(len(text)-1)*.5)+(u-.5)*.8), y+size*(v-.5), z) for u,v in stroke],size*.075,5)

def wheelset(name,half_axle,track,radius,center,length):
    # Split the rotor and fixed caliper so steering doesn't spin the caliper.
    truck=name=="Atlas"
    coupe=name=="Kestrel"
    scale=radius/.33
    rim=.235 if coupe else (.214 if truck else .219)
    pos=(track,center,half_axle)
    def lathe(m,profile,steps=36):
        grid(m,[[(x,r*cos(a),r*sin(a)) for r,x in profile] for a in [k*2*pi/steps for k in range(steps+1)]],True)
    profile=[(rim,-.113),(.285,-.119),(.32,-.115),(.33,-.084)]
    for x in [-.052,0,.052]:profile.extend([(.33,x-.005),(.325,x),(.33,x+.005)])
    profile.extend([(.33,.084),(.32,.115),(.285,.119),(rim,.113)])
    lathe('Rubber',profile)
    lathe(C,[(rim,.112),(rim,-.116),(.002,-.116)])
    lathe(W,[(rim-.024,.112),(rim-.018,.12),(rim-.006,.12),(rim+.004,.113),(rim+.006,.098)])
    lathe(W,[(.001,.115),(.054,.115),(.064,.102)])
    if truck:
        for i in range(32):
            a=2*pi*i/32
            for sign in (-1,1):
                grid("Rubber",[[(sign*x,r*cos(t),r*sin(t)) for x,r in [(.046,.326),(.071,.335),(.1,.334),(.116,.317),(.119,.289)]] for t in (a,a+.112)],sign<0)
    count=10 if coupe else (6 if truck else 5)
    for j in range(count):
        a=j*2*pi/count
        def spoke(x,r,t):return (x,r*cos(a+t),r*sin(a+t))
        if coupe:
            for k in [-1,1]:
                tube(W,[spoke(.098,.033,.0),spoke(.098,.12,k*.04),spoke(.112,.221,.112+k*.093)],.011,5)
        else:
            for k in [-1,1]:
                tube(W,[spoke(.098,.035,.01*k),spoke(.111,.11,k*.13),spoke(.106,rim-.005,k*(.117 if truck else .239))],.02 if truck else .015,5)
            if truck:tube(W,[spoke(.108,.047,.0),spoke(.117,.18,0.)],.018)
    for j in range(6 if truck else 5):
        a=j*2*pi/(6 if truck else 5)
        tube(C,[spoke(.11,.041,0),spoke(.118,.041,0)],.008)
    wheel=finish("WheelTemplate",pos)
    lathe(A,[(.001,.049),(.176,.049),(.182,.043),(.182,.028)],28)
    disc=finish("DiscTemplate",pos)
    grid("Caliper",[[(x,r*cos(a),r*sin(a)) for x,r in [(.028,.135),(.048,.131),(.065,.142),(.067,.186),(.053,.197),(.016,.197),(.016,.136),(.028,.135)]] for a in [1.12+.1*i for i in range(9)]])
    clamp=finish("ClampTemplate",pos)
    for obj in [wheel,disc,clamp]:
        for v in obj.data.vertices:v.co*=scale
        obj.data.update()
    bpy.context.view_layer.update()
    assert {o.name for o in bpy.context.scene.objects}=={"Shell","Fascia","WheelTemplate","DiscTemplate","ClampTemplate"}
    for obj in bpy.context.scene.objects:
        assert obj.data.uv_layers.active and not obj.data.validate(verbose=True),obj.name
        assert len(obj.data.polygons)<16700,obj.name
    assert abs(bpy.data.objects["Shell"].dimensions.y-length)<.15
    assert abs(wheel.dimensions.z-2*radius)<.025
    target=HERE.parent.parent/'assets/vehicles'/(name.lower()+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(target),export_yup=True,export_tangents=True,export_cameras=False)
    for s in [-1,1]:
        for z in [-half_axle,half_axle]:
            if z>0 and s==1:continue
            for source in [wheel,disc,clamp]:
                obj=source.copy()
                bpy.context.collection.objects.link(obj)
                obj.location=(s*track,-z,center)
                if s<0:obj.rotation_euler.z=pi
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/(name+'.blend')),compress=True)
