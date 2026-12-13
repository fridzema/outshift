"""Generate Vela or Atlas. Invoke Blender with -- Vela or -- Atlas."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from coachwork import *

name=sys.argv[-1]
assert name in ("Vela","Atlas")
truck=name=="Atlas"
color="e6bd77" if truck else "59b9c9"
materials[E].node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=tuple((int(color[i:i+2],16)/255.)**2.2 for i in [0,2,4])+(1.,)
if truck:
    L,W,D,H,R,B=2.61,1.03,1.605,.81,.40,.481
    deck=[(-L,.274),(-2.51,.366),(-2.32,.427),(-1.64,.456),(-1.24,.473),(-.98,.431),(.605,.447),(.65,.397),(2.55,.406),(L,.346)]
    roof=[(-1.36,.436),(-1.22,.58),(-.90,.92),(-.754,1.026),(-.616,1.083),(-.485,1.092),(.392,1.093),(.492,1.068),(.542,1.01),(.608,.51),(.61,.416)]
    nose_y=.277
    tail_y=.376
else:
    L,W,D,H,R,B=1.98,.88,1.245,.64,.31,.372
    deck=[(-L,.112),(-1.89,.178),(-1.62,.251),(-1.17,.339),(-.922,.353),(.167,.359),(1.392,.409),(1.88,.386),(L,.315)]
    roof=[(-1.18,.295),(-.93,.48),(-.63,.69),(-.477,.778),(-.291,.824),(-.14,.841),(.24,.854),(.776,.846),(1.253,.805),(1.406,.771),(1.51,.693),(1.772,.388),(1.787,.36)]
    nose_y=.123
    tail_y=.345
cy=R-H+.039
bottom=-H+(.268 if truck else .156)
def width(z):
    return W*(.958+.042*exp(-((abs(z)-D)/.54)**2)-.102*(abs(z)/L)**14)
def shoulder(z):return lerp(z,deck)
def arch(z):
    u=abs(abs(z)-D)
    if u<B:return cy+sqrt(B*B-u*u)
    return bottom+.105*(abs(z)/L)**8
zs=[i*L/40 for i in range(-40,41) if abs(abs(i*L/40)-D)>B+.02]
zs+=[s*(D+B*.9999*cos(pi*i/24)) for i in range(25) for s in (-1,1)]
zs+=[s*(D+k*(B+.001)) for s in (-1,1) for k in (-1,1)]
zs=sorted(set(zs+([.646,.649,.65,.651,.68] if truck else [])))
def flank(z,s):
    w=width(z)
    h=shoulder(z)
    b=arch(z)
    f=h+.029*exp(-((abs(z)-D)/.5)**2)
    if truck and z>.65:
        # Open pickup box. Wheel intrusions taper into a corrugated bed.
        box_top=.105+.101*exp(-((z-D)/.42)**6)
        pts=[(0,-.139),(.68,-.139),(.683,box_top),(.796,box_top+.018),(.818,f+.012),(.89,f+.018)]
    else:
        pts=[(0,h),(.42*w,h-.01),(.535*w,h-.023),(.62*w,h-.018),(.69*w,h-.033),(.825*w,f-.014)]
    pts+=[(.88*w,f),(.928*w,f-.019),(.971*w,f-.058),(.999*w,f-.091),(w,f-.113),(.992*w,f-.124),(.999*w,.65*(f-.124)+.35*b),(.987*w,.32*(f-.124)+.68*b),(.97*w,.1*(f-.124)+.9*b),(.971*w,b),(.94*w,b-.02),(.664*w,b-.01)]
    return [(s*x,y,z) for x,y in pts]
for s in (-1,1):
    for panel in ([[z for z in zs if z<=.65],[z for z in zs if z>=.65]] if truck else [zs]):
        lining=[C]*5 if panel[0]==.65 else [E]*5
        grid(lining+[E]*10+[C,I],[flank(z,s) for z in panel],s==1)
    # A glint below the belt line and a pressed-in sill.
    tube(C,[(s*.987*width(z),shoulder(z)-.083,z) for z in [-D+.206,-.624,.078,.602,D-.215]],.009)
    if truck:
        tube(C,[(s*width(z),.218,z) for z in [.721,.994,1.52,2.139,2.422]],.018)
        tube(A,[(s*width(z),.246,z) for z in [.721,.994,1.52,2.139,2.422]],.006)
    else:
        tube(C,[(s*width(z)*.996,-.171,z) for z in [-.76,-.654,.44,.667,.765]],.019)
    if s>0:
        q=.055
        pos=1.296 if truck else 1.492
        tube(C,[(s*width(z),.189+q*sin(a),z) for i in range(19) for a in [2*pi*i/18] for z in [pos+q*cos(a)]],.006)
    for axle in [-D,D]:
        strip=[]
        for i in range(27):
            a=pi*i/26
            z=axle+B*cos(a)
            x=width(z)
            strip.append([(s*(x*p+.015),cy+(B+dr)*sin(a),axle+(B+dr)*cos(a)) for p,dr in [(.91,-.017),(.967,-.014),(1.,.005),(1.,.052 if truck else .023),(.966,.087 if truck else .045)]])
        grid(C,strip,s<0)
        # Recessed arch backs close the sightline across the car.
        liner=[]
        for i in range(29):
            a=pi*i/28
            z=axle+B*cos(a)
            liner.append([(s*.55*W,cy-.103,z),(s*.55*W,cy+B*sin(a),z),(s*.979*width(z),cy+B*sin(a),z)])
        grid(I,liner,s<0)
        grid(I,liner,s>0)
    edge=D-B-.004
    for z in [-edge, .58 if truck else .17, edge]:
        coords=[(.212,z,.999),(.142,z+.004,1.0),(-.166,z,.996),(bottom+.054,z*.944,.98)]
        tube(I,[(s*width(p)*mult,y,p) for y,p,mult in coords],.007)
    for z in ([.324] if truck else [-.082,.625]):
        box(C,(s*width(z),.148,z),(.028,.036,.189))
        tube(A,[(s*(width(z)+.014),.16,z-.078),(s*(width(z)+.023),.161,z+.062)],.011)
    tube(C,[(s*width(z)*.964,bottom+.018,z) for z in [-edge,-.45,.23,edge]],.043)
    tube(I,[(s*.616*width(z),shoulder(z)-.016,z) for z in sorted([-L+.14,-L+.33,-D,-D+.215])],.006)
    if truck:
        tube(A,[(s*1.,-.47,-.973),(s*1.082,-.493,-.87),(s*1.08,-.493,.894),(s*1.,-.467,.964)],.039,8)
        box(C,(s*1.061,-.46,-.234),(.094,.032,1.02))
        for i in range(4):box(I,(s*width(-.937+.048*i),.145,-.937+.048*i),(.026,.109,.029),s*.09)
    # Quarter panels, steep hatch or single-cab rear glass.
    def cabin(z,h):
        w=W*(.895-.154*max(0.,(h-.354)/.65))
        b=(.357+.015*z) if truck else (.258+.048*z)
        return [(s*x,y,z) for x,y in [(0,h),(.58*w,h-.012),(.907*w,h-.031),(.981*w,h-.058),(w,h-.078),(W*.903,b+.043),(W*.913,b),(W*.92,b-.049)]]
    offset=len(slots)
    grid(E,[cabin(*k) for k in roof],s>0)
    for j in range(len(roof)-1):
        paint=3<=j<=(7 if truck else 9)
        top=E if truck and paint else C if paint else G
        wide=(1<=j<7 if truck else 1<=j<9)
        slots[offset+j*7:offset+j*7+7]=[top,top,C if paint and not truck else E,E,G if wide else E,C,E]
    tube(C,[(v[0]+s*.011,v[1],v[2]) for k in roof[1:-1] for v in [cabin(*k)[5]]],.021)
    tube(E,[cabin(*k)[3] for k in roof[1:-1]],.025)
    tube(C,[cabin(*k)[2] for k in roof[3:-3]],.013)
    if truck:
        tube(C,[cabin(.321,1.09)[4],cabin(.37,1.09)[5]],.039)
        box(C,(s*.888,.457,1.597),(.15,.081,1.941))
        for z in [.778,2.409]:
            tube(A,[(s*.899,.491,z-.058),(s*.899,.533,z-.044),(s*.899,.533,z+.044),(s*.899,.491,z+.058)],.012)
    else:
        tube(C,[cabin(.202,.851)[4],cabin(.148,.851)[5]],.052)
        tube(C,[cabin(1.121,.817)[4],cabin(1.18,.817)[5]],.03)
    # Swept mirror pods and bosses
    x=W*1.052
    y=.564 if truck else .426
    z=-.835 if truck else -.6
    tube(C,[(s*W*.848,y-.118,z),(s*x,y-.041,z+.04)],.032)
    grid(C,[[(s*(x+.129*cos(t)*cos(a)),y+(.101 if truck else .064)*sin(t),z+.083*cos(t)*sin(a)) for a in [i*pi/7 for i in range(15)]] for t in [-1.57,-1,-.38,.125,.86,1.22,1.57]],s<0)
    box(A,(s*x,y,z+.065),(.164,.113 if truck else .067,.026),-s*.115)
    # Rear clusters and bumper returns
    if truck:
        box(C,(s*.798,.074,L-.01),(.177,.529,.074))
        tube("Brake",[(s*.803,.291,L+.039),(s*.849,.291,L+.039),(s*.849,-.132,L+.039),(s*.753,-.132,L+.039),(s*.753,.196,L+.039)],.022)
    else:
        tube("Brake",[(s*.224,.169,L+.04),(s*.672,.191,L+.04),(s*.742,.228,L+.018),(s*.776,.295,L-.046)],.031,8)
        tube("Brake",[(s*.448,.098,L+.042),(s*.682,.112,L+.042)],.012)
    box("Left" if s<0 else "Right",(s*(.802 if truck else .633),.014,L+.041),(.099,.032,.021))
    tube(A,[(s*.576,bottom+.08,L-.164),(s*.576,bottom+.08,L+.026)],.047,12)
    tube(I,[(s*.576,bottom+.08,L-.15),(s*.576,bottom+.08,L+.035)],.041,12)
box(I,(0,bottom+.134,0),(W*1.323,.266,L*1.955))
box(E,(0,.003,L-.053),(W*1.696,.6,.107))
box(C,(0,-.314,L-.032),(W*1.761,.154,.144))
box(A,(0,-.214,L+.017),(.472,.127,.022))
for i in range(7):box(I,(-.155+i*.051,-.217,L+.036),(.021,.071,.008))
if truck:
    for i in range(13):
        tube(I,[(.104*(i-6),-.141,.667),(.104*(i-6),-.141,L-.075)],.024)
    tube(C,[(-.894,.397,L-.04),(0,.397,L-.04),(.894,.397,L-.04)],.046)
    for i in [-1,1]:
        tube(C,[(i*.756,.415,.806),(i*.771,1.068,.784),(i*.674,1.137,.755),(0,1.137,.755)],.045,9)
        tube(C,[(i*.757,.438,1.472),(i*.771,1.061,.779)],.046,9)
    box(C,(0,1.177,.725),(1.434,.12,.143))
    for i in range(-5,6):
        box("LED",(i*.125,1.177,.648),(.079,.04,.019))
    for i in range(4):tube(E,[(-.407+i*.27,1.08,-.539),(-.407+i*.27,1.083,.404)],.018)
    badge("ATLAS",0,.125,L+.009,.112)
else:
    box(C,(0,.122,L+.016),(1.286,.206,.038))
    badge("VELA",0,.089,L+.047,.058)
    tube(C,[(-.688,.726,1.421),(-.583,.784,1.511),(0,.81,1.551),(.583,.784,1.511),(.688,.726,1.421)],.044,8)
    box("Brake",(0,.777,1.598),(.431,.022,.021))
    tube(C,[(-.14,.426,1.757),(.367,.465,1.735)],.014)
    tube(C,[(0,.815,1.042),(0,.912,1.156)],.021)
finish("Shell")
# Front clip separated at bumper seam for condition-driven deformation.
floor=bottom+.066
box(E,(0,(floor+nose_y)*.5,-L+.046),(W*1.694,nose_y-floor,.094))
box(C,(0,floor+.012,-L+.019),(W*1.718,.083,.162))
if truck:
    box(I,(0,.02,-L-.02),(1.013,.435,.047))
    for j in range(6):box(C,(0,.185-.066*j,-L-.061),(.999,.031,.038))
    box(A,(0,.036,-L-.08),(.191,.073,.021))
    box(C,(0,-.309,-L+.022),(1.869,.155,.191))
    tube(A,[(-.517,-.316,-L-.119),(-.49,-.442,-L-.119),(.49,-.442,-L-.119),(.517,-.316,-L-.119)],.033)
else:
    box(I,(0,-.178,-L-.01),(.914,.228,.05))
    tube(C,[(-.703,-.281,-L-.041),(-.637,-.304,-L-.06),(-.439,-.31,-L-.073),(0,-.314,-L-.077),(.439,-.31,-L-.073),(.637,-.304,-L-.06),(.703,-.281,-L-.041)],.029)
    tube(A,[(-.067,.057,-L-.059),(0,-.028,-L-.059),(.067,.057,-L-.059)],.013)
    for i in range(4):box(C,(0,-.243+i*.046,-L-.041),(.901,.016,.018))
    box(G,(0,.018,-L-.021),(.966,.087,.038))
    tube(A,[(-.385,.01,-L-.044),(0,-.002,-L-.05),(.385,.01,-L-.044)],.01)
for s in (-1,1):
    if truck:
        box(G,(s*.714,.059,-L-.006),(.397,.302,.084))
        tube("LED",[(s*.556,.187,-L-.07),(s*.88,.187,-L-.07),(s*.88,-.062,-L-.07),(s*.771,-.062,-L-.07)],.019)
        for j in range(3):box("LED",(s*(.591+j*.092),.077,-L-.065),(.042,.064,.021))
        box("LED",(s*.688,-.286,-L-.079),(.197,.037,.021))
    else:
        def bezel(m,r,t):
            tube(m,[(s*(.554+.164*cos(a)),.044+.076*sin(a)+.045*cos(a),-L+t+.031*cos(a)) for a in [i*pi/12 for i in range(25)]],r)
        bezel(C,.044,-.029)
        bezel("LED",.012,-.071)
        box(G,(s*.555,.044,-L-.007),(.321,.131,.044),-s*.189)
        box("LED",(s*.552,.043,-L-.058),(.128,.026,.046),-s*.189)
        tube(C,[(s*.566,-.235,-L-.034),(s*.659,-.233,-L-.033),(s*.716,-.165,-L-.027)],.036)
    box("Left" if s<0 else "Right",(s*W*.758,-.108,-L-.041),(.145,.019,.016))
finish("Fascia")
wheelset(name,D,W-.118,R,R-H,2*L+.06)
