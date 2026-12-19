import fs from 'node:fs'
let serial=0
function node(cls,n,props='',inside=''){
 return '<Item class="'+cls+'" referent="RBX'+(++serial)+'"><Properties><string name="Name">'+n+'</string>'+props+'</Properties>'+inside+'</Item>\n'
}
function script(cls,n){
 const src=fs.readFileSync(''+n+'.luau','utf8')
 if(src.includes(']]>'))throw Error(n)
 return node(cls,n,'<ProtectedString name="Source"><![CDATA['+src+']]></ProtectedString>')
}
const ident=[1,0,0,0,1,0,0,0,1]
function axes(a){return '<X>'+a[0]+'</X><Y>'+a[1]+'</Y><Z>'+a[2]+'</Z>'}
function cframe(q,m=ident,k='CFrame'){
 return '<CoordinateFrame name="'+k+'">'+axes(q)+m.map((n,i)=>'<R'+Math.floor(i/3)+i%3+'>'+n+'</R'+Math.floor(i/3)+i%3+'>').join('')+'</CoordinateFrame>'
}
function size(v){return '<Vector3 name="size">'+axes(v)+'</Vector3>'}
const bool=(n,v)=>'<bool name="'+n+'">'+v+'</bool>'
const num=(n,v)=>'<float name="'+n+'">'+v+'</float>'
const token=(n,v)=>'<token name="'+n+'">'+v+'</token>'
const fixed=bool('Anchored',true)+token('TopSurface',0)+token('BottomSurface',0)

const {places,solids,meshes:full}=JSON.parse(fs.readFileSync("lagoon_data.json"))
const meshes=JSON.parse(fs.readFileSync("lite.json"))
for(let k of ["Harness","Gauntlet","Gaiter","Dome"]) meshes[k]=full[k]
for (let k of ['Reef0','Reef1','Reef2','Butterfly','Clown','Tang','Manta','Turtle','Octopus','Shark','Whale','Jelly','Crab','Plate0','Sponge','Anemone','Star','Shell','Guardian','Column','Temple','Gravel0','Grass0']) meshes[k]=full[k]
for(let i=0;i<meshes.Fan0.c.length;i++){
 const c=meshes.Fan0.c[i]
 meshes.Fan0.c[i]=c.slice(0,2)+Math.min(255,parseInt(c.slice(2,4),16)*2.35|0).toString(16).padStart(2,"0")+Math.min(255,parseInt(c.slice(4,6),16)*1.7|0).toString(16).padStart(2,"0")
}
const cf=(x,y,z,a=0)=>cframe([x,y,z],[Math.cos(a),0,Math.sin(a),0,1,0,-Math.sin(a),0,Math.cos(a)])
const pigment=c=>'<Color3uint8 name="Color3uint8">'+parseInt('ff'+c,16)+'</Color3uint8>'
const sand=node("Part","Sand",fixed+size([351,3,351])+cf(0,-1.5,0)+token('shape',1)+token('Material',1296)+pigment('E8D7AB'))
let floor=node("Part","Dais",fixed+size([.45,18.1,18.1])+cframe([0,.107,0],[0,-1,0,1,0,0,0,0,1])+token('shape',2)+num("Transparency",1))
for (let i=0;i<4;i++){
 const a=i*Math.PI*.5
 solids.push([125*Math.sin(a),15,125*Math.cos(a),260,50,1,a])
}
for(const [x,y,z,w,h,d,a] of solids)floor+=node("Part","Rock",fixed+size([w,h,d])+cf(x,y,z,a)+token('shape',1)+num('Transparency',1)+bool('CastShadow',false))
const shelf=node("Folder","Shelf","",floor)
const angle=.16,cs=Math.cos(angle),sn=Math.sin(angle)
const cam=node('Camera','Camera',cframe([0,5.36,11.6],[1,0,0,0,cs,sn,0,-sn,cs])+cframe([0,3.42,0],ident,'Focus')+num('FieldOfView',61))
const cameraRef=serial
let tiles=''
function tile(c,dim,frame,shape=1){
 tiles+=node("Part","Inlay",fixed+size(dim)+frame+token('shape',shape)+pigment(c)+bool("CanCollide",false)+bool("CanQuery",false)+bool("CanTouch",false)+bool("CastShadow",false)+token("Material",816))
}
for(let [r,y,c] of [[9.12,.18,'AB956A'],[8.94,.21,'EDCB83'],[8.78,.23,'756952'],[7.38,.24,'C89249'],[7,.25,'257575'],[6.23,.26,'E2B362'],[5.89,.27,'246C6F'],[5.17,.28,'ECB75D'],[4.81,.29,'367780']]){
 tile(c,[y,2*r,2*r],cframe([0,y/2,0],[0,-1,0,1,0,0,0,0,1]),2)
}
for(let [r,w,n,colors] of [[8.12,1.15,48,['E3D3B4','D3B88A','E2C898','F3E6BA','C5BF9B']],[6.63,.54,72,['22777C','358B88','2C5E6F']],[5.55,.21,40,['FFDB8C','FFE7B3']]]){
 for(let j=0;j<n;j++){
  const a=j*Math.PI*2/n
  tile(colors[(j*13+Math.floor(j/7))%colors.length],[w,.054,n===40?.31:2*Math.PI*r/n*.95],cf(r*Math.sin(a),.288,r*Math.cos(a),a-Math.PI/2))
 }
}
for(let i=-7;i<=7;i++){
 const a=i*.183,l=6.48-1.74*(i/7)**2
 for(let j=0;j<8;j++){
  const s=(j+.51)*l/8
  tile((i%2?['F5E4C1','FCEBCD','FFF1D9']:['F3BD5B','D59E53','F1C983'])[j%3],[s*.156+.013,.055,l*.112],cf(Math.sin(a)*s,.319,2.84-Math.cos(a)*s,-a))
 }
}
const workspace=node('Workspace','Workspace',bool('StreamingEnabled',false)+num('Gravity',52)+'<Ref name="CurrentCamera">RBX'+cameraRef+'</Ref>',cam+sand+shelf+node('Model','Scallop Court','',tiles))
const modules=['Tides','Coral','Shoal'].map(n=>script('ModuleScript',n)).join('')
const entry=(key,data)=>node('StringValue',key,'<string name="Value">'+JSON.stringify(data)+'</string>')
for (let [name,q] of Object.entries(meshes)){
 if(q.v.length%3 || q.f.length%4 || q.f.some((v,i)=>v<1||v>(i%4===3?q.c.length:q.v.length/3)))throw Error(name)
}
for (let [name] of places) if(!meshes[name]&&!['Scallop','Grass1','Fan1','Fan2','Plate1','Plate2'].includes(name)) throw Error(name)
const data=node("Folder","Pigments","",entry("Beds",places)+Object.entries(meshes).map(([key,q])=>entry(key,q)).join(''))
let xml='<roblox version="4" xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><External>null</External><External>nil</External>\n'
xml+=workspace+node('Lighting','Lighting','<string name="TimeOfDay">13:25:00</string>'+bool('GlobalShadows',true)+num('Brightness',3))
xml+=node('ReplicatedStorage','ReplicatedStorage','',modules+data+node("RemoteEvent","Return"))
xml+=node('ServerScriptService','ServerScriptService','',script('Script','Keeper'))
xml+=node('StarterPlayer','StarterPlayer',bool('LoadCharacterAppearance',false)+bool('EnableMouseLockOption',false),node('StarterPlayerScripts','StarterPlayerScripts','',script('LocalScript','Footfall')))
xml+='</roblox>'
fs.writeFileSync(process.argv[2]||"Rebuilt Sanctuary.rbxlx",xml)
console.log("Packed scripts and checked Blender indices",xml.length,places.length)

