-- Local six-joint animation. The stance half of the cycle is linear in
-- distance, the recovery half uses a smooth return arc with toe clearance.
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=game:GetService("Players").LocalPlayer
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos,max,clamp=math.pi,math.sin,math.cos,math.max,math.clamp
local function ease(rate,dt) return 1-math.exp(-dt*rate) end
local function wrap(x) return (x+pi)%(2*pi)-pi end
local function idleGui()
 local gui=game:GetService("StarterGui")
 pcall(function() gui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
end
idleGui()
local dust=function() end
local cam=workspace.CurrentCamera
local yaw,tilt,range=0,.118,12.2
local az,el,zoom=0,.118,12.2
local cinematic,drag=false,false
local focus=V(0,3.32,0)
local current
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={workspace:WaitForChild("Shelf"),workspace:WaitForChild("Sand")}
local function again()
 yaw,az,tilt,el,zoom,range=0,0,.118,.118,12.2,12.2
 cinematic=false
 if current then current.face=0 current.phase=0 current.stride=0 end
 focus=V(0,3.32,0)
 RS:WaitForChild("Return"):FireServer()
end
UIS.InputBegan:Connect(function(i,g)
 if i.UserInputType==Enum.UserInputType.MouseButton2 then
  drag=true cinematic=false
  UIS.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition
 end
 if g or UIS:GetFocusedTextBox() then return end
 if i.KeyCode==Enum.KeyCode.F then cinematic=not cinematic end
 if i.KeyCode==Enum.KeyCode.R then again() end
end)
UIS.InputEnded:Connect(function(i)
 if i.UserInputType==Enum.UserInputType.MouseButton2 then drag=false UIS.MouseBehavior=Enum.MouseBehavior.Default end
end)
UIS.InputChanged:Connect(function(i)
 if i.UserInputType==Enum.UserInputType.MouseMovement and drag then
  yaw-=i.Delta.X*.0054
  tilt=clamp(tilt+i.Delta.Y*.0046,-1.15,1.22)
 elseif i.UserInputType==Enum.UserInputType.MouseWheel then
  range=clamp(range-i.Position.Z*1.48,4.8,26)
 end
end)
Run:BindToRenderStep("Shell camera",Enum.RenderPriority.Camera.Value+3,function(dt)
 cam=workspace.CurrentCamera
 cam.CameraType=Enum.CameraType.Scriptable
 if cinematic then yaw+=dt*.28 end
 if drag then UIS.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition end
 az+=wrap(yaw-az)*ease(16,dt) el+=(tilt-el)*ease(15,dt)
 zoom+=((cinematic and 15 or range)-zoom)*ease(7,dt)
 cam.FieldOfView+=((cinematic and 48 or 61)-cam.FieldOfView)*ease(5,dt)
 if current and current.root.Parent then
  local p=current.root.Position
  local target=V(p.X,p.Y+.18,p.Z)
  focus=focus:Lerp(target,ease(16,dt))
 end
 local offset=(A(0,az,0)*A(-el,0,0)).ZVector*zoom
 if offset.Y+focus.Y<.78 then offset=V(offset.X,.78-focus.Y,offset.Z) end
 local hit=workspace:Raycast(focus,offset,params)
 if hit then offset=offset.Unit*max(.72,hit.Distance-.38) end
 cam.CFrame=CFrame.lookAt(focus+offset,focus)
 cam.Focus=C(focus)
end)
local function poseJoint(j,cf)
 local r=j.C0.Rotation
 j.Transform=r:Inverse()*cf*r
end
local function enter(body)
 local h=body:WaitForChild("Humanoid")
 local root=body:WaitForChild("HumanoidRootPart")
 local torso=body:WaitForChild("Torso")
 local function disable(a)
  if a.Name=="Animate" and a:IsA("LocalScript") then a.Enabled=false end
  if a:IsA("Sound") and a.Name~="Sound" then a.Volume=0 end
 end
 body.DescendantAdded:Connect(disable)
 for _,v in body:GetDescendants() do disable(v) end
 local animator=h:FindFirstChildOfClass("Animator")
 if animator then for _,tr in animator:GetPlayingAnimationTracks() do tr:Stop(0) end end
 local joints={root:WaitForChild("RootJoint"),torso:WaitForChild("Neck"),torso:WaitForChild("Right Hip"),torso:WaitForChild("Left Hip"),torso:WaitForChild("Right Shoulder"),torso:WaitForChild("Left Shoulder")}
 h.AutoRotate=false
 h.UseJumpPower=true h.JumpPower=19.6
 h:SetStateEnabled(Enum.HumanoidStateType.Swimming,false)
 cam.CameraSubject=h
 current={h=h,root=root,j=joints,face=0,turn=0,phase=0,stride=0,run=0,dir=V(0,0,-1),air=0,land=0,fall=0,time=0,last=root.Position}
 idleGui()
 print("[Lagoon] Custom walk ready",#joints)
end
player.CharacterAdded:Connect(enter)
if player.Character then task.spawn(enter,player.Character) end
local function key(k) return UIS:IsKeyDown(k) and 1 or 0 end
Run.PreSimulation:Connect(function(delta)
 local a=current
 if not a or not a.root.Parent or a.h.Health<=0 then return end
 local dt=math.min(.08,delta)
 local root,h=a.root,a.h
 a.time+=dt
 local t=a.time
 local v=root.AssemblyLinearVelocity
 local m=h.MoveDirection
 local sprint=max(key(Enum.KeyCode.LeftShift),key(Enum.KeyCode.RightShift))
 local sp=V(v.X,0,v.Z).Magnitude
 local input=m.Magnitude>.05
 local on=h.FloorMaterial~=Enum.Material.Air
 local travel=(root.Position-a.last)*V(1,0,1)
 a.last=root.Position
 local turn=key(Enum.KeyCode.Q)-key(Enum.KeyCode.E)
 local rotate=0
 if turn~=0 then
  rotate=turn*dt*2.23
  yaw+=rotate
 elseif input and not cinematic then
  rotate=clamp(wrap(az-a.face)*ease(9.5,dt),-dt*5.9,dt*5.9)
 end
 a.face+=rotate
 a.turn+=(rotate/max(dt,.002)*.165-a.turn)*ease(10,dt)
 root.CFrame=C(root.Position)*A(0,a.face,0)
 root.AssemblyAngularVelocity=Vector3.zero
 local dir=A(0,-a.face,0):VectorToWorldSpace(m)
 if input then a.dir=a.dir:Lerp(dir,ease(16,dt)) end
 a.run+=((input and sprint or 0)-a.run)*ease(5.8,dt)
 h.WalkSpeed=(6.5+4.29*a.run)*(1-.21*max(0,a.dir.Z)-.12*math.abs(a.dir.X))
 local stride=clamp(sp/5.7,0,1)
 a.stride+=(max(stride,math.abs(a.turn)*.48)-a.stride)*ease(input and 12 or 9,dt)
 if on and a.fall< -6 then
  a.land=clamp(-a.fall/17,.3,1)
  dust(root.Position-V(0,2.92,0),true)
 end
 a.fall=on and 0 or v.Y
 a.air+=((on and 0 or 1)-a.air)*ease(12,dt)
 a.land*=math.exp(-dt*7.64)
 local air=a.air
 local k=a.stride*(1-air)
 local r=a.run
 local dist=math.min(travel.Magnitude,dt*13)
 local before=a.phase
 local length=(4.18+1.07*r)*(1-.31*math.abs(a.dir.X))
 a.phase=(a.phase+(on and (dist+math.abs(rotate)*.71)/length or 0))%1
 if on and k>.27 and (a.phase<before or (a.phase>=.5 and before<.5)) then
  local side=a.phase>=.5 and -1 or 1
  local p=root.CFrame:PointToWorldSpace(V(side*.52,0,0)+a.dir*.84)
  local floor=workspace:Raycast(p,V(0,-3.68,0),params)
  if floor then dust(floor.Position+V(0,.055,0),false) end
 end
 local phase=a.phase*2*pi
 local breathe=sin(2.13*t)
 local twist=cos(phase-.24)*k
 local lateral=sin(phase-.22)*k
 local forward=-a.dir.Z
 local sway=(.098-.03*r)*lateral
 local rise=.017*breathe*(1-k)-(.048+.046*r)*k-(.064+.069*r)*cos(2*phase-.49)*k-.19*a.land
 local lean=-.047-.12*k*forward-.14*r-.28*a.land+.067*air
 local roll=-.045*lateral-.106*a.turn-.081*k*a.dir.X
 local yawBody=(.126+.085*r)*twist*forward+.15*a.turn
 local trunk=C(sway,rise,0)*A(lean,yawBody,roll)
 poseJoint(a.j[1],trunk)
 poseJoint(a.j[2],A(-lean*.74+.017*sin(2.13*t-.43)-.073*air,-.72*yawBody+.26*a.turn-.19*k*a.dir.X+.044*sin(t*.84)*(1-k),-.76*roll))
 for i=1,2 do
  local side=i==1 and 1 or -1
  local u=(a.phase+(i-1)*.5)%1
  local x=u<.5 and (1-4*u) or -cos(2*pi*(u-.5))
  local lift=u<.5 and 0 or sin(2*pi*(u-.5))^1.6
  local z=forward*x*length*.25*k
  local ax=math.asin(clamp(z*.5,-.76,.76))
  local outward=math.max(0,side*x*a.dir.X)*k
  local sideways=.33*side*outward
  local twistleg=side*.042-.14*k*a.dir.X+.078*a.turn
  local jump=air*(side*.353+clamp(v.Y*.011,-.22,.22))
  local footY=(.26+.16*r)*lift*k+(.13+.09*side)*air
  -- Express the desired leg in root space, then undo all torso movement.
  -- The lowest corner of the rigid R6 boot rests on the floor during stance.
  local rotation=A(0,twistleg,0)*A(ax+jump,0,sideways)
  local sole=.494*(math.abs(rotation.XVector.Y)+math.abs(rotation.ZVector.Y))
  local foot=C((.505+.65*outward)*side,-2.993+footY+sole,-z-.48*jump+.096*side*math.abs(a.dir.X)*k)
  local leg=foot*rotation*C(0,1,0)
  local hip=a.j[2+i]
  hip.Transform=hip.C0:Inverse()*trunk:Inverse()*leg*hip.C1
  local arm=-side*(.393+.27*r)*cos(phase-.38)*k*forward
  local open=side*(.104+.037*breathe+.094*k+.24*air+.163*a.land)
  poseJoint(a.j[4+i],A(arm+.045+.039*sin(t*2.13-.31)-side*.3*air+.23*r,-.31*yawBody,open-.094*a.dir.X*k))
 end
end)
local function boot()
 dust=require(RS:WaitForChild("Tides"))()
 local reef=require(RS:WaitForChild("Coral"))
 reef.open()
 reef.outfit()
 require(RS:WaitForChild("Shoal"))(reef)
end
boot()
