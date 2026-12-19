local L=game:GetService("Lighting")
local Run=game:GetService("RunService")
local Assets=game:GetService("AssetService")
local Debris=game:GetService("Debris")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local sin,cos=math.sin,math.cos
local rnd=Random.new(239)
local scene=Instance.new("Folder",workspace) scene.Name="Tidal light"
local function make(k,props,par)
 local o=Instance.new(k)
 for i,n in props do o[i]=n end
 o.Parent=par or scene
 return o
end
local function part(pos,s,color,alpha,mat)
 return make("Part",{Name="Water",Size=s,CFrame=C(pos),Color=color,Transparency=alpha,Material=mat or Enum.Material.SmoothPlastic,Anchored=true,CastShadow=false,CanCollide=false,CanTouch=false,CanQuery=false})
end
local function attachment(pos)
 return make("Attachment",{},part(pos,V(.1,.1,.1),rgb(0,0,0),1))
end
local function sound(parent,name,rate,volume,loop)
 local s=make("Sound",{SoundId="rbxasset://sounds/"..name,PlaybackSpeed=rate,Volume=volume,Looped=loop or false,RollOffMaxDistance=54,RollOffMinDistance=7},parent)
 make("EqualizerSoundEffect",{LowGain=4,MidGain=-6,HighGain=-23},s)
 make("ReverbSoundEffect",{DecayTime=3,Density=.82,Diffusion=.67,WetLevel=-8},s)
 s:Play()
 return s
end
local function seawater()
 local s=game:GetService("SoundService")
 sound(s,"action_falling.ogg",.37,.12,true)
 sound(s,"action_swim.mp3",.48,.066,true)
 local call=sound(s,"volume_slider.ogg",.28,0,false)
 local hull=sound(s,"action_get_up.mp3",.19,0,false)
 local swell=sound(s,"impact_water.mp3",.43,0,false)
 task.spawn(function()
  while true do
   task.wait(rnd:NextNumber(7,13))
   call.Volume=.051 call.PlaybackSpeed=.19 call:Play()
   for j=1,48 do task.wait(.07) call.PlaybackSpeed=.19+.061*sin(j*.098) end
   hull.Volume=.06 hull:Play()
   task.wait(4)
   swell.Volume=.074 swell:Play()
  end
 end)
end
local key=NumberSequenceKeypoint.new
local function dust(position,loud)
 local mark=attachment(position)
 local p=make("ParticleEmitter",{Texture="rbxasset://textures/particles/smoke_main.dds",Color=ColorSequence.new(rgb(241,226,184),rgb(184,231,221)),Size=NumberSequence.new({key(0,.31),key(1,1.86)}),Transparency=NumberSequence.new({key(0,.61),key(.32,.82),key(1,1)}),Drag=1,Lifetime=NumberRange.new(.58,1.3),Speed=NumberRange.new(.44,1.21),Rate=0,SpreadAngle=Vector2.new(62,62),RotSpeed=NumberRange.new(-55,55)},mark)
 if position.Y<.22 then p:Emit(loud and 12 or 4) end
 sound(mark,"action_jump_land.mp3",rnd:NextNumber(.47,.62),loud and .21 or .082)
 Debris:AddItem(mark.Parent,2.1)
end
local function light()
 local at=L:FindFirstChildOfClass("Atmosphere") if at then at:Destroy() end
 L.ClockTime=13.32 L.GeographicLatitude=19 L.GlobalShadows=true L.ShadowSoftness=.37
 L.Brightness=2.72 L.ExposureCompensation=-.22
 L.Ambient=rgb(58,115,130) L.OutdoorAmbient=rgb(124,155,163)
 L.ColorShift_Top=rgb(191,210,195) L.ColorShift_Bottom=rgb(33,91,111)
 L.EnvironmentDiffuseScale=.34 L.EnvironmentSpecularScale=.42
 L.FogColor=rgb(28,149,177) L.FogStart=4 L.FogEnd=91
 make("ColorCorrectionEffect",{Contrast=.081,Saturation=.046,TintColor=rgb(231,255,251)},L)
 make("BloomEffect",{Threshold=1.27,Intensity=.22,Size=25},L)
 local top=part(V(0,38,0),V(460,.25,460),rgb(89,210,217),0,Enum.Material.Neon)
 for j=0,3 do
  local a=j*math.pi/2
  local wall=part(V(0,17,0),V(327,80,1),rgb(26,144,161),0)
  wall.CFrame=A(0,a,0)*C(0,17,-146)
 end
 for _,p in {V(30,3.1,-103),V(27,5.6,-98),V(22,1,-91)} do
  make("PointLight",{Brightness=3.25,Range=17,Color=rgb(21,186,255)},attachment(p))
 end
 return top
end
-- Periodic refracted cells and a second, longer wavelength sand ripple field
local function patches(top)
 local N=256
 local img=assert(Assets:CreateEditableImage({Size=Vector2.new(N,N)}))
 local b=buffer.create(N*N*4)
 local jitter={}
 for k=0,48 do jitter[k]=Vector2.new(rnd:NextNumber(.13,.87),rnd:NextNumber(.13,.87)) end
 for j=0,N-1 do
  local v=j/N
  for i=0,N-1 do
   local u=i/N
   local x=7*u+.31*sin(18.85*v+sin(12.566*u))+.07*cos(50.265*v)
   local y=7*v+.3*sin(18.85*u+cos(12.566*v))+.08*cos(37.7*u)
   local best,nextBest=9,9
   for a=math.floor(x)-1,math.floor(x)+1 do
    for c=math.floor(y)-1,math.floor(y)+1 do
     local k=jitter[a%7*7+c%7]
     local d=(a+k.X-x)^2+(c+k.Y-y)^2
     if d<best then nextBest=best best=d elseif d<nextBest then nextBest=d end
    end
   end
   local edge=math.sqrt(nextBest)-math.sqrt(best)
   local intensity=.59*math.exp(-edge*14)+.27*math.exp(-edge*3)
   local off=(j*N+i)*4
   buffer.writeu32(b,off,0x00ffffdb)
   buffer.writeu8(b,off+3,math.floor(intensity*252))
  end
 end
 img:WritePixelsBuffer(Vector2.zero,img.Size,b)
 local function surf(host,face,scale,alpha,image)
  local q=make("Texture",{StudsPerTileU=scale,StudsPerTileV=scale*.89,Face=face,Transparency=alpha},host)
  q.ColorMapContent=Content.fromObject(image)
  return q
 end
 local sand=workspace:WaitForChild("Sand")
 local a=surf(sand,Enum.NormalId.Top,27,.19,img)
 local b2=surf(sand,Enum.NormalId.Top,19,.54,img)
 local c=surf(top,Enum.NormalId.Bottom,34,.075,img)
 local d=surf(top,Enum.NormalId.Bottom,23,.22,img)
 local sheet=assert(Assets:CreateEditableImage({Size=Vector2.new(N,N)}))
 for j=0,N-1 do
  for i=0,N-1 do
   local u,v=6.283185*i/N,6.283185*j/N
   local ripple=sin(11*v+2*sin(u+v)+1.8*cos(2*u-v)+.37*sin(5*u+2*v))
   local off=(j*N+i)*4
   buffer.writeu32(b,off,0x00a79d78)
   buffer.writeu8(b,off+3,math.floor(22*(1+ripple)+rnd:NextNumber(0,11)))
  end
 end
 sheet:WritePixelsBuffer(Vector2.zero,sheet.Size,b)
 surf(sand,Enum.NormalId.Top,23,.04,sheet)
 local t=0
 Run.Heartbeat:Connect(function(dt)
  t+=dt
  a.OffsetStudsU=1.52*sin(t*.53)+.43*t a.OffsetStudsV=.69*cos(t*.72)
  b2.OffsetStudsU=1.4*cos(t*.66)-.28*t b2.OffsetStudsV=.34*t
  c.OffsetStudsU=t*1.24 c.OffsetStudsV=.43*t
  d.OffsetStudsU=.93*cos(t*.64)-t*.57
  d.OffsetStudsV=sin(t*.84)
 end)
 print("[Lagoon] Caustic field ready")
end
local function grounding()
 local n=64
 local img=assert(Assets:CreateEditableImage({Size=Vector2.new(n,n)}))
 local b=buffer.create(n*n*4)
 for i=0,n*n-1 do
  local r=((i%n-31.5)/32)^2+((math.floor(i/n)-31.5)/32)^2
  buffer.writeu32(b,i*4,0x003B280C)
  buffer.writeu8(b,i*4+3,math.floor(204*math.max(0,1-r)^2))
 end
 img:WritePixelsBuffer(Vector2.zero,img.Size,b)
 local function shade(pos,width,length,fade)
  local h=part(pos,V(width,.02,length),rgb(4,27,38),1)
  local decal=make("Decal",{Face=Enum.NormalId.Top,Transparency=fade},h)
  decal.ColorMapContent=Content.fromObject(img)
  return h,decal
 end
 local h,d=shade(V(0,.35,0),4.4,2.54,.33)
 local feet={shade(V(0,.35,0),1.67,1.81,.24),(shade(V(0,.35,0),1.67,1.81,.24))}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace.Shelf,workspace.Sand}
 Run.RenderStepped:Connect(function()
  local c=game.Players.LocalPlayer.Character
  if not c or not c.PrimaryPart then return end
  local root=c.PrimaryPart
  local hit=workspace:Raycast(root.Position,V(0,-12,0),params)
  if not hit then return end
  local alpha=math.clamp((hit.Distance-3)*.24,0,.66)
  d.Transparency=.37+alpha*.89
  local y=hit.Position.Y+.017
  h.CFrame=C(root.Position.X+.21,y,root.Position.Z+.08)*root.CFrame.Rotation
  for j,v in feet do
   local leg=c:FindFirstChild(j==1 and "Right Leg" or "Left Leg")
   if not leg then continue end
   local pt=leg.CFrame:PointToWorldSpace(V(0,-1,0))
   v.CFrame=C(pt.X,y+.009,pt.Z)*root.CFrame.Rotation
   v.Decal.Transparency=math.clamp(.31+(pt.Y-y)*1.26,.29,1)
  end
 end)
 local objects=workspace:WaitForChild("The sunlit shelf")
 local function tree(p)
  if not p:IsA("MeshPart") then return end
  if (p.Name:match("Reef") or p.Name=="Guardian" or p.Name=="Column" or p.Name=="Anemone" or p.Name:match("Plate")) and p.Position.Y<p.Size.Y*.61 then
   local size=math.max(1.8,p.Size.X*1.75)
   local q=shade(V(p.Position.X,.0035,p.Position.Z),size,p.Size.Z*1.92,.47)
   q.Orientation=V(0,p.Orientation.Y,0)
  end
 end
 objects.ChildAdded:Connect(tree)
 for _,p in objects:GetChildren() do tree(p) end
 print("[Lagoon] Contact shadows ready")
end
local function surface()
 local streams={}
 for _,spot in {V(-9,0,-7),V(10,0,-12),V(-4,0,-26),V(18,0,-37),V(-23,0,-42),V(16,0,18),V(-24,0,5),V(1,0,27),V(9,0,-66),V(-37,0,-60),V(33,0,-85)} do
  for j=1,4 do
   local offset=spot+V(rnd:NextNumber(-4,5),0,rnd:NextNumber(-4,4))
   local start=attachment(offset+V(11,37,5))
   local finish=attachment(offset)
   local size=rnd:NextNumber(.51,3.4)
   for i=1,3 do
    local a=.983-.005*j
    make("Beam",{Attachment0=start,Attachment1=finish,Width0=size*.64*i,Width1=size*1.61*i,Transparency=NumberSequence.new({key(0,a-.029),key(.6,a),key(1,1)}),Color=ColorSequence.new(rgb(221,255,243)),LightEmission=.89,LightInfluence=0,FaceCamera=true},start)
   end
   table.insert(streams,{start,offset})
  end
 end
 local snow=part(V(0,5,0),V(57,26,57),rgb(0,0,0),1)
 make("ParticleEmitter",{Texture="rbxasset://textures/particles/sparkles_main.dds",Size=NumberSequence.new(.094,.034),Transparency=NumberSequence.new({key(0,1),key(.29,.23),key(.71,.41),key(1,1)}),Lifetime=NumberRange.new(4,8),Rate=82,VelocitySpread=80,Speed=NumberRange.new(.11,.57),Acceleration=V(.13,.013,0),LightEmission=.64},snow)
 local bubbles={}
 for _,p in {V(-8,.21,-10),V(12,.27,-21),V(5,.12,7),V(-22,.1,-24),V(11,.19,-50),V(24,.5,-95),V(-19,.1,31)} do
  for i=1,13 do
   local r=rnd:NextNumber(.047,.29)
   local ball=part(p,V(r,r,r),rgb(190,247,253),.58,Enum.Material.Glass)
   ball.Shape=Enum.PartType.Ball ball.Reflectance=.37
   table.insert(bubbles,{ball,p,rnd:NextNumber(0,21),rnd:NextNumber(.95,2.34)})
  end
 end
 local t=0
 Run.Heartbeat:Connect(function(dt)
  t+=dt
  snow.Position=workspace.CurrentCamera.CFrame.Position
  for i,v in streams do v[1].Position=V(1.52*sin(t*.46+i),0,1.07*cos(t*.36+i)) end
  for i,v in bubbles do
   local y=(t*v[4]+v[3])%23
   v[1].Position=v[2]+V(.47*cos(i+1.16*t)+.091*y,y,.41*sin(.91*t+i))
  end
 end)
end
return function()
 local top=light()
 surface()
 seawater()
 task.spawn(function()
  local ok,why=pcall(grounding)
  if not ok then warn("[Lagoon] Ground shadows",why) end
 end)
 task.spawn(function()
  local ok,why=pcall(patches,top)
  if not ok then warn("[Lagoon] Caustics",why) end
 end)
 return dust
end
