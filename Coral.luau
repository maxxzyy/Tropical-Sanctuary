-- Rebuild the indexed Blender surfaces locally. Shared geometry lets an entire
-- stand of gorgonians use the same editable mesh and pigment palette.
local assets=game:GetService("AssetService")
local library=game:GetService("ReplicatedStorage"):WaitForChild("Pigments")
local http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local API={}
local school,vegetation,shells={},{},{}
local scene=Instance.new("Folder")
scene.Name="The sunlit shelf" scene.Parent=workspace
local function load(name)
 local q=http:JSONDecode(library:WaitForChild(name).Value)
 local mesh=assert(assets:CreateEditableMesh(),"device mesh allocation")
 local ids,colors,points={},{},{}
 local lo,hi=V(1e4,1e4,1e4),V(-1e4,-1e4,-1e4)
 for j=1,#q.v,3 do
  local p=V(q.v[j],q.v[j+1],q.v[j+2])
  lo=lo:Min(p) hi=hi:Max(p) points[#points+1]=p
 end
 local center=(lo+hi)/2
 for j,p in points do ids[j]=mesh:AddVertex(p-center) end
 for j,hex in q.c do
  local c=mesh:AddColor(Color3.fromHex(hex),1)
  colors[j]={c,c,c}
 end
 local f=q.f
 for j=1,#f,4 do
  local face=mesh:AddTriangle(ids[f[j]],ids[f[j+1]],ids[f[j+2]])
  mesh:SetFaceColors(face,colors[f[j+3]])
 end
 -- Compact after construction. Positions can still be animated on the fixed topology.
 local fixed=assets:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
 mesh:Destroy()
 mesh=assert(fixed,"compact allocation")
 ids=mesh:GetVertices()
 for j,id in ids do points[j]=mesh:GetPosition(id)+center end
 local m=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
 m.Name=name m.Anchored=true m.CanCollide=false m.CanTouch=false m.CanQuery=false
 m.Color=Color3.new(1,1,1) m.Material=Enum.Material.SmoothPlastic
 if name=="Jelly" then m.Transparency=.23 end
 m.CastShadow=not name:match("Grass") and name~="Gravel0"
 return {m=m,center=center,mesh=mesh,ids=ids,points=points}
end
local function copy(d,size,pose)
 local p=d.m:Clone()
 p.Size=d.m.Size*size
 local shift=C(d.center*size)
 p.CFrame=pose*shift
 p.Parent=scene
 return p,shift
end
function API.animal(name,s,pos)
 local d=school[name]
 if d then return copy(d,V(s,s,s),C(pos)) end
end
local movers={}
local variants={Grass1="Grass0",Fan1="Fan0",Fan2="Fan0",Plate1="Plate0",Plate2="Plate0"}
local tones={Fan0="FF9B6A",Fan1="E173D9",Fan2="FFEB7E",Plate1="FF8C88",Plate2="FAC1FF",Grass1="91E1CE"}
function API.animate(name,fn)
 local d=school[name]
 if d then
  local list={}
  for i,v in d.points do
   local deform=fn(v)
   if deform then list[#list+1]={deform,d.ids[i]} end
  end
  movers[#movers+1]={list,d.mesh,d.center}
 end
end
function API.open()
 local layout=http:JSONDecode(library:WaitForChild("Beds").Value)
 local bins={}
 for _,v in layout do
  local name=variants[v[1]] or v[1] bins[name]=bins[name] or {}
  table.insert(bins[name],v)
 end
 local order={"Reef0","Reef1","Reef2","Grass0","Fan0","Plate0","Tang","Butterfly","Clown","Turtle","Manta","Whale","Jelly","Shark","Crab","Octopus","Sponge","Anemone","Column","Guardian","Temple","Shell","Star","Gravel0"}
 for _,name in {"Harness","Gauntlet","Gaiter","Dome"} do table.insert(order,name) end
 local left,bad=#order,0
 for _,name in order do
  do
   local ok,err=pcall(function()
    local d=load(name)
    school[name]=d
    for _,v in bins[name] or {} do
     local pose=C(v[2],v[3],v[4])*A(0,v[8],0)*A(0,0,v[9])
     local scale=V(v[5],v[6],v[7])
     if v[1]=="Grass1" then scale*=V(1,1.39,1) end
     local part,shift=copy(d,scale,pose)
     if tones[v[1]] then part.Color=Color3.fromHex(tones[v[1]]) end
     if name:match('Grass') or name=='Anemone' then
      table.insert(vegetation,{part,pose,shift,0})
     elseif name=='Shell' then
      table.insert(shells,{part,pose,shift,0})
     end
    end
   end)
   if not ok then bad+=1 warn("[Lagoon] "..name,err) end
   left-=1
  end
 end
 while left>0 do task.wait() end
 print("[Lagoon] Loaded",#scene:GetChildren(),"reef pieces, failures",bad)
 local elapsed,step,bucket=0,0,0
 Run.Heartbeat:Connect(function(dt)
  elapsed+=dt step+=dt
  if step<1/48 then return end
  bucket=1-bucket step=0
  for j=bucket+1,#movers,2 do
   local a=movers[j]
   for _,v in a[1] do a[2]:SetPosition(v[2],v[1](elapsed)-a[3]) end
  end
  local char=game.Players.LocalPlayer.Character
  local root=char and char.PrimaryPart
  if not root then return end
  local pos=root.Position
  for j=1+bucket,#vegetation,2 do
   local v=vegetation[j]
   local offset=v[2].Position-pos
   local dist=offset.Magnitude
   if dist<44 then
    v[4]+=(math.clamp((5-dist)*.32,0,.75)-v[4])*.22
    local roll=.12*math.sin(1.55*elapsed+offset.X*.29+pos.X*.29+v[2].Z*.095)-offset.X*.37*v[4]
    v[1].CFrame=v[2]*A(.063*math.cos(elapsed*1.89+j)+offset.Z*.4*v[4],0,roll)*v[3]
   end
  end
  for _,v in shells do
   local d=v[2].Position-pos
   if d.Y > -3.38 and d.Y < -2.6 and d.X*d.X+d.Z*d.Z<1.63 then
    v[2]+=V(d.X,0,d.Z)*.086
    v[4]=1
   end
   if v[4]>0 then
    v[4]=math.max(0,v[4]-.059)
    local hop=math.sin(math.pi*v[4])
    v[1].CFrame=v[2]*C(0,.13*hop,0)*A(.16*hop,0,0)*v[3]
   end
  end
 end)
end
function API.outfit()
 local gear=true
 local player=game.Players.LocalPlayer
 local function fit(body)
  local torso=body:WaitForChild("Torso",10)
  if not torso or player.Character~=body or not gear or body:FindFirstChild("Survey equipment") then return end
  local bag=Instance.new("Folder")
  bag.Name="Survey equipment" bag.Parent=body
  local covered=false
  for _,v in body:GetChildren() do
   if v:IsA("Accessory") then covered=true end
  end
  for partName,key in {Torso="Harness",Head="Dome",["Left Arm"]="Gauntlet",["Right Arm"]="Gauntlet",["Left Leg"]="Gaiter",["Right Leg"]="Gaiter"} do
   local base=body:FindFirstChild(partName)
   local d=school[key]
   if base and d and not (covered and key=="Dome") then
    local p=d.m:Clone()
    p.Anchored=false p.Massless=true p.CFrame=base.CFrame*C(d.center)
    local weld=Instance.new("Weld")
    weld.Part0=base weld.Part1=p weld.C0=C(d.center) weld.Parent=p
    p.Parent=bag
   end
  end
 end
 local function onCharacter(body)
  if not body then return end
  local old=body:FindFirstChild("Survey equipment")
  if old then old:Destroy() end
  if gear then fit(body) end
 end
 player.CharacterAdded:Connect(onCharacter)
 game:GetService("UserInputService").InputBegan:Connect(function(input,used)
  if not used and input.KeyCode==Enum.KeyCode.G then gear=not gear onCharacter(player.Character) end
 end)
 onCharacter(player.Character)
end
return API
