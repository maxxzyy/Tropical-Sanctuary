local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local reset=RS:WaitForChild("Return")
Players.CharacterAutoLoads=false
workspace.Gravity=52
workspace.Sand.Material=Enum.Material.Sand
local starting={}
local function arrive(p)
 if p.Parent~=Players or starting[p] then return end
 starting[p]=true
 local ok,body=pcall(function()
  local description=Players:GetHumanoidDescriptionFromUserIdAsync(p.UserId)
  -- Classic animation and proportions, keep compatible hats and classic clothing
  description.Head=0 description.Torso=0 description.LeftArm=0 description.RightArm=0
  description.RightLeg=0 description.LeftLeg=0
  description:SetAccessories({},false)
  return Players:CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R6)
 end)
 if not ok then
  warn("[Lagoon] Using the local R6 diver",body)
  local d=Instance.new("HumanoidDescription")
  d.TorsoColor=Color3.fromRGB(38,76,81) d.LeftLegColor=d.TorsoColor d.RightLegColor=d.TorsoColor
  body=Players:CreateHumanoidModelFromDescriptionAsync(d,Enum.HumanoidRigType.R6)
 end
 if not p.Parent then body:Destroy() return end
 body.Name=p.Name
 local h=body.Humanoid
 h.AutoRotate=false h.WalkSpeed=6.4 h.UseJumpPower=true h.JumpPower=19.6
 h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
 h:SetStateEnabled(Enum.HumanoidStateType.Swimming,false)
 local root=body.HumanoidRootPart
 body.PrimaryPart=root
 body:PivotTo(CFrame.new(0,3.44,0))
 body.Parent=workspace
 p.Character=body
 starting[p]=nil
 print("[Lagoon] Arrived",h.RigType)
 h.Died:Once(function()
  task.wait(2.5)
  if p.Character==body then body:Destroy() arrive(p) end
 end)
end
reset.OnServerEvent:Connect(function(p)
 local body=p.Character
 if body and body.PrimaryPart then
  body:PivotTo(CFrame.new(0,3.47,0))
  body.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
  body.PrimaryPart.AssemblyAngularVelocity=Vector3.zero
 end
end)
Players.PlayerAdded:Connect(arrive)
for _,p in Players:GetPlayers() do task.spawn(arrive,p) end
Players.PlayerRemoving:Connect(function(p) starting[p]=nil end)
