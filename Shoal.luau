local Run=game:GetService("RunService")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rng=Random.new(412)
local sin,cos,abs=math.sin,math.cos,math.abs
local function bend(reef)
 for _,species in {"Tang","Butterfly","Clown","Shark","Whale"} do
  local speed=({Tang=11,Butterfly=8,Clown=12,Shark=3.3,Whale=1.32})[species]
  local axis=species=="Whale" and Vector3.yAxis or Vector3.zAxis
  reef.animate(species,function(p)
   if p.X>.17 then return end
   local displacement=axis*(.18*(.17-p.X)^1.65)
   return function(t) return p+displacement*sin(t*speed+p.X*2.2) end
  end)
 end
 for _,species in {"Turtle","Manta"} do
  local ray=species=="Manta"
  reef.animate(species,function(p)
   local s=abs(p.Z)
   if s<.55 then return end
   local k=(s-.55)*(ray and .59 or .84)
   return function(t)
    local u=t*(ray and 2.01 or 2.94)-s*1.43+p.X
    return p+V(.12*k*cos(u),k*sin(u),-p.Z*.055*sin(u)^2)
   end
  end)
 end
 reef.animate("Jelly",function(p)
  return function(t)
   local k=sin(t*3.1)
   return p*V(1+.13*k,1-.095*k,1+.13*k)+V(.15*math.min(0,p.Y)*sin(t*2.4+p.Y*2),0,.081*sin(t*2+p.Y))
  end
 end)
 reef.animate("Octopus",function(p)
  if p.Y>.34 then return end
  local k=math.max(0,p.Magnitude-.26)
  return function(t) return p+V(.11*k*sin(3*t+p.Z*3),.089*k*(1+cos(t*3+p.X*3)),.14*k*cos(t*3+p.Z*3)) end
 end)
 reef.animate("Crab",function(p)
  if abs(p.Z)<.36 then return end
  return function(t) return p+V(.046*sin(t*10+p.X*9),.035*(1+sin(11*t+p.X*8+p.Z)),0) end
 end)
end
return function(reef)
 bend(reef)
 local all={}
 local function group(name,n,x,y,z,r,h,s,w,phase)
  local home=V(x,y,z)
  local neighbors={}
  local bottom=name=="Octopus" or name=="Crab"
  local drift=name=="Jelly"
  local function path(t,i)
   local a=t*w+phase+i*.14
   local o=neighbors[i].offset
   return home+V(r*sin(a),bottom and 0 or h*sin(a*2+i*.82),r*(drift and .4 or .64)*cos(a))+o
  end
  for i=1,n do
   local offset=V(0,0,0)
   if n>1 then
    local range=math.sqrt(n)*.86
    offset=rng:NextUnitVector()*rng:NextNumber(.26,range)*V(1,.56,1)
   end
   local fish={offset=offset}
   neighbors[i]=fish
   local p=path(0,i)
   local part,shift=reef.animal(name,s*rng:NextNumber(.86,1.09),p)
   if not part then return end
   local velocity=(path(.06,i)-p)/.06
   local startled=0
   local outward=V(0,0,0)
   fish.pos=p
   table.insert(all,function(t,dt,player,probe)
    local dest=path(t,i)
    local goal=(path(t+.07,i)-dest)/.07
    local d=p-player
    if n>1 and not drift then
     if d.Magnitude<5.3 then
      startled=1
      outward=d.Unit*6.2+V(0,3.4,0)
     end
     startled=math.max(0,startled-dt*.92)
     for _,b in neighbors do
      if fish~=b then
       local v=p-b.pos
       if v.Magnitude<1.87 then goal+=v*((1.87-v.Magnitude)*1.38) end
      end
     end
     if probe and velocity.Magnitude>.1 then
      local wall=workspace:Raycast(p,velocity.Unit*3.1,probe)
      if wall then outward=wall.Normal*4+V(0,3,0) startled=.78 end
     end
    end
    goal+=(dest-p)*(.77-.4*startled)+outward*startled
    velocity=velocity:Lerp(goal,1-math.exp(-dt*(startled>0 and 5 or 2.9)))
    p+=velocity*dt
    if n>1 and p.Y<.92 then p=V(p.X,.92,p.Z) end
    fish.pos=p
    local yaw=math.atan2(-velocity.Z,velocity.X)
    local pitch=math.clamp(math.atan2(velocity.Y,math.sqrt(velocity.X^2+velocity.Z^2)),-.44,.44)
    if drift or bottom then yaw=phase+.18*sin(t*.3+i) pitch=0 end
    part.CFrame=C(p)*A(0,yaw,0)*A(bottom and 0 or .076*sin(t*1.4+i),0,pitch)*shift
   end)
  end
 end
 group("Tang",13,0,4.2,-18,9,1.14,.77,.39,-.93)
 group("Tang",10,-19,7,19,16,1.4,.74,-.32,1.2)
 group("Tang",9,28,5,-63,12,1.45,.72,.32,1.5)
 group("Butterfly",8,7.8,4.5,-14,5,1.23,.66,-.53,2.6)
 group("Butterfly",10,-24,6.5,-43,12,1.81,.72,.36,.85)
 group("Butterfly",7,37,6,5,8,1.4,.76,-.43,1.3)
 for _,p in {{-9,-9},{11,-12},{-14,0},{9,-29},{-10,-24},{-4,-62},{29,-36},{42,-13}} do
  group("Clown",4,p[1],2.19,p[2],1.89,.58,.56,.81,p[1])
 end
 group("Turtle",1,0,6,-9,9,1.34,1.58,-.191,2.15)
 group("Turtle",1,19,8,-58,17,2.57,1.88,.165,.4)
 group("Manta",1,0,9,-16,18,1.36,2.28,.16,-.69)
 group("Manta",1,2,15,18,35,3,2.98,-.122,.33)
 group("Whale",1,0,25,-15,51,1.73,16.8,.102,2.61)
 group("Shark",1,10,12,-12,30,1.4,4.38,-.17,1.4)
 group("Jelly",4,-13,6,-15,2,.9,1.02,.37,3.2)
 group("Jelly",7,26,5,-93,4,1.33,1.7,.28,1)
 group("Jelly",6,23,8,22,4,1.48,1.16,.21,.8)
 group("Octopus",1,-6,.07,-10,.82,0,1.17,.42,-.8)
 group("Octopus",1,32,.08,-87,1.3,0,1.3,.37,.23)
 for _,p in {{7,-9},{-4,-15},{-9,10},{6,-32},{16,5},{-9,-54},{25,-85}} do
  group("Crab",1,p[1],.04,p[2],1.86,0,.83,.72,p[1])
 end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace:WaitForChild("Shelf")}
 local t,frame=0,0
 print("[Lagoon] Swimming",#all)
 Run.Heartbeat:Connect(function(dt)
  dt=math.min(dt,.066)
  t+=dt frame+=1
  local c=game.Players.LocalPlayer.Character
  local position=c and c.PrimaryPart and c.PrimaryPart.Position or V(0,3,0)
  for i,update in all do update(t,dt,position,(i+frame)%10==0 and params) end
 end)
end
