"""Blender 4.3.2 • WASD Engine authoring tools, see README for invocation."""
import sys,os,math
from pathlib import Path
sys.path.insert(0,os.environ["WASD_BLENDER"])
import wasd_model as w
from wasd_model import bpy,Vector
out=Path(os.environ.get("OUTPUT","art")).resolve()
out.mkdir(parents=True,exist_ok=True)
palette=dict(coal="181c23",ink="090f19",steel="55616a",lead="384553",chalk="d7d2bb",khaki="87775a",
    canvas="444731",cloth="303537",strap="635336",copper="b55625",brass="e7a14a",gold="ff9a19",lamp="ffd28c",
    glass="85d9ff",skin="849182",sinew="541e31",rot="343037",ivory="e3ca9c",ember="ff3615",venom="ccff37",
    pine="233e40",snow="d1e4ea",wood="795644",brick="89453a",cement="818284",stone="a79783",marine="275165")
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    w.reset()
    global mats,parts
    mats={};parts=[]
    for k,c in palette.items():
        m=w.flat("#"+c,.37 if k in ("steel","lead","brass") else .73,.64 if k in ("steel","lead","brass") else .03,name=k)
        if k in ("gold","lamp","glass","venom","ember"):
            s=m.node_tree.nodes.get('Principled BSDF')
            s.inputs['Emission Color'].default_value=s.inputs['Base Color'].default_value
            s.inputs['Emission Strength'].default_value=2.2
        mats[k]=m
def B(c,p,d,b=.008,r=(0,0,0)):
    parts.append(w.box('bevel',d,p,r,bevel=b,segments=2 if b>.01 else 1,mat=mats[c]))
def E(c,p,d,r=(0,0,0),n=14):
    parts.append(w.sphere('pad',d,p,r,sides=n,mat=mats[c]))
def T(c,pts,rs,n=10):
    parts.append(w.tube('spine',pts,rs,sides=n,mat=mats[c]))
def C(c,p,a,h,r=(0,0,0),top=None,n=16):
    parts.append(w.cylinder('ferrule',a,h,p,r,r2=top,sides=n,mat=mats[c]))
def weld(name,p=(0,0,0),parent=None):
    ob=w.part(w.join(name,parts),p,parent)
    parts.clear()
    return ob
def save(name):
    if parts:weld(name.title())
    sc=bpy.context.scene
    bpy.context.view_layer.update()
    print('FOUNDRY',name,sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in sc.objects if o.type=='MESH'),flush=True)
    if os.getenv("BLENDS"):
        bpy.ops.wm.save_as_mainfile(filepath=str(Path(os.getenv("BLENDS"))/(name+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_animation_mode='ACTIVE_ACTIONS',export_anim_single_armature=False,export_frame_range=True,export_yup=True)
def gun(x,y,z,k):
    # The same grip space drives the first-person model and the shoulder weapon.
    def box(c,pos,size,b=.005,r=(0,0,0)):
        a,d,h=pos;B(c,(x+a,y+d,z+h),size,b,r)
    def barrel(c,d,h,r,l):
        C(c,(x,y+d,z+h),r,l,(90,0,0))
    paint=['khaki','marine','lead','copper','steel'][k]
    length=[.37,.27,.54,.42,.13][k]
    heavy=k==3
    box('coal',(0,.017,-.068),(.044,.067,.135),.01,(14,0,0))
    box('ink',(0,-.076,0),(.074,.247,.095))
    box(paint,(0,-.072,.022),(.08,.26,.061))
    box('steel',(0,-.042,.057),(.064,.30,.013))
    for j in range(19):box('ink',(0,.098-j*.016,.068),(.075,.008,.01),.001)
    for i in [-1,1]:
        box('lead',(i*.041,-.06,.02),(.008,.137,.03))
        box('coal',(i*.047,-.044,.022),(.005,.086,.013))
        for t in range(3):box('gold' if t==0 else 'brass',(i*.048,.028,.008+t*.012),(.007,.026,.004),.001)
    if k==4:
        box('coal',(0,.053,.08),(.072,.03,.021))
        for i in [-1,1]:box('gold',(i*.023,.069,.081),(.007,.005,.006))
        box('gold',(0,-.193,.079),(.009,.013,.013))
        barrel('lead',-.244,.017,.024,.114)
        return
    barrel('steel',.161,0,.029,.245)
    box('coal',(0,.254,-.017),(.067,.177,.103),.014)
    box(paint,(0,.244,.029),(.081,.191,.049),.011)
    box('ink',(0,.343,-.032),(.078,.038,.16))
    box('lead',(0,-.127,-.117),(.063,.086,.159),.009,(-10,0,0))
    box('ink',(0,-.15,-.202),(.068,.086,.059),.005,(-21,0,0))
    if heavy:barrel('coal',-.138,-.115,.10,.118)
    barrel('steel',-.2-length*.53,.01,.024,length+.18)
    barrel('ink',-.255-length,.01,.034,.127)
    box(paint,(0,-.193-length/2,.01),(.075,length,.094))
    for j in range(int(length/.024)):
        box('coal',(0,-.207-j*.024,.061),(.085,.012,.014),.001)
        for i in [-1,1]:box('ink',(.038*i,-.207-j*.024,.028),(.006,.014,.024),.002,(15,0,0))
    box('coal',(0,-.03,.083),(.092,.123,.032))
    if k==2:
        barrel('coal',-.06,.142,.054,.299)
        barrel('steel',.075,.142,.062,.047)
        barrel('glass',.099,.142,.047,.003)
        C('coal',(x,y-.024,z+.201),.025,.036)
    else:
        for i in [-1,1]:
            box('ink',(i*.05,-.015,.145),(.014,.071,.11))
            box('steel',(i*.044,-.015,.198),(.018,.071,.037),.004,(0,-i*34,0))
            box('gold',(i*.033,.036,.091),(.009,.005,.006))
        box('lead',(0,-.015,.21),(.086,.071,.016))
        box('ink',(0,-.015,.211),(.082,.074,.009))
        C('steel',(x-.066,y-.015,z+.131),.026,.028,(0,90,0))
        box('coal',(0,-.2-length,.096),(.021,.022,.064))
        box('gold',(0,-.2-length,.129),(.01,.012,.011))
def grip(p,zombie,s):
    x,y,z=p
    E('skin' if zombie else 'cloth',p,(.051,.078,.057))
    for j in range(4):
        off=(j-1.5)*.026
        if zombie:
            T('skin',[(x+off,y-.02,z),(x+off*1.35,y-.111,z+.036),(x+off*1.5,y-.162,z+.007)],[.016,.014,.01])
            T('ivory',[(x+off*1.5,y-.16,z+.009),(x+off*1.55,y-.195,z-.047)],[.014,0])
        else:
            T('coal',[(x+s*.031,y+off,z+.026),(x+s*.035,y+off,z-.036),(x-s*.032,y+off,z-.039)],[.014,.015,.013])
    T('skin' if zombie else 'coal',[(x-s*.025,y+.019,z),(x-s*.064,y-.041,z+.024),(x-s*.043,y-.088,z+.021)],[.023,.019,.012])
def kit(zombie,k):
    reset()
    if not zombie:
        gun(0,0,0,k)
        main=weld("Receiver")
        w.empty("Muzzle",(0,-[.69,.59,.86,.74,.3][k],.01),main)
    for s in [-1,1]:
        p=(s*.21,-.12 if s<0 else -.05,.01 if s<0 else -.06) if zombie else ((-.015,0,-.073) if s<0 else (.031,-.28 if k!=4 else -.052,-.05))
        x,y,z=p
        wrist=(x+s*.028,y+.118,z-.043)
        fore=(s*(.33 if zombie else .214),.335,-.29)
        T('skin' if zombie else 'cloth',[p,wrist,tuple(Vector(wrist).lerp(Vector(fore),.48)),fore],[.045,.051,.081,.099],14)
        if not zombie:
            a=Vector(wrist);d=Vector(fore)
            T('coal',[a,a.lerp(d,.24)],[.063,.073])
            T('khaki',[a.lerp(d,.21),a.lerp(d,.27)],[.074,.076])
            for j in range(4):
                t=.39+j*.115;T('cloth',[a.lerp(d,t),a.lerp(d,t+.036),a.lerp(d,t+.094)],[.078,.087+j*.004,.08+j*.003])
        else:
            for j in range(4):
                t=j*.044
                T('sinew',[Vector(wrist)+Vector((.039,.021,.032)),Vector(wrist).lerp(Vector(fore),t+.39)+Vector((.024*math.cos(j),0,.085)),Vector(wrist).lerp(Vector(fore),t+.71)+Vector((.032,0,.082))],[.005,.011,.002])
            for j in range(3):
                q=Vector(wrist).lerp(Vector(fore),.22+j*.21)
                T('rot',[q, q+Vector((s*.049,.013,.12+j*.027))],[.043,0])
                E('ember',q+Vector((0,.03,.072)),(.013,.029,.018))
        grip(p,zombie,s)
        weld('Support' if s==1 else 'Trigger',wrist)
    save('talons' if zombie else 'kit'+str(k))
def regalia(host,zombie):
    # Unique equipment silhouette on each of the four operator variants.
    for k in range(4):
        if not zombie:
            gun(-.097,-.32,1.388,k)
            weld("Weapon"+str(k),(-.097,-.32,1.388),host)
        for i in [-1,1]:
            if zombie:
                if k==0:
                    for j in range(4):
                        T("sinew",[(i*.109,.073,1.459-j*.058),(i*(.18+j*.069),.153,1.819-j*.108)],[.051,.004])
                        E("ember",(i*(.16+j*.05),.13,1.697-j*.088),(.018,.014,.024))
                elif k==1:
                    T("rot",[(i*.105,-.197,1.75),(i*.168,-.054,1.912),(i*.202,.075,2.117)],[.056,.036,0])
                    T("skin",[(i*.095,-.205,1.704),(i*.18,-.045,1.766),(i*.26,.087,1.72)],[.032,.023,0])
                elif k==2:
                    for j in range(6):
                        a=.19*j+.07
                        T("sinew",[(i*.104,.074,1.479),(i*.512*math.sin(a),.091,1.363+.716*math.cos(a))],[.035,.014])
                        E("ember",(i*.512*math.sin(a),.091,1.363+.716*math.cos(a)),(.027,.027,.049))
                else:
                    for j in range(3):
                        E("rot",(i*(.27-j*.052),.01,1.496+j*.063),(.153,.212,.123),(0,i*22,0))
                        T("ivory",[(i*.267,.07*j,1.467),(i*(.55-j*.111),.159,1.581+j*.176)],[.076,0])
                    B("steel",(i*.146,-.144,1.308),(.167,.112,.273),.038,(0,i*27,i*24))
            else:
                if k==0:
                    C("coal",(i*.059,-.247,1.864),.044,.106,(90,0,0))
                    C("lead",(i*.059,-.301,1.864),.042,.016,(90,0,0))
                    C("ink",(i*.059,-.311,1.864),.03,.01,(90,0,0))
                    C("glass",(i*.059,-.316,1.873),.012,.003,(90,0,0))
                    T("coal",[(i*.177,.05,1.388),(i*.234,-.201,1.364),(i*.201,-.244,1.153)],.015)
                elif k==1:
                    T("marine",[(i*.18,.017,1.48),(i*.124,-.183,1.527),(0,-.246,1.513)],.071)
                    B("coal",(i*.146,.195,1.624),(.063,.075,.306))
                    C("glass",(i*.148,.195,1.734),.049,.039)
                elif k==2:
                    for j in range(8):
                        x=i*(.118+j*.036)
                        T("canvas" if j%2 else "strap",[(i*.076,.039,1.774),(x,-.06,1.474),(x*.9,-.146,1.397-.05*math.cos(j*2.7))],[.058,.044,.023],6)
                    T("khaki",[(i*.194,.056,1.517),(i*.162,-.171,1.508),(0,-.234,1.529)],.062)
                else:
                    for j in range(3):
                        B("lead",(i*(.27+.019*j),0,1.535-j*.055),(.203,.31,.093),.034,(0,i*(20+j*4),0))
                    B("copper",(i*.199,-.159,1.535),(.084,.097,.083))
                    B("coal",(i*.113,-.196,1.427),(.165,.083,.176),.031)
                    for j in range(4):C("brass",(i*(.058+j*.038),-.249,1.411),.016,.11)
        weld("Loadout"+str(k),(0,0,1.016),host)
def actor(zombie):
    reset()
    root=w.empty("Pelvis",(0,0,.93))
    E('rot' if zombie else 'cloth',(0,0,.928),(.19,.132,.163))
    B('coal',(0,0,.986),(.399,.293,.074),.036)
    B('steel',(0,-.151,.99),(.103,.027,.063))
    weld('Belt',(0,0,.93),root)
    jacket='rot' if zombie else 'cloth'
    E(jacket,(0,0,1.249),(.247,.154,.343),n=20)
    E(jacket,(0,-.011,1.421),(.29,.156,.141))
    C('skin' if zombie else 'coal',(0,-.027,1.54),.089,.192)
    if zombie:
        for j in range(6):
            for i in [-1,1]:
                a=.20-abs(j-2)*.018
                T('skin',[(i*.013,-.156,1.448-j*.048),(i*a*.66,-.139,1.43-j*.048),(i*a,-.072,1.387-j*.048)],[.014,.022,.012])
                T('sinew',[(0,-.162,1.422-j*.048),(i*a,-.081,1.363-j*.048)],[.012,.025])
                T('rot',[(i*.14,.087,1.478-j*.045),(i*(.18+.04*math.sin(j)),.36,1.77-j*.09)],[.059,0])
        for j in range(6):E('ember' if j%2 else 'sinew',(.02*math.sin(j*3),-.168,1.43-j*.041),(.02,.012,.031))
    else:
        B('canvas',(0,-.013,1.279),(.451,.372,.433),.065)
        B('khaki',(0,-.192,1.336),(.31,.053,.217),.029)
        B('coal',(0,-.22,1.385),(.2,.013,.061))
        for i in [-1,1]:
            T('strap',[(i*.148,-.197,1.298),(i*.168,-.16,1.491),(i*.139,0,1.547),(i*.145,.135,1.407)],.047)
            B('coal',(i*.171,-.19,1.434),(.087,.043,.041))
            B('steel',(i*.171,-.212,1.434),(.042,.012,.022))
            B('strap',(i*.218,.018,1.064),(.082,.172,.181),.022)
        for j in range(4):
            x=(j-1.5)*.093
            B('strap',(x,-.212,1.18),(.084,.102,.189),.01)
            B('khaki',(x,-.256,1.224),(.089,.035,.086))
            B('coal',(x,-.277,1.194),(.022,.012,.071))
        for j in range(3):B('gold',((j-1)*.031,-.228,1.385),(.016,.006,.036),.001,(0,-21,0))
        B('canvas',(0,.184,1.297),(.359,.186,.399),.049)
        B('strap',(0,.283,1.241),(.274,.05,.22))
        T('coal',[(-.121,.192,1.415),(-.143,.211,1.794)],.007)
    torso=weld('Spine',(0,0,1.016),root)
    y=-.182 if zombie else -.055
    E('skin' if zombie else 'coal',(0,y,1.705),(.127,.14,.163),n=20)
    if zombie:
        E('rot',(0,y-.111,1.625),(.084,.072,.089))
        for i in [-1,1]:
            E('skin',(i*.066,y-.092,1.679),(.054,.064,.043))
            E('rot',(i*.049,y-.128,1.733),(.065,.025,.039),(0,i*-22,0))
            E('ember',(i*.049,y-.149,1.729),(.028,.012,.013),(0,i*-19,0))
            T('skin',[(i*.084,y-.094,1.66),(i*.063,y-.121,1.566),(0,y-.147,1.543)],[.029,.025,.018])
            for j in range(4):
                x=i*(.009+j*.017)
                T('ivory',[(x,y-.17,1.66),(x,y-.183,1.637-j*.004)],[.009,0])
                T('ivory',[(x,y-.166,1.565),(x,y-.181,1.593+j*.004)],[.008,0])
            T('sinew',[(i*.085,y-.082,1.791),(i*.066,y-.027,1.836),(i*.094,y+.084,1.792)],.014)
    else:
        E('canvas',(0,y+.021,1.793),(.156,.18,.112),n=22)
        B('coal',(0,y-.105,1.791),(.291,.143,.038),.017)
        B('lead',(0,y-.143,1.843),(.091,.059,.089),.01)
        B('steel',(0,y-.174,1.854),(.046,.016,.047))
        B('ink',(0,y-.123,1.724),(.253,.105,.106),.038)
        for i in [-1,1]:
            B('brass',(i*.056,y-.176,1.727),(.103,.029,.056),.013,(0,i*-9,i*9))
            B('gold',(i*.055,y-.191,1.74),(.069,.008,.008),.002,(0,i*-9,i*9))
            B('khaki',(i*.144,y,1.706),(.059,.122,.14),.026)
            C('coal',(i*.078,y-.15,1.625),.052,.091,(90,0,i*27))
            C('steel',(i*.102,y-.196,1.625),.041,.014,(90,0,i*27))
            C('ink',(i*.106,y-.204,1.625),.031,.014,(90,0,i*27))
        E('lead',(0,y-.126,1.64),(.067,.071,.069))
        C('coal',(0,y-.193,1.641),.043,.038,(90,0,0))
        for j in range(4):B('steel',(0,y-.215,1.616+j*.014),(.055,.007,.006))
    head=weld('Head',(0,y,1.554),torso)
    joints=[]
    for s in [-1,1]:
        x=s*.112
        T(jacket,[(x,0,.935),(x,-.012,.747),(x,-.039,.516)],[.109,.115,.076],14)
        T('coal',[(x,-.02,.739),(x,-.024,.699)],.115)
        B('canvas' if not zombie else 'sinew',(x*1.87,-.014,.706),(.054,.142,.168),.022)
        thigh=weld('ThighL' if s>0 else 'ThighR',(x,0,.93),root)
        T(jacket,[(x,-.039,.513),(x,.016,.353),(x,.025,.142)],[.078,.092,.063],14)
        E('skin' if zombie else 'coal',(x,-.09,.508),(.091,.068,.111))
        B('rot' if zombie else 'khaki',(x,-.132,.509),(.133,.067,.144),.03)
        B('coal',(x,-.045,.086),(.156,.302,.13),.04)
        B('ink',(x,-.046,.031),(.164,.31,.053),.019)
        C('coal',(x,.013,.185),.092,.157,top=.083)
        for j in range(4):B('strap',(x,-.072,.137+j*.026),(.103,.021,.015),.004,(0,(-1)**j*9,0))
        calf=weld('ShinL' if s>0 else 'ShinR',(x,-.039,.511),thigh)
        arm=(s*.265,0,1.434)
        elbow=(s*.332,-.243,1.312) if zombie else (s*.291,-.113,1.183)
        fist=(s*.223,-.571,1.327+s*.089) if zombie else ((-.102,-.326,1.316) if s<0 else (-.039,-.594,1.345))
        T(jacket,[arm,(s*.304,-.049,1.334),elbow],[.092,.098,.064],14)
        E('skin' if zombie else 'canvas',arm,(.111,.131,.119))
        if not zombie:
            B('khaki',(s*.358,0,1.417),(.044,.157,.129),.021)
            B('copper',(s*.38,0,1.421),(.009,.112,.049))
        else:
            for j in range(3):T('sinew',[arm,(s*(.41+j*.077),.146-j*.092,1.82-j*.125)],[.071,0])
        fore='skin' if zombie else 'cloth'
        T(fore,[elbow,tuple(Vector(elbow).lerp(Vector(fist),.39)),fist],[.073,.08,.048],14)
        u=Vector(elbow);v=Vector(fist)
        if not zombie:
            for j in range(3):
                t=.23+j*.122
                T("cloth",[u.lerp(v,t),u.lerp(v,t+.052),u.lerp(v,t+.094)],[.081,.089,.073])
            T('coal',[u.lerp(v,.64),u.lerp(v,.81)],[.072,.066])
            T('strap',[u.lerp(v,.67),u.lerp(v,.739)],[.074,.071])
            E('coal',elbow,(.089,.099,.085))
        else:
            for j in range(3):
                q=u.lerp(v,j*.18+.18)
                T("rot",[q,q+Vector((s*.106,.061,.092))],[.038,0])
        grip(fist,zombie,s)
        shoulder=weld('ArmL' if s>0 else 'ArmR',arm,torso)
        joints.append((s,thigh,calf,shoulder))
    regalia(torso,zombie)
    # Author a single synchronized GLB stride. Runtime layers aim and attack at these pivots.
    sc=bpy.context.scene
    sc.frame_start=1;sc.frame_end=25;sc.render.fps=30
    for f in range(1,26,2):
        a=(f-1)*math.pi/12
        root.location.z=.923+.023*math.cos(2*a)
        root.keyframe_insert('location',frame=f)
        def rotate(ob,pitch,roll,yaw):
            ob.rotation_euler=(pitch,roll,yaw);ob.keyframe_insert('rotation_euler',frame=f)
        rotate(torso,.18 if zombie else .055,.042*math.sin(a),.092*math.sin(a))
        rotate(head,-.12 if zombie else -.033,.01,-.065*math.sin(a))
        for s,leg,calf,arm in joints:
            q=s*math.sin(a);lift=max(0,s*math.cos(a))
            rotate(leg,-.52*q-.22*lift,0,0)
            rotate(calf,.08+.82*lift,0,0)
            rotate(arm,(.34 if zombie else .052)*q,.014*q,.02*q)
    sc.frame_set(1)
    save('hollow' if zombie else 'vanguard')
if __name__=='__main__':
    actor(False);actor(True)
    for k in range(5):kit(False,k)
    kit(True,0)
