import bpy, math, mathutils, random, json, os
from mathutils import Vector as V, Matrix
from math import sin,cos,pi,tau,atan2,sqrt
from pathlib import Path
base=Path(__file__).resolve().parent
out=base
r=random.Random(1478); U=r.uniform; choose=r.choice
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='NONE'
scene.render.fps=30
scene.frame_end=90
T=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def ry(a):return Matrix.Rotation(a,3,'Y')
def rz(a):return Matrix.Rotation(a,3,'Z')
def rx(a):return Matrix.Rotation(a,3,'X')
def norm(c):
 return tuple((q/255)**2.2 for q in bytes.fromhex(c))+(1,)
def shade(c,k):
 return ''.join('%02X'%max(0,min(255,round(v*k))) for v in bytes.fromhex(c))
def group(name):
 if name not in bpy.data.collections:
  c=bpy.data.collections.new(name);scene.collection.children.link(c)
 return bpy.data.collections[name]
mat=bpy.data.materials.new("Lagoon • hand painted vertex pigments")
mat.use_nodes=True
node=mat.node_tree.nodes.new("ShaderNodeVertexColor")
node.layer_name="Pigment"
node.location=(-310,180)
pr=mat.node_tree.nodes.get("Principled BSDF")
mat.node_tree.links.new(node.outputs[0],pr.inputs['Base Color'])
pr.inputs['Roughness'].default_value=.79
lib={};catalog={};locations=[];animals=[];colliders=[]
class Shape:
 def __init__(self):self.verts=[];self.faces=[];self.colors=[]
 def v(self,p):
  self.verts.append(V(p));return len(self.verts)-1
 def face(self,pts,c):
  for j in range(1,len(pts)-1):
   self.faces.append((pts[0],pts[j],pts[j+1]));self.colors.append(c)
 def join(self,a,b,c,reverse=False):
  for i in range(len(a)):
   j=(i+1)%len(a)
   ids=[a[i],a[j],b[j],b[i]]
   self.face(ids[::-1] if reverse else ids,c(i) if callable(c) else c)
 def tube(self,points,rr,cs,n=7):
  pts=[V(i) for i in points];last=None;u=None
  for j,p in enumerate(pts):
   e=(pts[min(len(pts)-1,j+1)]-pts[max(j-1,0)]).normalized()
   if u is None:u=V((0,1,0)) if abs(e.y)<.96 else V((1,0,0))
   v=e.cross(u).normalized();u=v.cross(e).normalized()
   q=rr[j] if type(rr)==list else rr
   col=cs[j] if type(cs)==list else cs
   ring=[self.v(p+(u*cos(tau*i/n)+v*sin(tau*i/n))*q) for i in range(n)]
   if last:self.join(last,ring,col)
   else:self.face(ring[::-1],col)
   last=ring
  self.face(last,col)
 def bulb(self,o,sz,c,n=9,k=6,rot=None,rough=0):
  rows=[]
  for i in range(k+1):
   u=pi*(i/k-.5); row=[]
   for j in range(n):
    a=tau*j/n
    d=V((max(.024,cos(u))*cos(a)*sz[0],sin(u)*sz[1],max(.024,cos(u))*sin(a)*sz[2]))
    if rough:d*=U(1-rough,1+rough)
    row.append(self.v(V(o)+(rot@d if rot else d)))
   if rows:self.join(rows[-1],row,c(i) if callable(c) else c,True)
   rows.append(row)
 def fin(self,points,c,thick=.036):
  p=[V(i) for i in points]; diff=(p[1]-p[0]).cross(p[2]-p[0]).normalized()*thick
  q=sum(p,V())/len(p)
  rim=[self.v(j) for j in p]
  for side in (1,-1):
   center=self.v(q+side*diff)
   for i in range(len(p)):
    ids=[center,rim[i-1],rim[i]]
    self.face(ids if side==1 else ids[::-1],c)
 def block(self,p,sz,c,rot=None):
  rings=[]
  for side in [-1,1]:
   row=[]
   for x,z in [(-1,-1),(-1,1),(1,1),(1,-1)]:
    v=V((x*sz[0]/2,side*sz[1]/2,z*sz[2]/2))
    row.append(self.v(V(p)+(rot@v if rot else v)))
   rings.append(row)
  self.face(rings[0][::-1],c);self.face(rings[1],c);self.join(rings[0],rings[1],c)
 def lathe(self,layers,n,c,flute=0):
  seq=[]
  for i,(y,rad) in enumerate(layers):
   ring=[]
   for j in range(n):
    a=tau*j/n;d=rad*(1-flute*(j%2))
    ring.append(self.v((d*cos(a),y,d*sin(a))))
   if seq:self.join(seq[-1],ring,c[i%len(c)] if isinstance(c,list) else c,True)
   else:self.face(ring,c if isinstance(c,str) else c[0])
   seq.append(ring)
  self.face(seq[-1][::-1],c if isinstance(c,str) else c[-1])
 def save(self,name):
  m=bpy.data.meshes.new(name)
  m.from_pydata([T@v for v in self.verts],[],self.faces)
  m.update()
  layer=m.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER')
  indices={};colors=[];faces=[]
  for p,c in zip(m.polygons,self.colors):
   if c not in indices:indices[c]=len(colors)+1;colors.append(c)
   for j in p.loop_indices:layer.data[j].color=norm(c)
   faces.extend([i+1 for i in p.vertices]+[indices[c]])
  m.materials.append(mat)
  m.uv_layers.new(name='Atlas UV')
  for loop in m.loops:
   v=self.verts[loop.vertex_index]
   m.uv_layers[0].data[loop.index].uv=(v.x*.23+v.z*.12,v.y*.21+v.z*.08)
  lib[name]=m
  catalog[name]={'v':[round(q,4) for v in m.vertices for q in (T.transposed()@v.co)],'c':colors,'f':faces}
def put(name,pos,scale=1,yaw=0,tilt=0,cat="Reef",export=True):
 o=bpy.data.objects.new(name,lib[name]);group(cat).objects.link(o)
 s=(scale,)*3 if isinstance(scale,(float,int)) else scale
 o.scale=(s[0],s[2],s[1]);o.location=T@V(pos)
 o.rotation_euler=(T@ry(yaw)@rz(tilt)@T.transposed()).to_euler()
 if export:locations.append([name,*[round(k,4) for k in (*pos,*s,yaw,tilt)]])
 return o
def unit(v):return tuple(round(n,4) for n in v)
# Hard corals with dichotomous branch topology
for typ,pal in enumerate([['942D49','DF4F51','FF8465','FFD6A0'],['763058','BA4387','F886AC','FFD6DB'],['A3481B','F19726','FFBF44','FFFCAA']]):
 m=Shape()
 def sprout(p,d,h,radius,depth):
  tip=V(p)+d*h
  mid=V(p)+d*h*.5+V((U(-.09,.09),.02,U(-.09,.09)))
  m.tube((p,mid,tip),[radius,radius*.77,radius*.61],pal[depth],5)
  if depth==3:
   m.bulb(tip,(radius*.71,)*3,pal[-1],5,3);return
  for j in [-1,1]:
   q=(d+V((j*U(.37,.89),.07,U(-.46,.46)))).normalized()
   sprout(tip,q,h*U(.61,.82),radius*.69,depth+1)
 for i in range(5):sprout((i*.22-.45,.01,0),V((i*.44-.9,1,U(-.5,.5))).normalized(),U(.76,1.29),.136,0)
 m.save('Fan'+str(typ))
for typ in range(3):
 m=Shape()
 for i in range(7):
  a=i*2.4; s=U(.64,1.19)
  x,z=.74*cos(a),.69*sin(a)
  color=['E79C4A','DE7053','C38BBF'][typ]
  last=None
  for j,(rad,y) in enumerate([(.13,-.36),(1,0),(.93,.064),(.44,-.07),(.045,-.19)]):
   row=[]
   for k in range(18):
    b=tau*k/18
    rr=rad*s*(1+.105*sin(b*5+a)+.052*cos(b*7))
    row.append(m.v((x+rr*cos(b),.47+.224*i+y+rr*.17*sin(3*b+a),z+rr*sin(b))))
   if last:m.join(last,row,["8E5149","9D4A3B","FFDEA2",color,shade(color,.81)][j],True)
   last=row
 m.save("Plate"+str(typ))
m=Shape()
for i in range(13):
 x,z=U(-1,1),U(-1,1);h=U(.51,1.72);w=U(.14,.31)
 prev=None
 for j,(height,width) in enumerate([(0,.7),(.49,1.1),(.93,1),(1,1.13),(.97,.71),(.35,.35)]):
  row=[m.v((x*(1+height*.36)+w*width*cos(k*tau/9),h*height,z+w*width*sin(k*tau/9))) for k in range(9)]
  if prev:m.join(prev,row,['8551A4','734190','9853BA','D997E9','FFD6BE','47264D'][j],True)
  prev=row
m.save('Sponge')
for typ in range(2):
 m=Shape()
 for i in range(14):
  x=U(-.83,.83);z=U(-.64,.64);h=U(.77,2.55)*(1.45 if typ else 1)
  a=U(0,tau); prev=None
  for k in range(6):
   u=k/5; p=V((x+x*u*.6+.31*sin(u*4+a)*u,h*u,z+u*z*.43))
   w=.153*(.06+sin(u*2.9)**.5) if k<5 else .01
   ring=[m.v(p+V((w*cos(a)*sign,0,w*sin(a)*sign))) for sign in (-1,1)]
   if prev:
    q=[*prev,*ring[::-1]]
    color=['205943','207054','348955','64AC53','A6C85F'][k-1]
    m.face(q,color);m.face(q[::-1],color)
   prev=ring
 m.save('Grass'+str(typ))
m=Shape()
for i in range(32):
 a=i*2.4;s=U(.25,.99);x,z=cos(a)*s,sin(a)*s
 p=(x*1.22,U(.66,1.21),z*1.22)
 m.tube([(x*.6,0,z*.6),(x,.5,z),p],[.104,.074,.067],['66415B','C86E74','EE9988'],5)
 m.bulb(p,(.11,.108,.11),'FFCA9C',5,3)
m.save('Anemone')
for t in range(4):
 m=Shape();last=None
 for k,(y,d) in enumerate([(-.36,.85),(.12,1),(.47,.93),(.81,.76),(.91,.78),(1,.46),(1.04,.04)]):
  row=[]
  for i in range(14):
   a=i*tau/14
   width=d*(1+.12*sin(a*3+t)+U(-.13,.13))
   row.append(m.v((width*cos(a)+y*.18,y+U(-.069,.069),width*sin(a)*.81)))
  if last:
   pal=['364F54','526567','647876','718583','688777','7B9563','97AB67'] if t<3 else ['676450','967E60','A09475','B4AE88','B4B196','C6BE98','E0C89E']
   m.join(last,row,lambda j:shade(pal[k],U(.91,1.09)),True)
  last=row
 m.save('Reef'+str(t))
m=Shape()
for j in range(5):
 a=tau*j/5
 m.tube([(0,.093,0),(.44*sin(a),.124,.44*cos(a)),(.99*sin(a+.1),.028,.99*cos(a+.1))],[.265,.17,.026],['A93F21','E75B29','FF9455'],7)
 for k in range(4):
  s=.15*k+.12;m.bulb((s*sin(a),.275-.14*s,s*cos(a)),(.037,)*3,'FBC88B',5,3)
m.save('Star')
m=Shape()
for k in range(11):
 a=(k-5)*.22
 m.tube([(0,.014,0),(.59*cos(a),.27,.59*sin(a)),(cos(a),.06,sin(a))],[.028,.11,.13],['BF8364','F6D8B1','F5BE9D'] if k%2 else ['9F5649','FFBB91','E39470'],6)
m.save('Shell')

m=Shape()
m.lathe([(0,1.36),(.47,1.4),(.52,1.16),(.74,1.21),(.82,.93),(1.14,1.02),(1.37,.93),(10.32,.82),(10.39,.91),(10.68,.94),(11.12,1.27),(11.33,1.32)],24,['91835C','C7BD93','FFE4AD','A79871','DFD0A5','958B63','F2E0B8','E0D3AF','769164','C29154','B0B389','E1CB95'],.096)
m.block((0,11.55,0),(2.95,.46,2.95),'C7BE95')
for j in range(9):
 a=j*tau/9
 m.tube([(cos(a)*1.11,11.47,sin(a)*1.11),(cos(a)*1.03,10.82,sin(a)*1.03),(cos(a+.1)*.9,10.68-U(.1,1.57),sin(a+.1)*.9)],[.22,.15,.01],'698045',6)
m.save('Column')
m=Shape()
for k in range(13):
 a=(k+.5)*pi/13
 m.block((8.36*cos(a),8.36*sin(a),0),(1.87,2,3.1),choose(['A0B092','DDC78E','C2AF89','B9C0A0']),rz(a))
 m.block((9.46*cos(a),9.46*sin(a),0),(.35,2.28,3.45),'8B845C',rz(a))
m.save("Temple")
m=Shape()
# A broken stone relief of a temple guardian with a shell-shaped headdress
m.bulb((0,3.05,0),(2.47,3.17,1.84),'99A688',14,10,rough=.042)
m.bulb((0,1.6,.61),(1.92,1.44,1.51),'ADB194',10,7)
m.block((0,2.12,1.89),(.76,2.08,.89),'B0BC99',rx(-.17))
for j in [-1,1]:
 m.bulb((j*1.06,3.16,1.57),(.79,.32,.26),'334F50',10,6,rz(j*.18))
 m.bulb((j*1.19,3.56,1.42),(1.09,.41,.63),'C1C399',9,5,rz(j*.26))
 m.bulb((j*.72,1.59,1.7),(.98,.22,.47),'949D78',9,4,rz(j*.15))
 m.tube([(j*2,4.5,.74),(j*2.45,2.7,1.31),(j*2.23,1,1.26),(j*1.72,.08,1.5)],[.54,.42,.46,.19],'799478',9)
for i in range(-5,6):
 a=i*.23
 m.tube([(sin(a)*1.47,3.96,1.21),(sin(a)*2.9,4+cos(a)*2.67,.47),(sin(a)*3.32,4+cos(a)*3.32,.37)],[.37,.52,.15],['83A889','96A581','83955E'],6)
m.bulb((0,4.75,1.68),(.62,.69,.29),'C39B59',8,6)
m.save('Guardian')
# Circular compass with an inlaid scallop and individually cut tesserae
m=Shape()
m.lathe([(-.5,9.1),(.12,9.1),(.2,8.92)],80,['897654','AD9D78','AB8C57'])
m.lathe([(.195,8.83),(.24,8.71)],76,'777C72')
for rad,width,count,colors in [
 (8.09,1.19,46,['E9D5B0','D1BC8E','F0DFB3','E2D4B0']),
 (7.21,.4,112,['AC7538','E3AF61','B58B4D']),
 (6.63,.61,80,['267779','2F9391','387378','368E97']),
 (6.08,.32,88,['F9DA97','CEA255']),
 (5.5,.63,74,['267681','336F75','2F8292']),
 (4.94,.32,74,['E7C790','FBE0A9'])]:
 for i in range(count):
  a=i*tau/count;w=tau/count*.474
  pts=[m.v((d*cos(a+da),.29,d*sin(a+da))) for d,da in [(rad-width/2,-w),(rad-width/2,w),(rad+width/2,w),(rad+width/2,-w)]]
  m.face(pts,choose(colors))
for i in range(34):
 a=i*tau/34;m.bulb((5.53*cos(a),.31,5.53*sin(a)),(.21,.032,.13),'FFE9B2',6,4,ry(-a))
m.lathe([(.25,4.75),(.292,4.75)],56,'317681')
for i in range(-7,8):
 a=i*.183
 length=6.48-1.74*(i/7)**2
 for j in range(8):
  s=(j+.51)*length/8
  m.block((sin(a)*s,.323,2.84-cos(a)*s),(.158*s+.014,.033,length*.112),choose(['FEDE93','EDBF72','E4A659'] if i%2==0 else ['FFE7C2','FFEBBE','F6D7AB']),ry(-a))
m.save("Scallop")
for t in range(2):
 m=Shape()
 for j in range(12):
  a=j*2.4;x=U(-1,1);z=U(-1,1)
  m.bulb((x,.05,z),(U(.21,.62),U(.08,.24),U(.18,.56)),choose(['EAD9AE','DDBF9F','AE967C','CBB589','FFEBBE']),6,4,ry(a),.13)
 m.save('Gravel'+str(t))
# Place the scallop court and three curving banks among open corridors
put("Scallop",(0,0,0),cat='Sun gate')
def rock(x,z,w,h,d,y=-.24,id=None,spin=0,tilt=0,hit=True):
 put('Reef'+str(choose([0,0,1,2]) if id is None else id),(x,y,z),(w,h,d),spin,tilt,'Karst')
 if hit and w>1.48 and h>1.51:colliders.append([*unit((x,y+h*.435,z)),*unit((w*1.52,h*.92,d*1.16)),round(spin,3)])
def garden(x,y,z,s,dense=5):
 for j in range(dense):
  a=j*2.4+U(-.5,.5);k=s*sqrt(j)*.9
  key=choose(['Plate0','Plate1','Plate2','Fan0','Fan1','Fan2','Sponge','Grass1','Grass0'])
  put(key,(x+cos(a)*k,y-.046,z+sin(a)*k),s*U(.48,1.06),U(0,6))
def bank(x,z,s):
 rock(x,z,s*2.6,s*1.73,s*2.7,spin=U(-.6,.6))
 garden(x,s*1.31,z,s*.85,7)
 for j in range(6):
  a=j*tau/6;x1=x+cos(a)*s*2.25;z1=z+sin(a)*s*2.23
  rock(x1,z1,s*1.34,s*.91,s*1.35,spin=a)
  garden(x1,s*.55,z1,s*.58,3)
  put(choose(['Grass1','Grass0','Fan1']),(x+cos(a)*s*3.34,.01,z+sin(a)*s*3.34),s*.66,a)
def arch(x,z,w,h,theta,buried=False):
 for i in range(17):
  a=i*pi/16
  dx=(w+3)*cos(a)
  xx=x+cos(theta)*dx;zz=z-sin(theta)*dx
  y=h*sin(a)
  size=U(3.6,5.7)
  rock(xx,zz,size,U(4.4,7.7),U(5,7.3),y-2.3,id=i%3,spin=theta+U(-.16,.16),tilt=.32*cos(a))
  if i%2==0:garden(xx,y+2.24,zz,1.06,4)
 for sign in (-1,1):
  bank(x+sign*(w+5)*cos(theta),z-sign*(w+5)*sin(theta),1.55)
  for j in range(4):
   u=sign*(w+U(3,7)); w2=U(4,8)
   rock(x+u*cos(theta),z-u*sin(theta),U(2.4,5.43),U(.6,1.06)*h,w2,spin=theta)
arch(-3,-46,12,17,.08)
arch(21,-83,9,13,-.51)
arch(-58,-24,8,13,1.08)
arch(31,51,11,14,-.32)
for x,z,s in [(-15,-10,1.7),(15,-6,1.51),(-20,7,1.32),(19,16,1.67),(-32,-25,1.66),(25,-23,2.13),(-41,9,2),(44,16,1.6),(38,-51,1.73),(-32,-66,1.55),(-10,-80,1.92),(9,-97,1.74),(28,34,1.85),(-21,42,1.6),(56,-12,1.76),(-56,38,1.52),(-71,-61,1.86),(-11,71,1.54),(67,46,1.6)]:
 bank(x,z,s)
for x,z,s in [(-9,-9,.84),(11,-12,.9),(-14,0,1.2),(10,3,.72),(-10,-24,1.21),(9,-29,1.13),(29,-36,.9),(42,-13,1.04),(-35,26,1.48),(-4,-62,1.05)]:
 put('Anemone',(x,.03,z),s)
 garden(x+1.6,.025,z-.87,s,4)
for x,z,s,tilt in [(-24,-17,.96,.18),(-8,-39,.71,-.31),(26,-37,1.39,-.08),(-22,23,1.1,0),(2,28,.65,-.18),(-35,-68,1.19,.18),(-51,-7,1.43,-.1),(15,-59,1.3,.07)]:
 put('Column',(x,-1.2,z),s,.14,tilt,'Sun gate')
 colliders.append([x,4.4*s,z,1.75*s,10.4*s,1.75*s,0])
 garden(x,.08,z,.92,4)
for x,z,theta in [(-29,33,.4),(-39,-60,-.13),(51,-42,-.67)]:
 for sign in (-1,1):
  xx=x+sign*cos(theta)*8.36;zz=z-sign*sin(theta)*8.36
  put('Column',(xx,-.2,zz),1,theta,0,'Sun gate')
  colliders.append([xx,5.7,zz,2.1,11.6,2.1,0])
 put('Temple',(x,11.46,z),1,theta,0,'Sun gate')
for x,z,s,a in [(-19,-26,1.75,.68),(34,-31,1.58,-.66),(-36,29,1.17,2.35)]:
 put('Guardian',(x,-1.2,z),s,a,.22,'Sun gate')
 colliders.append([x,1.61*s,z,4*s,5.24*s,3.66*s,a])
 garden(x,.05,z+1.71*s,1.1,5)
for j in range(78):
 a=tau*j/78;rr=U(97,123)
 q=U(6,15)
 rock(rr*cos(a),rr*sin(a),q,U(9,33),q*U(.61,1.31),spin=-a)
 if j%3==0:garden(86*cos(a),0,86*sin(a),U(.73,1.6),7)
# The cobalt grotto
for k in range(8):
 a=k*pi/7
 rock(30+9*cos(a),-104,5,8,7,11*sin(a)-2,spin=.2)
for j in range(242):
 a=U(0,tau);d=U(9.4,94)
 x=d*cos(a);z=d*sin(a)
 if j%2==0:put('Gravel0',(x,.01,z),U(.41,1.45),a)
 else:put(choose(['Grass0','Grass0','Grass1','Shell','Star']),(x,.01,z),U(.42,.95),a)
for j in range(35):
 a=U(0,tau);d=U(9.4,29)
 put(choose(['Shell','Star']),(cos(a)*d,.01,sin(a)*d),U(.36,.82),a)

# Marine forms. Local +X is the snout, Y is height and Z runs across fins.
def eye(m,x,y,z,s,ring='FCBA45'):
 for sign in (-1,1):
  m.bulb((x,y,sign*z),(s,s,s*.54),ring,7,4)
  m.bulb((x,y,sign*(z+s*.38)),(s*.71,s*.71,s*.38),'0B1C2D',7,4)
  m.bulb((x+s*.24,y+s*.29,sign*(z+s*.72)),(s*.21,)*3,'F3FBFF',5,3)
def body(m,profile,palette,n=12):
 prev=None
 for j,(x,mid,h,w) in enumerate(profile):
  row=[]
  for i in range(n):
   a=tau*i/n
   row.append(m.v((x,mid+h*cos(a),w*sin(a))))
  if prev:m.join(prev,row,lambda i:palette(j-1,i))
  else:m.face(row[::-1],palette(0,0))
  prev=row
 m.face(prev,palette(len(profile)-2,0))
def fish(type):
 m=Shape()
 d={'Clown':.385,'Tang':.51,'Butterfly':.62}[type]
 prof=[]
 for x,h in [(-.78,.136),(-.66,.29),(-.55,.43),(-.5,.52),(-.33,.8),(-.24,.93),(-.07,.99),(.015,1),(.32,.91),(.366,.895),(.54,.741),(.585,.715),(.71,.545),(.86,.27),(1,.045)]:
  prof.append((x,.041*sin(x*4),d*h,.235*h))
 def color(j,i):
  if type=='Clown':
   return ('FFEFD5' if j in (1,5,9) else '2A2136' if j in (0,2,4,6,8,10) else 'FF9821' if i in (5,6,7) else 'FA5113')
  if type=='Tang':
   if i in (0,11) or (j<9 and i in (1,2,9,10)) or (j<6 and i in (3,8)):return '102348'
   return '1E51DC' if i not in (4,5,6,7) else '3689FF'
  if j>11:return 'FFAD1B'
  if j in (3,6,10,11):return '231D2D'
  return 'FFEAB3' if j in (1,5,9,12) else 'FFC123'
 body(m,prof,color)
 fc='FFE117' if type=='Tang' else ('FF7E12' if type=='Clown' else 'FFB927')
 m.fin([(-.67,.09,0),(-1.26,.38,0),(-1.17,0,0),(-1.28,-.37,0),(-.67,-.07,0)],fc,.081)
 m.tube([(-1.26,.38,0),(-1.17,0,0),(-1.28,-.37,0)],.038,'11334A',5)
 m.fin([(-.68,.07,0),(-.47,d*.97,0),(.1,d+.15,0),(.49,d*.71,0)],fc if type!='Tang' else '103569')
 m.fin([(-.6,-.1,0),(-.45,-d-.1,0),(.22,-d*.79,0)],fc)
 for s in (-1,1):
  m.fin([(.28,-.04,.212*s),(-.13,-.16,.425*s),(-.22,-.27,.36*s),(.22,-.2,.184*s)],fc)
 eye(m,.683,.090,.131,.071)
 m.save(type)
for name in ('Clown','Tang','Butterfly'):fish(name)
for species in ['Shark','Whale']:
 m=Shape();whale=species=='Whale'
 profile=[(-.92,.036,.038,.035),(-.69,.027,.063,.064),(-.42,.007,.105,.11),(-.21,0,.154,.139),(.12,0,.198,.177),(.45,.025,.192,.157),(.66,.017,.147,.14),(.83,.05,.072,.082),(.92,.061,.013,.006)]
 if whale:profile=[(x,y-.018,h*(1.25 if x>.25 else 1.1),w*1.23) for x,y,h,w in profile]
 body(m,profile,lambda j,i: ('EDF0CD' if 4<=i<=7 else '5B89A0' if i in (3,8) else '264961' if whale else '37617B'))
 m.fin([(-.23,.103,0),(-.22 if whale else -.11,.28 if whale else .52,0),(.12,.167,0)],'23465B',.033)
 for s in (-1,1):
  m.fin([(.36,-.047,.092*s),(.13,-.134,.376*s),(-.38 if whale else -.14,-.226,(.78 if whale else .6)*s),(-.002,-.09,.192*s)],'224F64',.023)
  if whale:
   m.fin([(-.83,0,0),(-.98,0,.39*s),(-1.23,.026,.595*s),(-1.19,.02,.18*s),(-1.1,.02,0)],'1B405A',.027)
   for j in range(4):
    m.tube([(.21,-.198+j*.024,s*(.07+j*.029)),(.47,-.193+j*.023,s*(.087+j*.029)),(.79,-.05+j*.014,s*(.038+j*.019))],.006,'497279',4)
  else:
   for j in range(4):m.tube([(.39+.039*j,.072,s*.16),(.37+.039*j,-.036,s*.154)],.007,'183442',4)
  m.tube([(.56,-.048,s*.166),(.77,-.008,s*.119),(.9,.026,s*.034)],.009,'112B3D',4)
 if not whale:m.fin([(-.77,.04,0),(-1.16,.423,0),(-1,.022,0),(-1.12,-.219,0),(-.83,-.013,0)],'365367',.039)
 eye(m,.62 if not whale else .55,.038,.149 if not whale else .188,.026)
 m.save(species)
m=Shape()
m.bulb((0,0,0),(.85,.26,.636),'715B37',15,8)
m.bulb((0,-.1,0),(.76,.178,.584),'DBC28C',12,6)
for i in range(-2,3):
 for j in range(-1,2):
  x=i*.316;z=j*.341
  if abs(i)==2 and j!=0:continue
  m.bulb((x,.057+.211*sqrt(max(0,1-(x/.86)**2-(z/.64)**2)),z),(.205,.054,.189),choose(['446553','4B633E','746835']),6,3)
for i in range(22):
 a=tau*i/22
 m.bulb((.816*cos(a),-.052,.616*sin(a)),(.069,.064,.11),'B89D58',6,3,ry(-a))
m.bulb((.83,.003,0),(.38,.153,.18),'89A354',9,6)
m.bulb((1.113,.067,0),(.26,.186,.197),'A7BA7D',9,6)
eye(m,1.17,.108,.161,.049)
for j in (-1,1):
 m.fin([(.65,.01,.31*j),(.68,-.092,.645*j),(.12,-.16,1.22*j),(-.28,-.21,1.37*j),(-.16,-.081,.91*j),(.24,.012,.3*j)],'59764F',.065)
 m.fin([(-.34,-.041,.27*j),(-.86,-.067,.71*j),(-1.07,-.074,.46*j),(-.69,.014,.16*j)],'8A9D5A',.053)
 for k in range(6):
  u=k/6;m.bulb((.48-.51*u,-.028-.103*u,j*(.59+.588*u)),(.048,.023,.063),'D8C27E',6,3)
m.save('Turtle')
m=Shape()
m.bulb((.1,0,0),(.87,.19,.54),'224361',12,6)
for s in (-1,1):
 prev=None
 for i,(z,x,w,y) in enumerate([(0,.16,.86,0),(.52,.07,.67,.06),(1.22,-.12,.42,.104),(1.75,-.32,.21,.11),(2.2,-.63,.013,.19)]):
  row=[m.v((x+w*cos(j*tau/8),y+sin(j*tau/8)*w*.16,z*s)) for j in range(8)]
  if prev:m.join(prev,row,lambda j:'1E465A' if j<4 else 'A8CED0',s<0)
  prev=row
 m.tube([(.65,-.02,s*.33),(.94,-.092,s*.4),(1.22,.01,s*.32)],[.15,.12,.044],'49768A')
 m.bulb((.693,.078,s*.432),(.045,)*3,'0D2134',6,3)
 for k in range(4):m.bulb((.37-k*.16,.15,s*(.59+k*.19)),(.09,.028,.06),'8CC5C3',6,3)
m.tube([(-.46,.018,0),(-1.25,.12,0),(-1.9,.03,0),(-2.61,-.14,.16)],[.071,.04,.022,.008],'21384B',6)
m.save('Manta')
m=Shape()
m.lathe([(-.21,.59),(-.14,.6),(.02,.58),(.23,.49),(.36,.36),(.44,.15),(.451,.02)],18,['BE8DDD','FFDFCB','D4B5FF','AF8BED','9F81D9','BFBEFF','FFF1FA'],.064)
for i in range(13):
 a=i*tau/13
 m.tube([(.42*cos(a)+.078*sin(k*1.7+a),-.17-k*.27,.4*sin(a)+.044*sin(k)) for k in range(7)],[.044,.036,.036,.02,.017,.012,.003],choose(['E6CCF9','9AC7EF','FFCFDF']),4)
m.save('Jelly')
m=Shape()
m.bulb((-.09,.61,0),(.54,.59,.5),'BD6652',10,7)
m.bulb((.24,.41,0),(.44,.32,.42),'CE765D')
eye(m,.48,.528,.315,.108)
for i in range(8):
 a=i*pi/4
 m.tube([(cos(a+.45*sin(j*.74))*(.21+.22*j),.116+.18*math.exp(-j)+.053*cos(j*1.5),sin(a+.45*sin(j*.74))*(.21+.22*j)) for j in range(7)],[.136,.152,.121,.09,.069,.048,.016],'BB5A4F',6)
m.save('Octopus')
m=Shape()
m.bulb((0,.36,0),(.46,.232,.58),'C14D25',10,5)
for s in (-1,1):
 for j in range(4):
  x=j*.193-.38
  m.tube([(x,.27,s*.29),(x*1.8,.45,.68*s),(x*2.1,.02,.922*s)],[.082,.075,.022],'CB5A27',6)
 m.bulb((.218,.564,s*.225),(.082,)*3,'1C2332',7,4)
 m.tube([(.33,.32,s*.18),(.55,.41,s*.54),(.67,.55,s*.47)],.082,'C03D17')
 m.bulb((.756,.54,.46*s),(.224,.167,.16),'ED7744',7,5)
 m.fin([(.86,.62,.45*s),(1.127,.72,.45*s),(.96,.53,.45*s)],'FFC38D')
m.save('Crab')

# A shallow shelf with isolated clumps and patches of sea oats
for x,z,s in [(-7,-13,.67),(9,-9,.8),(-10,4,.45),(11,-2,.61),(-6,-31,.73),(14,-24,1.02),(-21,-14,1.2),(9,11,.85)]:
 for j in range(8):
  a=j*2.4;d=s*sqrt(j)*.83
  put(choose(['Grass1','Grass0','Grass0','Fan0','Plate1','Sponge']),(x+d*sin(a),.01,z+d*cos(a)),s*U(.45,1.23),a)
# Removable reef survey equipment. Origins match the classic six joints.
def trim(y,dx,dz,h,c):
 m.block((0,y,0),(dx,h,dz),c)
gold,brass,rubber,navy,teal,linen='F3BE65','B67137','16262D','1B3F4D','287477','ECD9A8'
m=Shape()
trim(0,2.017,1.028,2.02,teal)
trim(-.726,2.056,1.074,.299,rubber)
m.block((0,-.72,-.562),(.46,.243,.088),gold)
m.block((0,-.72,-.61),(.25,.124,.026),rubber)
m.block((0,0,.6),(1.61,1.67,.24),rubber)
for s in (-1,1):
 m.block((s*.636,.27,-.548),(.211,1.64,.084),navy,rz(-.157*s))
 m.block((s*.68,.47,-.605),(.24,.18,.047),brass)
 m.block((s*.62,-.14,-.617),(.33,.49,.176),rubber)
 m.block((s*.62,-.04,-.718),(.33,.12,.047),brass)
 m.block((s*.59,.958,.034),(.29,.157,1.18),rubber)
 x=s*.335
 m.tube([(x,y,.843) for y in (-.97,-.87,-.75,-.65,-.51,.31,.44,.68,.81,.89,.97)],[.186,.296,.301,.308,.307,.31,.313,.298,.24,.109,.11],[rubber,rubber,brass,rubber,linen,'BF682A',rubber,'E18739',gold,brass,rubber],14)
 for y in [-.55,.41]:m.tube([(x,y,.843),(x,y+.066,.843)],.329,navy,14)
 m.tube([(x,.95,.843),(x+.213*s,1.132,.8),(.716*s,1.08,.69),(.917*s,.72,.618),(.857*s,.34,.78),(.641*s,.2,.8)],.061,rubber,8)
 m.tube([(x,.99,.843),(x,1.053,.843)],.126,gold,9)
m.tube([(0,-.127,-.548),(0,-.127,-.645),(0,-.127,-.686)],[.24,.233,.172],[gold,brass,linen],14)
m.block((0,-.127,-.69),(.027,.197,.014),rubber,rz(.69))
m.save("Harness")
m=Shape()
trim(.021,1.017,1.021,1.97,navy)
trim(.666,1.052,1.067,.52,teal)
trim(.41,1.073,1.066,.088,linen)
trim(-.766,1.058,1.056,.46,rubber)
trim(-.46,1.062,1.076,.13,brass)
m.save("Gauntlet")
m=Shape()
trim(0,1.008,1.009,2.006,navy)
trim(-.621,1.018,1.047,.761,rubber)
trim(-.272,1.031,1.059,.135,teal)
trim(-.391,1.027,1.062,.04,gold)
m.block((0,-.867,-.075),(1.014,.28,1.178),'11242C')
m.bulb((0,-.828,-.469),(.494,.163,.237),'30474B',10,6)
m.save("Gaiter")
m=Shape()
m.bulb((0,.015,.011),(.865,.836,.856),'A96438',24,14)
m.lathe([(-.609,.732),(-.52,.814),(-.44,.822),(-.41,.776)],24,[navy,rubber,brass,gold])
m.tube([(0,0,z) for z in [-.47,-.695,-.736,-.791,-.847,-.868]],[.611,.636,.656,.647,.55,.516],[brass,navy,gold,brass,'F0B768',rubber],24)
m.bulb((0,0,-.863),(.494,.496,.121),'153841',20,9)
for j in range(12):
 a=j*tau/12
 m.bulb((.583*cos(a),.583*sin(a),-.848),(.036,)*3,linen,6,4)
for s in [-1,1]:
 m.tube([(s*x,0,0) for x in [.709,.86,.891,.91]],[.341,.376,.329,.265],[rubber,rubber,gold,navy],16)
 for j in range(-1,2):m.block((.933*s,.118*j,0),(.036,.047,.43),brass)
 m.tube([(.48*s,.627,-.18),(.51*s,.69,.16),(.45*s,.45,.586),(.444*s,.11,.75),(.37*s,-.381,.67)],.047,gold,7)
m.bulb((0,.275,.792),(.172,.173,.086),brass)
m.bulb((0,.275,.86),(.092,.095,.05),'FFE398')
m.save("Dome")
for name,loc in [('Harness',(0,3.34,0)),('Gaiter',(-.5,1.34,0)),('Gaiter',(.5,1.34,0)),('Gauntlet',(1.5,3.34,0)),('Gauntlet',(-1.5,3.34,0)),('Dome',(0,4.84,0))]:
 put(name,loc,cat="Optional brass dive kit",export=False)
(base/'lagoon_data.json').write_text(json.dumps(dict(meshes=catalog,places=locations,solids=colliders),separators=(',',':')))
print('meshes',len(catalog),'instances',len(locations),'colliders',len(colliders),flush=True)
# Build animated exhibits. Armatures are kept as separate, editable rigs.
def swim(name,pos,s,yaw):
 obj=put(name,pos,s,yaw,0,'Wildlife',False)
 obj.data=obj.data.copy()
 ar=bpy.data.armatures.new(name+' bones')
 rig=bpy.data.objects.new(name+' movement',ar);group('Rigging').objects.link(rig)
 rig.location=obj.location.copy();rig.rotation_euler=obj.rotation_euler.copy();rig.scale=obj.scale.copy()
 bpy.context.view_layer.objects.active=rig
 rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 ro=ar.edit_bones.new('Body');ro.head=(0,0,0);ro.tail=(.5,0,0)
 wings=name in ('Turtle','Manta')
 for sign in ([-1,1] if wings else [1]):
  b=ar.edit_bones.new('Fin'+str(sign));b.parent=ro
  b.head=(0,0,0);b.tail=(0,sign,0) if wings else ((0,0,-1) if name in ('Jelly','Crab','Octopus') else (-1,0,0))
 bpy.ops.object.mode_set(mode='OBJECT');rig.select_set(False)
 mod=obj.modifiers.new('Water resistance','ARMATURE');mod.object=rig
 groups={b.name:obj.vertex_groups.new(name=b.name) for b in ar.bones}
 for v in obj.data.vertices:
  x,y,z=v.co
  w=(abs(y)-.37)*1.4 if wings else -x*1.33
  if name=='Jelly':w=-z
  if name in ['Crab','Octopus']:w=(abs(y)+abs(x))*.68
  w=max(0,min(1,w))
  groups['Body'].add([v.index],1-w,'REPLACE')
  groups['Fin'+str(-1 if wings and y<0 else 1)].add([v.index],w,'REPLACE')
 for b in rig.pose.bones:
  b.rotation_mode='XYZ'
  for f in range(1,92,3):
   t=tau*(f-1)/90
   if b.name=='Body':b.location.z=.061*sin(t)
   else:
    axis=0 if wings or name in ('Whale','Jelly') else 2
    b.rotation_euler[axis]=(.37 if wings else .24)*sin(t*(1 if wings or name in ('Jelly','Whale') else 3))
   b.keyframe_insert('location',frame=f);b.keyframe_insert('rotation_euler',frame=f)
 rig.hide_render=True;rig.hide_set(True)
for row in [('Whale',(-9,22,-40),15,.2),('Turtle',(6,5.7,-8),1.67,2.54),('Manta',(-6,8,-17),2.38,-.5),('Shark',(11,10,-31),4.5,2.82),('Octopus',(-6,.02,-9),1.06,-1.2),('Crab',(7,.016,-8),.8,-1.76),('Jelly',(-11,6,-13),1.18,.33)]:swim(*row)
for k,name in enumerate(['Tang','Butterfly','Clown']):
 for i in range(8):
  swim(name,(U(-4,4)+[1,5,-8][k],U(-1,1)+[4,3,2.5][k],U(-2,2)+[-18,-13,-9][k]),U(.48,.85),U(-.4,.4)+k*3.14)
scene.frame_set(13)
bpy.ops.mesh.primitive_plane_add(size=390)
floor=bpy.context.object;floor.name='White sand'
sand=bpy.data.materials.new('Limestone sand');sand.use_nodes=True
bs=sand.node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=norm('FFE5B2')
n=sand.node_tree.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=340
bp=sand.node_tree.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.38;bp.inputs['Distance'].default_value=.21
sand.node_tree.links.new(n.outputs['Fac'],bp.inputs['Height']);sand.node_tree.links.new(bp.outputs[0],bs.inputs['Normal'])
floor.data.materials.append(sand)
scene.world=bpy.data.worlds.new('Lagoon');scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.11,.7,.96,1);bg.inputs[1].default_value=1.2
bpy.ops.object.light_add(type='SUN',location=(0,0,22))
sun=bpy.context.object;sun.rotation_euler=(.35,-.52,-.2);sun.data.energy=5;sun.data.angle=.12
bpy.ops.object.camera_add(location=T@V((.4,6.05,12.7)))
cam=bpy.context.object;cam.rotation_euler=((T@V((0,3,-10)))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=23;scene.camera=cam
scene.render.engine='CYCLES';scene.cycles.samples=3
scene.render.resolution_percentage=100;scene.render.resolution_x=1160;scene.render.resolution_y=700
scene.render.filepath='//reef-preview.png'
bpy.context.preferences.filepaths.save_version=0
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   space=area.spaces.active;space.region_3d.view_perspective='CAMERA';space.shading.color_type='VERTEX';space.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Tropical Sanctuary.blend'),compress=True)
bpy.ops.render.render(write_still=True)
print('Saved preview')

