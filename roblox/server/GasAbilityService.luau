-- Authoritative traps, swept projectiles, bounded gas zones, cooldowns and cleanup.
local Players=game:GetService('Players');local Run=game:GetService('RunService');local RS=game:GetService('ReplicatedStorage')
local F=RS:WaitForChild('HeroAbilities');local C=require(F.GasAbilityConfig);local Visual=require(F.GasVisual)
local Ballistics=require(F.GasTrajectory)
local Vitals=require(game.ServerScriptService.HeroSurvivalService)
local A={States={},Traps={},Zones={},Projectiles={}};local world;local started=false
local function now()return workspace:GetServerTimeNow()end
local function finite(v)return type(v)=='number' and v==v and math.abs(v)<1e5 end
local function direction(d)return typeof(d)=='Vector3' and finite(d.X) and finite(d.Y) and finite(d.Z) and d.Magnitude>.99 and d.Magnitude<1.01 end
local function alive(p)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 return c and h and h.Health>0 and r and c,r,h
end
local function params(owner,extra)
 local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude
 local skip={world,owner.Character,workspace:FindFirstChild('WeaponLoot')}
 if extra then table.insert(skip,extra) end;p.FilterDescendantsInstances=skip;return p
end
local function enemy(owner,model)
 if not model or model==owner.Character then return false end
 local h=model:FindFirstChildOfClass('Humanoid');local root=model:FindFirstChild('HumanoidRootPart')
 if not h or h.Health<=0 or not root then return false end
 local other=Players:GetPlayerFromCharacter(model)
 if other and not owner.Neutral and not other.Neutral and owner.Team==other.Team then return false end
 return other~=nil or model:GetAttribute('WeaponTarget')==true
end
function A.targets()
 local list={}
 for _,p in Players:GetPlayers() do if p.Character then table.insert(list,p.Character) end end
 for _,h in workspace:GetDescendants() do if h:IsA('Humanoid') and h.Parent:GetAttribute('WeaponTarget')==true and not Players:GetPlayerFromCharacter(h.Parent) then table.insert(list,h.Parent) end end
 return list
end
local function clearLine(owner,from,model)
 local target=model.HumanoidRootPart.Position;local delta=target-from
 if delta.Magnitude<.01 then return true end
 local hit=workspace:Raycast(from,delta,params(owner))
 return not hit or hit.Instance:IsDescendantOf(model)
end
local function trapCount(p)local n=0;for _,t in A.Traps do if t.Owner==p then n+=1 end end;for _,a in A.Projectiles do if a.Owner==p and a.Kind=='Tactical' then n+=1 end end;return n end
local serial=0
local function refund(p)
 local s=A.States[p];if not s then return end
 s.Charges=math.min(C.Tactical.Charges,s.Charges+1)
 if s.Charges>=C.Tactical.Charges then s.RechargeAt=nil end
end
function A.removeTrap(t,restore)
 if restore then RS.HeroWeapons.SoundCue:FireClient(t.Owner,'TrapRecall',t.Position)end
 for i=#A.Zones,1,-1 do if A.Zones[i]==t.Zone then A.Zones[i].Model:Destroy();table.remove(A.Zones,i) end end
 for i=#A.Traps,1,-1 do if A.Traps[i]==t then table.remove(A.Traps,i);break end end
 t.Model:Destroy();if restore and not t.Triggered then refund(t.Owner) end
 A.sync(t.Owner)
end
function A.reserveSlot(p)
 while trapCount(p)>=C.Tactical.MaxTraps do
  local oldest;local projectile=false
  for _,t in A.Traps do if t.Owner==p and (not oldest or t.Order<oldest.Order) then oldest=t;projectile=false end end
  for _,a in A.Projectiles do if a.Owner==p and a.Kind=='Tactical' and (not oldest or a.Order<oldest.Order) then oldest=a;projectile=true end end
  if not oldest then break end
  if projectile then
   for i=#A.Projectiles,1,-1 do if A.Projectiles[i]==oldest then table.remove(A.Projectiles,i);break end end
   oldest.Model:Destroy();refund(p)
  else A.removeTrap(oldest,true) end
 end
end
function A.recall(p,model,d)
 local c,r=alive(p);if not c or not direction(d) or typeof(model)~='Instance' then return false,'Invalid recall' end
 local target
 for _,t in A.Traps do if t.Model==model then target=t;break end end
 if not target or target.Owner~=p or target.Triggered or not model.Parent then return false,'Only your unused traps can be recalled' end
 local head=c:FindFirstChild('Head') or r;local delta=target.Position-head.Position
 if delta.Magnitude>C.Tactical.RecallRange then return false,'Trap too far away' end
 local along=delta:Dot(d);local side=(delta-d*along).Magnitude
 if along<0 or side>math.max(1.6,delta.Magnitude*.04) then return false,'Look at the trap to recall it' end
 if workspace:Raycast(head.Position,delta,params(p)) then return false,'Recall blocked by cover' end
 A.removeTrap(target,true);return true
end
function A.sync(p)
 local s=A.States[p];local c=p.Character;if not s or not c then return end
 c:SetAttribute('GasCharges',s.Charges);c:SetAttribute('GasRechargeAt',s.RechargeAt or 0);c:SetAttribute('GasUltimateReadyAt',s.UltimateAt)
 c:SetAttribute('GasTrapsPlaced',trapCount(p));c:SetAttribute('GasKitReady',true)
end
function A.ready(p)
 local s=A.States[p];local c,r=alive(p)
 if not s or not c or c:GetAttribute('HeroId')~='Miasma' or now()-s.LastAction<C.ActionInterval then return nil,'Not ready' end
 if c:GetAttribute('FragEquipped') then return nil,'Stow grenade first' end
 if c:GetAttribute('UsingSupply') or c:GetAttribute('MovementState')=='Zipline' then return nil,'Cannot use ability during healing or zipline' end
 return s,c,r
end
function A.zone(owner,position,kind)
 RS.HeroWeapons.SoundCue:FireAllClients(kind=='Ultimate'and'GasUltimate'or'GasBurst',position)
 local def=kind=='Ultimate' and C.Ultimate or C.Tactical
 local model=Instance.new('Model');model.Name=kind..'Gas'
 local root=Instance.new('Part');root.Name='GasOrigin';root.Size=Vector3.new(.1,.1,.1);root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.Position=position;root.Parent=model;model.PrimaryPart=root
 local began=now();model:SetAttribute('GasZone',true);model:SetAttribute('Kind',kind);model:SetAttribute('OwnerId',owner.UserId)
 model:SetAttribute('StartAt',began);model:SetAttribute('EndAt',began+def.Duration);model:SetAttribute('MaxRadius',def.Radius);model:SetAttribute('Growth',def.Growth);model:SetAttribute('CurrentRadius',0)
 model.Parent=world
 local z={Owner=owner,Model=model,Position=position,Start=began,Ends=began+def.Duration,Radius=def.Radius,Growth=def.Growth,DPS=def.DamagePerSecond,CurrentRadius=0}
 table.insert(A.Zones,z);return z
end
function A.trigger(t)
 if t.Triggered or not t.Model.Parent then return false end
 t.Triggered=true;t.Model:SetAttribute('Triggered',true)
 local z=A.zone(t.Owner,t.Position,'Tactical');t.Ends=z.Ends;t.Zone=z;t.Model:SetAttribute('EndAt',z.Ends)
 local band=t.Model:FindFirstChild('StatusBand');if band then band.Color=Color3.fromRGB(255,181,71) end
 return true
end
-- Called only with a server raycast result, never a client-supplied target.
function A.hitTrap(part,position)
 for _,t in A.Traps do
  if t.Model.Parent and part:IsDescendantOf(t.Model) then
   local bottom=t.Position.Y-C.Tactical.ModelHeight/2
   if position.Y<=bottom+C.Tactical.BaseHitHeight then
    RS.HeroWeapons.SoundCue:FireAllClients('TrapDestroy',t.Position);A.removeTrap(t,false);return true,'Destroyed'
   end
   A.trigger(t);return true,'Triggered'
  end
 end
 return false
end
function A.deploy(p,d)
 local s,c,r=A.ready(p);if not s then return false,c end
 if not direction(d) then return false,'Invalid direction' end
 if s.Charges<=0 then return false,'No trap charges' end
 local flat=Vector3.new(d.X,0,d.Z);if flat.Magnitude<.01 then flat=r.CFrame.LookVector end;flat=Vector3.new(flat.X,0,flat.Z).Unit
 local proposed=r.Position+flat*2.8
 local floor=workspace:Raycast(proposed+Vector3.new(0,2,0),Vector3.new(0,-10,0),params(p))
 if not floor or floor.Normal.Y<.65 then return false,'Find clear level ground' end
 local position=floor.Position+Vector3.new(0,C.Tactical.ModelHeight/2,0)
 local head=c:FindFirstChild('Head') or r
 if workspace:Raycast(head.Position,position-head.Position,params(p)) then return false,'Placement blocked' end
 A.reserveSlot(p)
 local t=A.plant(p,c,position)
 s.Charges-=1;s.LastAction=now();if not s.RechargeAt then s.RechargeAt=now()+C.Tactical.Recharge end;A.sync(p)
 return true,t
end
function A.plant(p,c,position)
 RS.HeroWeapons.SoundCue:FireAllClients('TrapDeploy',position)
 local model=Visual.canister(false);model:PivotTo(CFrame.new(position));model:SetAttribute('OwnerId',p.UserId);model:SetAttribute('Triggered',false);model:SetAttribute('Trap',true);model:SetAttribute('ArmAt',now()+C.Tactical.ArmTime);model.Parent=world
 -- Queryable only once planted: held items and flight previews never block bullets.
 for _,part in model:GetDescendants() do
  if part:IsA('MeshPart') then part.CanQuery=true end
 end
 local base=Instance.new('Part');base.Name='TrapBaseHitbox';base.Size=Vector3.new(1.5,C.Tactical.BaseHitHeight,1.5)
 base.CFrame=CFrame.new(position-Vector3.new(0,C.Tactical.ModelHeight/2-C.Tactical.BaseHitHeight/2,0))
 base.Transparency=1;base.Anchored=true;base.CanCollide=false;base.CanTouch=false;base.CanQuery=true;base.Parent=model
 local t={Owner=p,Character=c,Model=model,Position=position,Arms=now()+C.Tactical.ArmTime}
 serial+=1;t.Order=serial;t.Model:SetAttribute('TrapOrder',serial)
 table.insert(A.Traps,t);A.sync(p);return t
end
function A.toss(p,d,held)
 local s,c,r=A.ready(p);if not s then return false,c end
 if not direction(d) or not finite(held) then return false,'Invalid toss' end
 if s.Charges<=0 then return false,'No trap charges' end
 local head=c:FindFirstChild('Head') or r;local origin=head.Position
 if workspace:Spherecast(origin,C.Tactical.ProjectileRadius,d*.8,params(p)) then return false,'Toss blocked' end
 A.reserveSlot(p)
 serial+=1
 local position=origin+d*.8;local model=Visual.canister(false);model:PivotTo(CFrame.new(position));model:SetAttribute('Projectile',true);model:SetAttribute('ProjectileKind','Tactical');model:SetAttribute('OwnerId',p.UserId);model.Parent=world
 local projectile={Owner=p,Character=c,Model=model,Kind='Tactical',Order=serial,Origin=position,Position=position,Velocity=Ballistics.velocity('Tactical',d,held),Began=now(),Travel=0}
 table.insert(A.Projectiles,projectile);s.Charges-=1;s.LastAction=now();if not s.RechargeAt then s.RechargeAt=now()+C.Tactical.Recharge end;A.sync(p)
 return true,projectile
end
function A.throw(p,d)
 local s,c,r=A.ready(p);if not s then return false,c end
 if not direction(d) or now()<s.UltimateAt then return false,'Invalid aim or ultimate charging' end
 local head=c:FindFirstChild('Head') or r;local origin=head.Position
 local lead=d*.8;local blocked=workspace:Spherecast(origin,.2,lead,params(p));if blocked then return false,'Throw blocked' end
 local position=origin+lead;local model=Visual.canister(true);model:PivotTo(CFrame.new(position));model.Parent=world
 model:SetAttribute('OwnerId',p.UserId);model:SetAttribute('Projectile',true)
 local projectile={Owner=p,Character=c,Model=model,Origin=position,Position=position,Velocity=Ballistics.velocity('Ultimate',d),Began=now(),Travel=0}
 table.insert(A.Projectiles,projectile);s.UltimateAt=now()+C.Ultimate.Cooldown;s.LastAction=now();A.sync(p)
 return true,projectile
end
function A.cleanup(p)
 for _,list in {A.Traps,A.Zones,A.Projectiles} do for i=#list,1,-1 do if list[i].Owner==p then list[i].Model:Destroy();table.remove(list,i) end end end
 if p.Character then p.Character:SetAttribute('GasKitReady',false) end
end
local function validOwner(record)return record.Owner.Parent and record.Owner.Character==record.Character and alive(record.Owner) end
function A.projectileStep(dt)
 dt=math.min(dt,.05)
 for i=#A.Projectiles,1,-1 do
  local a=A.Projectiles[i]
  if not a.Model.Parent or not validOwner(a) then a.Model:Destroy();table.remove(A.Projectiles,i);continue end
  local limits=Ballistics.limits(a.Kind)
  local moved,hit
  a.Position,a.Velocity,moved,hit=Ballistics.step(a.Position,a.Velocity,dt,limits.MaxRange-a.Travel,a.Kind,params(a.Owner))
  a.Travel+=moved
  a.Model:PivotTo(CFrame.new(a.Position)*CFrame.Angles(now()*5,0,now()*3))
  if hit or a.Travel>=limits.MaxRange-.01 or now()-a.Began>=limits.FlightLifetime then
   a.Model:Destroy();table.remove(A.Projectiles,i)
   if a.Kind=='Tactical' then
    local position,valid=Ballistics.landing(a.Position,'Tactical',params(a.Owner))
    if valid then local t=A.plant(a.Owner,a.Character,position);t.Order=a.Order;t.Model:SetAttribute('TrapOrder',a.Order) end
    A.sync(a.Owner)
   else A.zone(a.Owner,a.Position,'Ultimate') end
  end
 end
end
function A.step(dt)
 local time=now();local targets=A.targets()
 for p,s in A.States do
  if s.RechargeAt and time>=s.RechargeAt then
   s.Charges=math.min(C.Tactical.Charges,s.Charges+1)
   s.RechargeAt=s.Charges<C.Tactical.Charges and (s.RechargeAt+C.Tactical.Recharge) or nil;A.sync(p)
  end
 end
 for i=#A.Traps,1,-1 do
  local t=A.Traps[i]
  if not t.Model.Parent or (t.Ends and time>=t.Ends) or not validOwner(t) then t.Model:Destroy();table.remove(A.Traps,i);A.sync(t.Owner)
  elseif not t.Triggered and time>=t.Arms then
   t.Model:SetAttribute('Armed',true)
   for _,model in targets do if enemy(t.Owner,model) and (model.HumanoidRootPart.Position-t.Position).Magnitude<=C.Tactical.TriggerRadius and clearLine(t.Owner,t.Position+Vector3.new(0,.4,0),model) then A.trigger(t);break end end
  end
 end
 local damage={}
 for i=#A.Zones,1,-1 do
  local z=A.Zones[i]
  if not z.Model.Parent or time>=z.Ends or not alive(z.Owner) then z.Model:Destroy();table.remove(A.Zones,i);continue end
  z.CurrentRadius=z.Radius*math.clamp((time-z.Start)/z.Growth,0,1);z.Model:SetAttribute('CurrentRadius',z.CurrentRadius)
  for _,model in targets do if enemy(z.Owner,model) then
   local offset=model.HumanoidRootPart.Position-z.Position
   if math.abs(offset.Y)<=C.Height and Vector3.new(offset.X,0,offset.Z).Magnitude<=z.CurrentRadius and clearLine(z.Owner,z.Position+Vector3.new(0,.5,0),model) then
    local h=model:FindFirstChildOfClass('Humanoid');local old=damage[h]
    -- Overlapping clouds use the strongest damage rate, never multiply stacking.
    if not old or old.DPS<z.DPS then damage[h]={DPS=z.DPS,Owner=z.Owner} end
   end
  end end
 end
 for h,hit in damage do
  Vitals.damage(h,hit.DPS*math.min(dt,.4),hit.Owner,true)
  h.Parent:SetAttribute('GasExposureUntil',time+.5)
 end
end
function A.start()
 if started then return end;started=true
 world=workspace:FindFirstChild('MiasmaAbilities') or Instance.new('Folder');world.Name='MiasmaAbilities';world.Parent=workspace
 local function bind(p)
  local function character(c)
   A.cleanup(p);local s={Charges=C.Tactical.Charges,UltimateAt=0,LastAction=-math.huge};A.States[p]=s
   local h=c:WaitForChild('Humanoid',10);if p.Character~=c then return end;A.sync(p)
   if h then h.Died:Once(function()A.cleanup(p)end) end
  end
  p.CharacterAdded:Connect(character);if p.Character then task.spawn(character,p.Character) end
 end
 Players.PlayerAdded:Connect(bind);for _,p in Players:GetPlayers() do bind(p) end
 Players.PlayerRemoving:Connect(function(p)A.cleanup(p);A.States[p]=nil end)
 F.Action.OnServerEvent:Connect(function(p,action,data)
  if p:GetAttribute('SessionPhase') and p:GetAttribute('SessionPhase')~='Match'then return end
  local state=A.States[p];local time=now();if not state or time-(state.LastRequest or -math.huge)<.1 then return end;state.LastRequest=time
  if type(data)~='table' then return end
  local ok,reason
  if action=='RecallTrap' then ok,reason=A.recall(p,data.Model,data.Direction)
  elseif action=='Tactical' then ok,reason=A.deploy(p,data.Direction)
  elseif action=='TacticalToss' then ok,reason=A.toss(p,data.Direction,data.Held)
  elseif action=='Ultimate' then ok,reason=A.throw(p,data.Direction) else return end
  if not ok then F.Feedback:FireClient(p,type(reason)=='string' and reason or 'Ability unavailable') end
 end)
 local accumulated=0
 Run.Heartbeat:Connect(function(dt)
  A.projectileStep(dt);accumulated+=dt
  if accumulated>=C.DamageStep then local step=accumulated;accumulated=0;A.step(step) end
 end)
 print('[Miasma] gas trap and throwable ultimate ready')
end
return A
