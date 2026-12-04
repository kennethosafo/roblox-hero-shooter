local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("HeroMovement")
local defaults = require(folder.MovementConfig)
local Query = require(folder.MovementQuery)
local Posture = require(folder.HeroPosture)
local settings = folder:WaitForChild("Settings")
local remote = folder:WaitForChild("Intent")
local states = {}
local function config()
 local c = table.clone(defaults)
 for key, default in defaults do
  local value = settings:GetAttribute(key)
  if type(value) == "number" and value == value and value > 0 and value < 500 then c[key] = value else c[key] = default end
 end
 return c
end
local function setState(s, name)
 if s.state=="Slide" and name~="Slide" then s.lastSlide=os.clock() end
 s.state = name
 s.character:SetAttribute("MovementState", name)
 local crouched = name == "Crouch" or name == "Slide"
 s.h.HipHeight = crouched and math.max(0, s.hip - Posture.hipDrop(s.character,name)) or s.hip
end
local function setup(player, character)
 local h = character:WaitForChild("Humanoid", 10)
 local root = character:WaitForChild("HumanoidRootPart", 10)
 if not h or not root or player.Character ~= character then return end
 local c = config()
 local s = {character=character,h=h,root=root,hip=h.HipHeight,state="Walk",lastSlide=-100,
  tokens=12,tokenTime=os.clock(),lastGround=-100,groundY=root.Position.Y - Query.standHeight(h,root,h.HipHeight),
  lastPosition=root.Position,lastSample=os.clock(),spawned=os.clock(),slideEnd=0}
 states[player] = s
 root.CustomPhysicalProperties=PhysicalProperties.new(.7,0,0,100,100)
 h:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
 h.UseJumpPower = true; h.JumpPower = c.JumpVelocity; h.WalkSpeed = c.WalkSpeed
 character:SetAttribute("StandingHipHeight", s.hip)
 setState(s, "Walk")
end
Players.PlayerAdded:Connect(function(player)
 player.CharacterAdded:Connect(function(ch) setup(player,ch) end)
 if player.Character then task.spawn(setup,player,player.Character) end
end)
for _, player in Players:GetPlayers() do
 player.CharacterAdded:Connect(function(ch) setup(player,ch) end)
 if player.Character then task.spawn(setup,player,player.Character) end
end
Players.PlayerRemoving:Connect(function(p) states[p]=nil end)
remote.OnServerEvent:Connect(function(player,action,direction)
 if player:GetAttribute('SessionPhase') and player:GetAttribute('SessionPhase')~='Match'then return end
 local s=states[player]
 if not s or s.h.Health<=0 or s.character~=player.Character then return end
 local now=os.clock();s.tokens=math.min(12,s.tokens+(now-s.tokenTime)*10);s.tokenTime=now
 if s.tokens<1 then return end;s.tokens-=1
 local c=config()
 if s.character:GetAttribute("MovementState")=="Zipline" or s.character:GetAttribute("GrappleAnchor")then return end
 if action=="Slide" then
  if s.character:GetAttribute("UsingSupply") then return end
  local floor=Query.ground(s.character,Query.standHeight(s.h,s.root,s.h.HipHeight)+.65)
  if s.state=="Slide" or not floor or floor.Normal.Y<.65 or s.root.AssemblyLinearVelocity.Y>4 or now-s.lastSlide<c.SlideCooldown then return end
  if Query.flat(s.root.AssemblyLinearVelocity).Magnitude<c.SlideMinSpeed-2 then return end
  s.lastSlide=now;s.slideEnd=now+c.SlideDuration;setState(s,"Slide")
 elseif action=="Walk" or action=="Sprint" or action=="Crouch" then
  if (action=="Walk" or action=="Sprint") and not Query.canStand(s.character,s.hip) then setState(s,"Crouch");return end
  if action=="Sprint" and (s.character:GetAttribute("UsingSupply") or s.character:GetAttribute("WeaponAiming")==true or workspace:GetServerTimeNow()<(s.character:GetAttribute("WeaponFiringUntil") or 0)) then action="Walk" end
  setState(s,action)
 end
end)
local accumulator=0
RunService.Heartbeat:Connect(function(dt)
 accumulator+=dt
 if accumulator<0.1 then return end
 accumulator=0
 local now=os.clock()
 local c=config()
 for _,s in states do
  if not s.root.Parent or not s.h.Parent then continue end
  if s.h.Health<=0 then continue end
  if s.character:GetAttribute("MovementState")=="Zipline" then
   s.lastPosition=s.root.Position;s.lastSample=now;continue
  end
  if s.state=="Sprint" and (s.character:GetAttribute("UsingSupply") or s.character:GetAttribute("WeaponAiming")==true or workspace:GetServerTimeNow()<(s.character:GetAttribute("WeaponFiringUntil") or 0)) then setState(s,"Walk") end
  if s.state=="Slide" and now>s.slideEnd then setState(s,"Crouch") end
  local speed = c.WalkSpeed
  if s.state=="Sprint" then speed=c.SprintSpeed elseif s.state=="Crouch" then speed=c.CrouchSpeed elseif s.state=="Slide" then speed=0 end
  if s.state=="Walk" and s.character:GetAttribute("WeaponAiming")==true then speed*=c.ADSMoveScale end
  if s.character:GetAttribute("UsingSupply") then
   speed=math.min(speed,c.WalkSpeed)
   local v=s.root.AssemblyLinearVelocity;local flat=Query.flat(v)
   if flat.Magnitude>c.WalkSpeed then flat=flat.Unit*c.WalkSpeed;s.root.AssemblyLinearVelocity=Vector3.new(flat.X,v.Y,flat.Z) end
  end
  s.h.WalkSpeed=speed;s.h.JumpPower=c.JumpVelocity
  -- Broad prototype sanity guard; not a complete production anti-cheat.
  local interval=now-s.lastSample
  if not s.root.Anchored and now-s.spawned>2 and interval>0 then
   local limit=c.SlideMaxSpeed+8
   if workspace:GetServerTimeNow()<(s.character:GetAttribute('GrappleMomentumUntil')or 0)then limit=math.max(limit,require(game.ReplicatedStorage.HeroAbilities.VectorConfig).Grapple.SpeedCap+8)end
   local delta=Query.flat(s.root.Position-s.lastPosition)
   if delta.Magnitude > limit*interval+8 then
    s.root.CFrame=CFrame.new(s.lastPosition)*s.root.CFrame.Rotation
    s.root.AssemblyLinearVelocity=Vector3.zero
    s.character:SetAttribute("MovementCorrectionAt",workspace:GetServerTimeNow())
   end
   local v=s.root.AssemblyLinearVelocity
   if Query.flat(v).Magnitude > limit then
    local flat=Query.flat(v).Unit*limit;s.root.AssemblyLinearVelocity=Vector3.new(flat.X,v.Y,flat.Z)
   end
  end
  s.lastPosition=s.root.Position;s.lastSample=now
 end
end)
-- Optional live tuning, server-only and fail-soft. Studio Settings attributes always work.
task.spawn(function()
 if settings:GetAttribute("UseExperienceConfig")~=true then return end
 local ok, snapshot=pcall(function() return game:GetService("ConfigService"):GetConfigAsync() end)
 if not ok then return end
 local function apply()
  for key in defaults do
   local value=snapshot:GetValue("Movement_"..key)
   if type(value)=="number" and value>0 and value<500 then settings:SetAttribute(key,value) end
  end
 end
 apply()
 snapshot.UpdateAvailable:Connect(function() snapshot:Refresh();apply() end)
end)
