local A={States={},Decoys={}}
local Players=game:GetService('Players');local Run=game:GetService('RunService')
local F=game.ReplicatedStorage:WaitForChild('HeroAbilities');local C=require(F.EchoConfig)
local world;local started=false;local random=Random.new()
local function now()return workspace:GetServerTimeNow()end
local function friendly(a,b)return a==b or(a and b and not a.Neutral and not b.Neutral and a.Team==b.Team)end
local function root(c)return c and c:FindFirstChild('HumanoidRootPart')end
local function params(owner)
 local r=RaycastParams.new();r.FilterType=Enum.RaycastFilterType.Exclude
 local skip={world,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities'),workspace:FindFirstChild('VanguardAbilities')}
 for _,p in Players:GetPlayers()do if p.Character then table.insert(skip,p.Character)end end
 r.FilterDescendantsInstances=skip;return r
end
local function publish(p,s)
 local c=p.Character;if c then c:SetAttribute('EchoTacticalAt',s.TacticalAt);c:SetAttribute('EchoUltimateAt',s.UltimateAt)end
end
local function remove(d)
 A.Decoys[d.Model]=nil;if d.Model.Parent then d.Model:Destroy()end
 local s=A.States[d.Owner];if s and s.Tactical==d then s.Tactical=nil end
end
function A.clear(p)
 for _,d in A.Decoys do if d.Owner==p then remove(d)end end
end
local function valid(p)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 local ws=require(game.ServerScriptService.HeroWeaponService).States[p]
 return A.States[p]and c and c:GetAttribute('HeroId')=='Echo'and h and h.Health>0 and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and c:GetAttribute('MovementState')~='Zipline'and not(ws and ws.Reloading)and root(c)and c
end
local function clean(copy)
 for _,v in copy:GetDescendants()do
  if v:IsA('LuaSourceContainer')or v:IsA('BillboardGui')or v:IsA('SurfaceGui')or v:IsA('ProximityPrompt')or v:IsA('Sound')or v:IsA('Highlight')then v:Destroy()
  elseif v:IsA('BasePart')then v.Anchored=false;v.CanCollide=false;v.CanTouch=false;v.Massless=true;v.AssemblyLinearVelocity=Vector3.zero;v.AssemblyAngularVelocity=Vector3.zero;v.LocalTransparencyModifier=0;v.CanQuery=v.Parent==copy and v.Name~='HumanoidRootPart'
  end
 end
end
local Holding=require(game.ReplicatedStorage.HeroWeapons.CharacterHolding)
local Handling=require(game.ReplicatedStorage.HeroWeapons.WeaponHandling)
local function appearance(d)
 local original=d.Source:FindFirstChild('EquippedWeapon')
 if original~=d.WeaponSource then
  local old=d.Model:FindFirstChild('EquippedWeapon');if old then old:Destroy()end
  d.WeaponSource=original
  if original and original.PrimaryPart then
   local prop=original:Clone();local hand=d.Model.RightHand
   for _,v in prop:GetDescendants()do
    if v:IsA('JointInstance')or v:IsA('WeldConstraint')then
     if v.Name=='WeaponHold'or(v.Part0 and not v.Part0:IsDescendantOf(prop))or(v.Part1 and not v.Part1:IsDescendantOf(prop))then v:Destroy()end
    elseif v:IsA('BasePart')then v.Anchored=false;v.Massless=true;v.CanCollide=false;v.CanQuery=false;v.CanTouch=false;v.LocalTransparencyModifier=0
    elseif v:IsA('LuaSourceContainer')or v:IsA('Sound')then v:Destroy()end
   end
   local grip=prop.PrimaryPart:FindFirstChild('GripPoint');local contact=Handling.contact(hand)*(grip and grip.CFrame:Inverse()or CFrame.identity)
   prop:PivotTo(hand.CFrame*contact)
   local motor=Instance.new('Motor6D');motor.Name='DecoyWeaponHold';motor.Part0=hand;motor.Part1=prop.PrimaryPart;motor.C0=contact;motor.Parent=prop.PrimaryPart;prop.Parent=d.Model
  end
 end
 for _,key in {'UsingSupply','SupplyEnds','FragEquipped'}do d.Model:SetAttribute(key,d.Mimic and d.Source:GetAttribute(key)or nil)end
 Holding.syncItem(d.Model)
end
local function create(p,kind,forward)
 local c=p.Character;local r=root(c);c.Archivable=true;local copy=c:Clone();clean(copy)
 copy.Name=p.Name;copy:SetAttribute('EchoDecoy',true);copy:SetAttribute('OwnerId',p.UserId);copy:SetAttribute('DecoyKind',kind);copy:SetAttribute('Mimicking',false);copy:SetAttribute('WeaponTarget',false)
 for _,key in {'UsingSupply','SupplyEnds','FragEquipped','WeaponFiringUntil','VanguardAim','AbilityLeftGrip'}do copy:SetAttribute(key,nil)end
 local old=copy:FindFirstChild('HeldActionItem');if old then old:Destroy()end
 local gun=copy:FindFirstChild('EquippedWeapon');if gun then gun:Destroy()end
 local h=copy:FindFirstChildOfClass('Humanoid');h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;h.AutoRotate=false;h.BreakJointsOnDeath=false
 local animator=h:FindFirstChildOfClass('Animator');if animator then animator:Destroy()end
 copy.PrimaryPart=copy.HumanoidRootPart;copy.PrimaryPart.Anchored=true
 copy:PivotTo(CFrame.lookAt(r.Position,r.Position+forward));copy.Parent=world
 local cfg=kind=='Tactical'and C.Tactical or C.Ultimate
 local d={Model=copy,Owner=p,Source=c,Kind=kind,Forward=forward,Ends=now()+cfg.Duration,Travel=0,Speed=cfg.Speed,Distance=cfg.Distance,LastOwner=r.Position,VerticalSpeed=0,RootHeight=(c:GetAttribute('StandingHipHeight')or h.HipHeight)+r.Size.Y*.5}
 copy:SetAttribute('DecoyEnds',d.Ends);copy:SetAttribute('DecoyVelocity',Vector3.zero);A.Decoys[copy]=d;appearance(d);return d
end
function A.handle(p,action,data)
 if p:GetAttribute('SessionPhase') and p:GetAttribute('SessionPhase')~='Match'then return false,'Not in a match' end
 local c=valid(p);if not c then return false end
 local s=A.States[p];local time=now();if time<(s.NextInput or 0)then return false end;s.NextInput=time+.12
 local r=root(c)
 if action=='Tactical'and time>=s.TacticalAt then
  if s.Tactical then remove(s.Tactical)end
  local d=r.CFrame.LookVector;d=Vector3.new(d.X,0,d.Z);if d.Magnitude<.01 then return false end
  s.Tactical=create(p,'Tactical',d.Unit);s.TacticalAt=time+C.Tactical.Cooldown;publish(p,s);return true
 elseif action=='Ultimate'and time>=s.UltimateAt then
  for _,d in A.Decoys do if d.Owner==p and d.Kind=='Ultimate'then remove(d)end end
  local offset=random:NextNumber(0,math.pi*2)
  for i=1,C.Ultimate.Count do local angle=offset+i*math.pi*2/C.Ultimate.Count+random:NextNumber(-.19,.19);create(p,'Ultimate',Vector3.new(math.sin(angle),0,math.cos(angle)))end
  s.UltimateAt=time+C.Ultimate.Cooldown;publish(p,s);return true
 elseif action=='Toggle'and type(data)=='table'and typeof(data.Target)=='Instance'then
  local d=A.Decoys[data.Target];local head=c:FindFirstChild('Head');local target=d and root(d.Model)
  local dir=data.Direction
  if typeof(dir)~='Vector3'or dir.X~=dir.X or dir.Y~=dir.Y or dir.Z~=dir.Z or math.abs(dir.Magnitude-1)>.01 then return false end
  if not d or d.Owner~=p or d.Kind~='Tactical'or not target or not head then return false end
  local delta=target.Position-head.Position
  if delta.Magnitude>C.Tactical.ControlRange or delta.Magnitude<.1 or dir:Dot(delta.Unit)<.97 then return false end
  local hit=workspace:Raycast(head.Position,delta,params(p));if hit then return false end
  d.Mimic=not d.Mimic;if not d.Mimic then d.Travel=d.Distance end;d.LastOwner=r.Position;d.Model:SetAttribute('Mimicking',d.Mimic);return true
 end
 return false
end
-- Called by authoritative bullet hits before survival damage, including nested gun parts.
function A.hit(part,shooter)
 local m=part
 while m and m~=workspace do
  local d=A.Decoys[m]
  if d then if not friendly(d.Owner,shooter)then remove(d)end;return true end
  m=m.Parent
 end
 return false
end
function A.excludeFriendly(shooter,skip)
 for model,d in A.Decoys do if friendly(d.Owner,shooter)then table.insert(skip,model)end end
end
local function step(d,dt)
 local c=d.Source;local ownerRoot=root(c);local h=c and c:FindFirstChildOfClass('Humanoid')
 if not d.Model.Parent or not c.Parent or d.Owner.Character~=c or c:GetAttribute('HeroId')~='Echo'or not h or h.Health<=0 or now()>=d.Ends then remove(d);return end
 local body=root(d.Model);local from=body.Position;local delta=Vector3.zero;local forward=d.Forward
 if d.Mimic then
  delta=ownerRoot.Position-d.LastOwner
  -- Never reproduce teleports or huge replication discontinuities.
  if delta.Magnitude>12 then delta=Vector3.zero end
  forward=Vector3.new(ownerRoot.CFrame.LookVector.X,0,ownerRoot.CFrame.LookVector.Z);if forward.Magnitude>.01 then forward=forward.Unit else forward=d.Forward end
 elseif d.Travel<d.Distance then delta=forward*math.min(d.Speed*dt,d.Distance-d.Travel)end
 d.LastOwner=ownerRoot.Position
 local query=params(d.Owner);local flat=Vector3.new(delta.X,0,delta.Z)
 if flat.Magnitude>.001 then
  local wall=workspace:Blockcast(CFrame.new(from),Vector3.new(1.5,2.7,1.5),flat,query)
  if wall then flat=flat.Unit*math.max(0,wall.Distance-.1);if not d.Mimic then d.Travel=d.Distance end end
 end
 local pos=from+flat
 -- A physical vertical trajectory is independent of whether a floor is currently
 -- within reach. Jump height is never recursively added to the previous frame.
 if d.Mimic and ownerRoot.AssemblyLinearVelocity.Y>8 and(d.OwnerLastVY or 0)<=5 then
  d.VerticalSpeed=math.max(ownerRoot.AssemblyLinearVelocity.Y,h.UseJumpPower and h.JumpPower or math.sqrt(2*workspace.Gravity*h.JumpHeight))
 end
 d.OwnerLastVY=ownerRoot.AssemblyLinearVelocity.Y
 d.VerticalSpeed-=workspace.Gravity*dt
 local nextY=from.Y+d.VerticalSpeed*dt
 local stand=d.RootHeight
 if d.Mimic then stand=math.max(.5,h.HipHeight+ownerRoot.Size.Y*.5)end
 local rayTop=math.max(from.Y,nextY)+1
 local ground=workspace:Raycast(Vector3.new(pos.X,rayTop,pos.Z),Vector3.new(0,-(math.abs(nextY-from.Y)+stand+3),0),query)
 local landed=ground and ground.Normal.Y>.5 and nextY<=ground.Position.Y+stand and d.VerticalSpeed<=0
 if landed then nextY=ground.Position.Y+stand;d.VerticalSpeed=0 end
 pos=Vector3.new(pos.X,nextY,pos.Z)
 d.Model:SetAttribute('DecoyGrounded',landed==true)
 if nextY<workspace.FallenPartsDestroyHeight+10 then remove(d);return end
 d.Travel+=(Vector3.new(pos.X-from.X,0,pos.Z-from.Z)).Magnitude
 d.Model:PivotTo(CFrame.lookAt(pos,pos+forward));d.Model:SetAttribute('DecoyVelocity',(pos-from)/math.max(dt,.001))
 d.Model:SetAttribute('MovementState',d.Mimic and c:GetAttribute('MovementState')or((pos-from).Magnitude>.01 and 'Sprint'or 'Idle'))
 d.Model:SetAttribute('WeaponAiming',d.Mimic and c:GetAttribute('WeaponAiming')or false)
 d.Model:SetAttribute('WeaponFiringUntil',d.Mimic and c:GetAttribute('WeaponFiringUntil')or 0)
 appearance(d)
end
function A.start()
 if started then return end;started=true
 world=workspace:FindFirstChild('EchoDecoys')or Instance.new('Folder');world.Name='EchoDecoys';world.Parent=workspace
 local function bind(p)
  local function spawn(c)A.clear(p);A.States[p]={TacticalAt=0,UltimateAt=0};publish(p,A.States[p]);local h=c:WaitForChild('Humanoid',10);if h then h.Died:Once(function()A.clear(p)end)end end
  p.CharacterAdded:Connect(spawn);if p.Character then task.spawn(spawn,p.Character)end
 end
 Players.PlayerAdded:Connect(bind);for _,p in Players:GetPlayers()do bind(p)end
 Players.PlayerRemoving:Connect(function(p)A.clear(p);A.States[p]=nil end)
 F.EchoAction.OnServerEvent:Connect(A.handle)
 local accumulator=0;Run.Heartbeat:Connect(function(dt)accumulator+=dt;if accumulator<1/30 then return end;local elapsed=math.min(accumulator,.15);accumulator=0;for _,d in A.Decoys do step(d,elapsed)end end)
end
return A
