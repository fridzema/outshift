"""Generate editable Kestrel source and its game mesh. See README.md."""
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
def width(z):
    return .895+.063*exp(-((abs(z)-1.36)/.5)**2)-.078*(abs(z)/2.24)**10
def deck(z):
    return lerp(z,[(-2.24,.057),(-2.1,.135),(-1.65,.204),(-1,.245),(0,.247),(.93,.263),(1.72,.282),(2.08,.296),(2.24,.235)])
def lip(z):
    u=abs(abs(z)-1.36)
    return -.263+sqrt(.397**2-u*u) if u<.397 else -.422+.045*(abs(z)/2.24)**6
stations=sorted(set([i*.04 for i in range(-56,57) if abs(abs(i*.04)-1.36)>.415]+[s*(1.36+.3969*cos(i*pi/26)) for i in range(27) for s in (-1,1)]+[s*(1.36+t*.401) for s in (-1,1) for t in (-1,1)]))
for s in (-1,1):
    rows=[]
    for z in stations:
        w=width(z); h=deck(z); b=lip(z)
        crown=h+.047*exp(-((abs(z)-1.36)/.45)**2)
        pts=[(0,h),(.45*w,h-.01),(.65*w,h-.024),(.71*w,h-.019),(.805*w,crown-.009),(.881*w,crown),(.94*w,crown-.025),(.985*w,crown-.065),(w,crown-.105),(.993*w,.6*(crown-.105)+.4*b),(.976*w,b+.045),(.988*w,b+.022),(.99*w,b),(.965*w,b-.004),(.67*w,b-.005)]
        rows.append([(s*x,y,z) for x,y in pts])
    grid([E]*13+[I],rows,flip=s==1)
    for axle in [-1.36,1.36]:
        arc=[(s*width(axle+.397*cos(a))*.988,-.259+.397*sin(a),axle+.397*cos(a)) for a in [i*pi/32 for i in range(33)]]
        tube(C,arc,.012)
    # Bespoke curved side skirts and recessed door perimeter.
    tube(C,[(s*.91,-.414,-.989),(s*.9,-.441,-.78),(s*.902,-.444,.68),(s*.91,-.378,.963)],.047,8)
    tube(I,[(s*width(z)*mult,y,z) for y,z,mult in [(.178,-.813,1.),(.105,-.86,1.),(-.311,-.84,.981),(-.365,-.78,.98),(-.365,.51,.98),(-.23,.65,.986),(.106,.725,1.),(.209,.723,1.)]],.008)
    box(C,(s*.917,.128,.456),(.03,.036,.212),s*.08)
    box(A,(s*.933,.133,.45),(.01,.012,.145),s*.08)
    # Hood power bulges, inset heat extractors and fender side vents.
    tube(C,[(s*width(z)*.678,deck(z)-.019,z) for z in [-2.08,-1.65,-1.2,-.89]],.005)
    for j in range(5):
        z=-1.52+j*.051
        box(C,(s*(.42+.009*j),deck(z)-.006,z),(.158,.021,.029),s*.16)
    for j in range(3):
        box(I,(s*width(-.81+j*.044),.015,-.81+j*.044),(.018,.158,.024))
    tube(C,[(s*.795,.25,-.68),(s*.939,.319,-.632)],.028)
    # Rounded mirror pod
    grid(E,[[(s*(.967+.115*cos(t)*cos(a)),.347+.058*sin(t),-.636+.087*cos(t)*sin(a)) for a in [i*pi/9 for i in range(19)]] for t in [-1.56,-1,-.4,.15,.65,1.22,1.56]],s<0)
    box(G,(s*.966,.347,-.568),(.152,.065,.016),-s*.12)
# Inner tub, visible through real arch cutouts.
box(I,(0,-.189,0),(1.246,.41,4.34))
# Curved windscreen, side glazing and roof rail. Paired custom sections allow
# the belt line to taper independently of the greenhouse.
roof=[(-1.07,.244),(-1.,.285),(-.82,.398),(-.55,.568),(-.373,.663),(-.26,.711),(-.13,.737),(.07,.752),(.31,.758),(.52,.749),(.705,.722),(.833,.688),(1.05,.59),(1.43,.414),(1.76,.29),(1.87,.267)]
for s in [-1,1]:
    def cabin(z,h):
        w=.735-.10*(h-.26)/.5
        b=.194+.033*(z+1)
        return [(s*x,y,z) for x,y in [(0,h),(.73*w,h-.012),(.938*w,h-.033),(w,h-.047),(w+.023,h-.07),(.823,b+.024),(.835,b),(.843,b-.043)]]
    for j in range(len(roof)-1):
        z=roof[j][0]
        top=E if -.373<=z<.833 else G
        grid([top,top,E,E,G if -.82<=z<1.05 else E,C,E],[cabin(*k) for k in roof[j:j+2]],s>0)
    tube(C,[cabin(z,h)[5] for z,h in roof[2:13]],.013)
    tube(E,[cabin(z,h)[3] for z,h in roof[1:-1]],.021,8)
    tube(C,[cabin(.52,.749)[4],cabin(.52,.749)[5]],.038)
    tube(E,[cabin(1.05,.59)[4],cabin(1.05,.59)[5]],.041)
    tube(C,[cabin(z,h)[2] for z,h in roof[4:12]],.009)
    # Inset rear LED blades and diffuser.
    for j in range(2):
        tube('Brake',[(s*.143,.12-.055*j,2.266),(s*.571,.12-.055*j,2.266),(s*.81,.162-.059*j,2.262)],.014)
    box('Left' if s<0 else 'Right',(s*.764,.021,2.262),(.126,.021,.018))
    box(C,(s*.61,-.323,2.205),(.351,.127,.148))
    for x in [.536,.676]:
        tube(A,[(s*x,-.308,2.19),(s*x,-.308,2.305)],.057,16)
        tube(I,[(s*x,-.308,2.17),(s*x,-.308,2.30)],.048,16)
    for j in range(4):box(I,(s*(.1+.095*j),-.403,2.178),(.017,.113,.191))
box(E,(0,-.075,2.194),(1.612,.6,.095))
box(C,(0,.095,2.237),(1.64,.177,.04))
box(C,(0,-.157,2.237),(.551,.158,.04))
box(A,(0,-.157,2.26),(.434,.108,.016))
for j in range(7):box(C,(-.157+.052*j,-.157,2.271),(.026,.061,.008))
for s in [-1,1]:box(C,(s*.62,.327,2.03),(.042,.112,.12))
tube(C,[(-.91,.427,2.077),(-.725,.389,2.042),(0,.38,2.018),(.725,.389,2.042),(.91,.427,2.077)],.036,8)
finish('Shell')

# Nose module remains separately addressable for collision deformation.
box(E,(0,-.171,-2.195),(1.589,.431,.091))
box(I,(0,-.185,-2.245),(.874,.245,.044))
for j in range(6):box(C,(0,-.298+j*.042,-2.271),(.848,.014,.017))
for s in [-1,1]:
    box(I,(s*.667,-.201,-2.245),(.301,.172,.037))
    for j in range(3):box(C,(s*.667,-.25+j*.048,-2.27),(.263,.015,.029))
    # Swept housing and stacked running lamps.
    box(G,(s*.61,.013,-2.242),(.405,.11,.057))
    tube('LED',[(s*.408,.034,-2.281),(s*.721,.037,-2.281),(s*.817,.058,-2.258),(s*.869,.1,-2.131)],.014)
    for j in range(3):
        box('LED',(s*(.588+.065*j),-.009,-2.275),(.038,.037,.023))
    tube('LED',[(s*.8,-.071,-2.267),(s*.813,-.205,-2.253),(s*.77,-.259,-2.275)],.011)
    tube(C,[(0,-.398,-2.276),(s*.694,-.398,-2.276),(s*.86,-.388,-2.19),(s*.907,-.364,-1.91)],.038)
    tube(A,[(0,-.031,-2.256),(s*.057,.007,-2.256)],.009)
finish('Fascia')

# Lathed tire, drilled brake disc, stepped rim and ten swept spokes.
def lathe(m,profile,steps=40):
    grid(m,[[(x,r*cos(a),r*sin(a)) for r,x in profile] for a in [k*2*pi/steps for k in range(steps+1)]],True)
profile=[(.234,-.125),(.296,-.126),(.319,-.117),(.33,-.093)]
for x in [-.062,0,.062]:profile.extend([(.33,x-.005),(.325,x),(.33,x+.005)])
profile.extend([(.33,.093),(.319,.117),(.296,.126),(.234,.125)])
lathe('Rubber',profile)
lathe(C,[(.234,.123),(.232,-.123),(.001,-.123)])
lathe(W,[(.211,.117),(.217,.13),(.23,.13),(.239,.124),(.241,.105)])
lathe(C,[(.001,.051),(.202,.05),(.201,.025)])
lathe(A,[(.111,.069),(.18,.069),(.188,.062)])
lathe(W,[(.001,.104),(.058,.109),(.066,.099)])
for j in range(10):
    a=j*pi/5
    def spoke(x,r,t):return (x,r*cos(a+t),r*sin(a+t))
    for k in [-1,1]:
        tube(W,[spoke(.098,.033,.0),spoke(.098,.12,k*.04),spoke(.122,.221,.112+k*.093)],.011,5)
    for i in range(3):tube(I,[spoke(.069,.157,i*.19),spoke(.074,.157,i*.19)],.005,5)
for j in range(5):
    a=j*2*pi/5
    tube(I,[spoke(.1,.041,0),spoke(.113,.041,0)],.008)
wheel=finish('WheelTemplate',(.827,-.27,1.36))
bpy.context.view_layer.update()
assert {o.name for o in bpy.context.scene.objects} == {"Shell","Fascia","WheelTemplate"}
for obj in bpy.context.scene.objects:
    assert obj.data.uv_layers.active and not obj.data.validate(verbose=True), obj.name
    assert len(obj.data.polygons) < 20000, obj.name
assert 4.4 < bpy.data.objects["Shell"].dimensions.y < 4.75
assert .62 < wheel.dimensions.z < .75
# Instance all four wheels in the editable scene only.
bpy.ops.export_scene.gltf(filepath=str(HERE.parent.parent/'assets/vehicles/kestrel.glb'),export_yup=True,export_tangents=True,export_cameras=False)
for s in [-1,1]:
    for z in [-1.36,1.36]:
        if z>0 and s==1:continue
        obj=wheel.copy()
        bpy.context.collection.objects.link(obj)
        obj.location=(s*.827,-z,-.27)
        if s<0:obj.rotation_euler.z=pi
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'Kestrel.blend'),compress=True)
