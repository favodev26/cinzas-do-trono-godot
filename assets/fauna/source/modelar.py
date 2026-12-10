"""Generate the valley fauna in glTF coordinates (metres, Y up, nose toward -Z)."""
from pathlib import Path
import json
import math
import struct

OUT = Path(__file__).resolve().parent.parent
TAU = math.tau


def normal(a, b, c):
    u = [y-x for x,y in zip(a,b)]
    v = [y-x for x,y in zip(a,c)]
    n = [u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0]]
    length = math.sqrt(sum(x*x for x in n)) or 1
    return tuple(x/length for x in n)


class Animal:
    def __init__(self, name):
        self.name = name
        self.doc = dict(asset={"version":"2.0"}, scene=0, scenes=[{"nodes":[0]}],
                        nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], animations=[])
        self.data = bytearray()
        self.node(name, parent=None)

    def node(self, name, location=(0,0,0), parent=0):
        nodes = self.doc["nodes"]
        idx = len(nodes)
        nodes.append(dict(name=name, translation=list(location)))
        if parent is not None:
            nodes[parent].setdefault("children",[]).append(idx)
        return idx

    def accessor(self, values, kind):
        dim = {"SCALAR":1,"VEC3":3,"VEC4":4}[kind]
        start = len(self.data)
        for val in values:
            self.data.extend(struct.pack("<"+"f"*dim,*val))
        views = self.doc["bufferViews"]
        views.append(dict(buffer=0, byteOffset=start, byteLength=len(self.data)-start))
        acc = dict(bufferView=len(views)-1, componentType=5126, count=len(values), type=kind)
        if kind != "VEC4":
            acc.update(min=[min(v[i] for v in values) for i in range(dim)],
                       max=[max(v[i] for v in values) for i in range(dim)])
        self.doc["accessors"].append(acc)
        return len(self.doc["accessors"])-1

    def color(self, rgb):
        materials = self.doc["materials"]
        for i,m in enumerate(materials):
            if m["name"]==rgb: return i
        srgb = [int(rgb[k:k+2],16)/255 for k in (0,2,4)]
        linear = [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in srgb]
        materials.append(dict(name=rgb,doubleSided=True,pbrMetallicRoughness={
            "baseColorFactor":[*linear,1],"metallicFactor":0,"roughnessFactor":.85}))
        return len(materials)-1

    def face_mesh(self, joint, verts, faces, rgb, tones=None):
        pos, norms, colors = [], [], []
        for face in faces:
            for i in range(1,len(face)-1):
                tri = [verts[k] for k in (face[0],face[i],face[i+1])]
                pos.extend(tri)
                norms.extend([normal(*tri)]*3)
                if tones:
                    colors.extend(tones[k] for k in (face[0],face[i],face[i+1]))
        meshes = self.doc["meshes"]
        node = self.doc["nodes"][joint]
        if "mesh" not in node:
            node["mesh"]=len(meshes)
            meshes.append({"name":node["name"],"primitives":[]})
        attributes={"POSITION":self.accessor(pos,"VEC3"),"NORMAL":self.accessor(norms,"VEC3")}
        if colors:
            attributes["COLOR_0"]=self.accessor(colors,"VEC3")
        meshes[node["mesh"]]["primitives"].append(dict(material=self.color(rgb),attributes=attributes))

    def fur(self, joint, center, radii, rgb, tilt=0):
        # Ellipsoids with staggered rings and closed caps.
        verts, faces, tones = [], [], []
        n = 8
        for j in range(5):
            t = math.pi*(j+.24)/4.48
            for i in range(n):
                a = TAU*(i+.24*(j%2))/n
                x,y,z = radii[0]*math.sin(t)*math.cos(a),radii[1]*math.cos(t),radii[2]*math.sin(t)*math.sin(a)
                verts.append((center[0]+x,center[1]+y*math.cos(tilt)-z*math.sin(tilt),center[2]+z*math.cos(tilt)+y*math.sin(tilt)))
                light=.80+.13*math.cos(t)+.035*math.sin(3*a+j)
                if joint==1 and abs(x)<radii[0]*.62 and y>0:
                    light-=.12
                tones.append((light,light*.985,light*.95))
        for row in range(4):
            for k in range(n):
                a,b = row*n+k,row*n+(k+1)%n
                faces.extend([(a,b,a+n),(b,b+n,a+n)])
        faces.extend([tuple(reversed(range(n))),tuple(range(4*n,5*n))])
        self.face_mesh(joint,verts,faces,rgb,tones)

    def animation(self, name, duration, joints):
        times = self.accessor([(duration*i/8,) for i in range(9)],"SCALAR")
        samplers,channels = [],[]
        for joint,axis,base,amp,phase in joints:
            quats=[]
            for i in range(9):
                angle=base+amp*math.sin(TAU*i/8+phase)
                q=[0,0,0,math.cos(angle/2)]
                q[axis]=math.sin(angle/2)
                quats.append(q)
            channels.append(dict(sampler=len(samplers),target=dict(node=joint,path="rotation")))
            samplers.append(dict(input=times,output=self.accessor(quats,"VEC4"),interpolation="LINEAR"))
        self.doc["animations"].append(dict(name=name,samplers=samplers,channels=channels))

    def save(self):
        self.doc["buffers"]=[dict(byteLength=len(self.data))]
        data=json.dumps(self.doc,separators=(",",":")).encode()
        data+=b" "*(-len(data)%4)
        self.data.extend(b"\0"*(-len(self.data)%4))
        chunks=struct.pack("<I4s",len(data),b"JSON")+data+struct.pack("<I4s",len(self.data),b"BIN\0")+self.data
        (OUT/(self.name+".glb")).write_bytes(struct.pack("<4sII",b"glTF",2,len(chunks)+12)+chunks)


def mammal(name, coat, fox):
    a=Animal(name)
    cream, dark = "e9d7ad","332b2b"
    hip=.43 if fox else .225
    trunk=a.node("Dorso",(0,hip,0))
    length=.45 if fox else .28
    a.fur(trunk,(0,.025,0),(.17 if fox else .14,.19 if fox else .17,length),coat,-.05)
    a.fur(trunk,(0,.015,-length*.67),(.147,.163,.17),cream,-.28)
    head=a.node("Cabeca",(0,.16,-length*.82),trunk)
    a.fur(head,(0,.032,-.068),(.146 if fox else .104,.138 if fox else .107,.173 if fox else .121),coat)
    a.fur(head,(0,-.012,-(.205 if fox else .145)),(.087 if fox else .071,.068,.128 if fox else .070),cream,.10)
    a.fur(head,(0,.004,-(.308 if fox else .202)),(.044,.032,.032),dark)
    ears=[]
    for sign in [-1,1]:
        a.fur(head,(sign*(.113 if fox else .084),.062,-(.145 if fox else .116)),(.027,.029,.034),dark)
        a.fur(head,(sign*(.133 if fox else .101),.069,-(.155 if fox else .124)),(.008,.009,.009),"eadcaf")
        ear=a.node("Orelha"+str(sign),(sign*(.085 if fox else .057),.105,-.03),head)
        ears.append(ear)
        h=.18 if fox else .26
        w=.065 if fox else .042
        verts=[(-w,0,-.024),(w,0,-.024),(sign*.042,h,.032),(0,.037,.057)]
        a.face_mesh(ear,verts,[(0,2,1),(0,3,2),(1,2,3),(0,1,3)],coat)
        a.face_mesh(ear,[(-w*.62,.02,-.027),(sign*.032,h*.81,.010),(w*.62,.02,-.027)],[(0,1,2)],"835858")
    tail=a.node("Cauda",(0,.026,length*.74),trunk)
    if fox:
        a.fur(tail,(0,-.072,.229),(.104,.112,.302),coat,.29)
        a.fur(tail,(0,-.102,.448),(.072,.078,.150),cream,-.10)
    else:
        a.fur(tail,(0,.018,.057),(.071,.076,.074),cream)
    gait=[]
    for fore in [True,False]:
        for sign in [-1,1]:
            leg=a.node("Pata"+str(fore)+str(sign),(sign*(.105 if fox else .081),-.04,-length*.56 if fore else length*.58),trunk)
            stride=0 if (fore==(sign>0)) else math.pi
            if not fox:stride=0 if fore else math.pi*.77
            thigh=.17 if fox else .083
            a.fur(leg,(0,-thigh*.51,.012),(.055 if fore else .083,thigh*.83,.066 if fore else .103),coat)
            shin=a.node("Tornozelo"+str(fore)+str(sign),(0,-thigh,.021),leg)
            rest=hip-thigh-.04
            a.fur(shin,(0,-rest*.43,0),(.035,rest*.59,.041),dark if fox else coat)
            a.fur(shin,(0,-rest+.025,-.040),(.044,.028,.076 if fox or fore else .096),dark if fox else cream)
            gait.extend([(leg,0,0,.47,stride),(shin,0,.07,.24,stride+1.1)])
    a.animation("Passeio",.57 if fox else .49,gait+[(head,0,0,.058,.7),(tail,1,0,.32,0)]+[(e,0,.06,.08,.5) for e in ears])
    a.animation("Repouso",2.8,[(head,0,.08,.15,0),(tail,1,0,.16,1.2)]+[(e,2,0,.10,k*1.8) for k,e in enumerate(ears)])
    a.save()


def butterfly(name,paint):
    a=Animal(name)
    a.fur(0,(0,0,0),(.014,.016,.069),"49392f")
    beats=[]
    for sign in [-1,1]:
        wing=a.node("Asa"+str(sign),(sign*.008,0,0))
        for outline in [[(0,-.042),(.085,-.112),(.160,-.10),(.143,-.024),(.073,.015),(0,.027)],
                        [(0,.005),(.103,-.005),(.119,.038),(.06,.091),(.017,.062)]]:
            verts=[(sign*x,0,z) for x,z in outline]
            a.face_mesh(wing,verts,[tuple(range(len(verts)))],"39332f")
            cx=sum(x for x,z in outline)/len(outline)
            cz=sum(z for x,z in outline)/len(outline)
            inner=[(sign*(cx+(x-cx)*.79),.001,cz+(z-cz)*.78) for x,z in outline]
            a.face_mesh(wing,inner,[tuple(range(len(inner)))],paint)
        for x,z in [(.118,-.075),(.091,-.058),(.071,.048)]:
            a.face_mesh(wing,[(sign*(x+dx),.002,z+dz) for dx,dz in [(-.009,0),(0,-.010),(.010,0),(0,.011)]],[(0,1,2,3)],"fff1bc")
        beats.append((wing,2,sign*.45,sign*.74,0))
    a.animation("Passeio",.24,beats)
    a.save()


for name,coat,fox in [("raposa_ruiva","ba6437",True),("raposa_cinzenta","898174",True),
                      ("lebre_dourada","b3946f",False),("lebre_parda","8e8578",False)]:
    mammal(name,coat,fox)
butterfly("borboleta_ambar","edaa45")
butterfly("borboleta_azul","5cb8c5")
