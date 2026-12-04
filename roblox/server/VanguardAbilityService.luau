-- All launch origin, flight, cooldowns, roof/cover checks and damage are server-owned.
local A={States={},Projectiles={},Smokes={},Missiles={}}
local Players=game:GetService('Players');local Run=game:GetService('RunService');local RS=game.ReplicatedStorage
local F=RS:WaitForChild('HeroAbilities');local C=require(F.VanguardConfig);local B=require(F.VanguardTrajectory);local Visual=require(F.VanguardVisual)
local V=require(game.ServerScriptService.HeroSurvivalService);local world;local started=false
local function now()return workspace:GetServerTimeNow()end
local function direction(d)return typeof(d)=='Vector3'and d.X==d.X and d.Y==d.Y and d.Z==d.Z and math.abs(d.X)<2 and math.abs(d.Y)<2 and math.abs(d.Z)<2 and math.abs(d.Magnitude-1)<.01 end
local function rp(owner,extra)
 local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude;local skip={world,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')}
 if owner and owner.Character then table.insert(skip,owner.Character)end;if extra then table.insert(skip,extra)end;p.FilterDescendantsInstances=skip;return p
end
local function cue(name,pos)RS.HeroWeapons.SoundCue:FireAllClients(name,pos)end
local function marker(name,pos)
 local p=Instance.new('Part');p.Name=name;p.Size=Vector3.one*.1;p.Anchored=true;p.Transparency=1;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Position=pos;p.Parent=world;return p
end
local function valid(p)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local s=A.States[p]
 local weapons=require(game.ServerScriptService.HeroWeaponService).States[p]
 if weapons and weapons.Reloading then return nil end
 return s and c and c:GetAttribute('HeroId')=='Vanguard'and h and h.Health>0 and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and c:GetAttribute('MovementState')~='Zipline'and c
end
local function publish(p,s)
 local c=p.Character;if not c then return end
 c:SetAttribute('SmokeCharges',s.Charges);c:SetAttribute('SmokeRechargeAt',s.RechargeAt);c:SetAttribute('VanguardUltimateAt',s.UltimateAt);c:SetAttribute('VanguardKitReady',c:GetAttribute('HeroId')=='Vanguard')
end
function A.smoke(owner,position,forward)
 local sideways=Vector3.new(-forward.Z,0,forward.X);sideways=sideways.Magnitude>.01 and sideways.Unit or Vector3.xAxis
 for i=-1,1 do
  local wanted=position+sideways*i*C.Tactical.Spacing
  local wall=workspace:Raycast(position+Vector3.yAxis,wanted-position,rp(owner));if wall then wanted=wall.Position+wall.Normal*.25 end
  local ground=workspace:Raycast(wanted+Vector3.new(0,3,0),Vector3.new(0,-12,0),rp(owner))
  if ground then wanted=ground.Position end
  local p=marker('VanguardSmoke',wanted);local began=now();p:SetAttribute('SmokeZone',true);p:SetAttribute('OwnerId',owner.UserId);p:SetAttribute('StartAt',began);p:SetAttribute('EndAt',began+C.Tactical.Duration);p:SetAttribute('Radius',C.Tactical.Radius);p:SetAttribute('Height',C.Tactical.Height)
  table.insert(A.Smokes,{Model=p,Ends=began+C.Tactical.Duration})
 end
 cue('SmokeBloom',position)
end
local function hostile(owner,c)
 local p=Players:GetPlayerFromCharacter(c)
 if p and p~=owner and not p.Neutral and not owner.Neutral and p.Team==owner.Team then return false end
 return p~=nil or c:GetAttribute('WeaponTarget')==true
end
function A.blast(owner,position)
 cue('ArtilleryBlast',position)
 local seen={};local count=0
 for _,part in workspace:GetPartBoundsInRadius(position,C.Ultimate.BlastRadius)do
  local c=part:FindFirstAncestorOfClass('Model');local h=c and c:FindFirstChildOfClass('Humanoid');local root=c and c:FindFirstChild('HumanoidRootPart')
  if not h or not root or h.Health<=0 or seen[c]then continue end;seen[c]=true
  if not hostile(owner,c)or(root.Position-position).Magnitude>C.Ultimate.BlastRadius then continue end
  local hit=workspace:Raycast(position+Vector3.new(0,.4,0),root.Position-position-Vector3.new(0,.4,0),rp(nil))
  if not hit or hit.Instance:IsDescendantOf(c)then local shooter=owner;if c==owner.Character then shooter=nil end;V.damage(h,C.Ultimate.Damage,shooter);c:SetAttribute('ArtillerySlowScale',C.Ultimate.SlowScale);c:SetAttribute('ArtillerySlowUntil',math.max(c:GetAttribute('ArtillerySlowUntil')or 0,now()+C.Ultimate.SlowDuration));count+=1 end
 end
 local gas=require(game.ServerScriptService.HeroGasAbilityService)
 for _,t in gas.Traps do if not t.Triggered and t.Model.Parent and(t.Position-position).Magnitude<=C.Ultimate.BlastRadius then
  local hit=workspace:Raycast(position+Vector3.yAxis,t.Position-position-Vector3.yAxis,rp(owner));if not hit then gas.trigger(t)end
 end end
 return count
end
function A.barrage(owner,position,forward)
 local accepted=0;local began=now()
 local environment=rp(owner);local skip=environment.FilterDescendantsInstances
 for _,h in workspace:GetDescendants()do if h:IsA('Humanoid')then table.insert(skip,h.Parent)end end
 environment.FilterDescendantsInstances=skip
 for _,slot in B.grid(position,forward)do
  local ground=workspace:Raycast(slot.Position+Vector3.new(0,8,0),Vector3.new(0,-28,0),environment)
  if not ground or ground.Normal.Y<.5 then continue end
  local target=ground.Position
  -- A roof blocks the sky drop; no missiles magically spawn inside buildings.
  if workspace:Raycast(target+Vector3.yAxis,Vector3.new(0,100,0),environment)then continue end
  local warning=marker('ArtilleryWarning',target);local impactAt=began+C.Ultimate.Warning+C.Ultimate.DropTime+slot.Row*C.Ultimate.RowDelay
  local explodeAt=impactAt+C.Ultimate.ArmTime+slot.Row*C.Ultimate.WaveDelay
  warning:SetAttribute('MissileWarning',true);warning:SetAttribute('ImpactAt',impactAt);warning:SetAttribute('ExplodeAt',explodeAt);warning:SetAttribute('Radius',C.Ultimate.BlastRadius);warning:SetAttribute('OwnerId',owner.UserId)
  table.insert(A.Missiles,{Owner=owner,Target=target,Warning=warning,SpawnAt=impactAt-C.Ultimate.DropTime,ImpactAt=impactAt,ExplodeAt=explodeAt,Row=slot.Row});accepted+=1
 end
 if accepted>0 then cue('ArtilleryIncoming',position)end
 return accepted
end
function A.handle(p,action,data)
 if p:GetAttribute('SessionPhase') and p:GetAttribute('SessionPhase')~='Match'then return false,'Not in a match' end
 local s=A.States[p];local c=valid(p);if not c then return false,'Unavailable' end
 if action=='Cancel'then c:SetAttribute('VanguardAim',nil);return true end
 if type(data)~='table'or not direction(data.Direction)then return false,'Invalid direction'end
 if action=='AimSmoke'or action=='AimUltimate'then
  if now()-(s.AimAt or 0)<.1 then return false end;s.AimAt=now()
  if action=='AimSmoke'and s.Charges<=0 or action=='AimUltimate'and now()<s.UltimateAt then return false end
  c:SetAttribute('VanguardAimDirection',data.Direction);c:SetAttribute('VanguardAim',action=='AimSmoke'and'Smoke'or'Ultimate');s.AimEnds=now()+12;return true
 end
 if action~='Smoke'and action~='Ultimate'then return false end
 if now()-s.LastAction<C.ActionInterval then return false,'Too fast'end
 if action=='Smoke'and s.Charges<=0 then return false,'Recharging'end
 if action=='Ultimate'and now()<s.UltimateAt then return false,'Recharging'end
 local head=c:FindFirstChild('Head');if not head then return false end;local d=data.Direction
 local start,blocked=B.launch(c,d,action=='Smoke'and'Smoke'or'Ultimate',rp(p))
 if blocked then c:SetAttribute('VanguardAim',nil);return false,'Blocked'end
 local m=Visual.build('SmokeShell');m.Name=action=='Smoke'and'SmokeProjectile'or'BarrageBeacon';m:PivotTo(CFrame.lookAt(start,start+d));m.Parent=world
 table.insert(A.Projectiles,{Model=m,Owner=p,Character=c,Kind=action,Position=start,Velocity=B.velocity(action,d),Direction=d,Travel=0,Time=0,Accumulator=0})
 s.LastAction=now();c:SetAttribute('VanguardAim',nil);c:SetAttribute('VanguardFiredAt',now());if action=='Smoke'then c:SetAttribute('VanguardSmokeFiredAt',now())end
 if action=='Smoke'then s.Charges-=1;s.RechargeAt=s.RechargeAt or now()+C.Tactical.Recharge;cue('SmokeLaunch',head.Position)else s.UltimateAt=now()+C.Ultimate.Cooldown;cue('BeaconThrow',head.Position)end
 publish(p,s);return true
end
local function bind(p,c)
 c:SetAttribute('VanguardAim',nil);A.States[p]={Charges=C.Tactical.Charges,UltimateAt=now(),LastAction=-100};publish(p,A.States[p])
 if c:GetAttribute('HeroId')=='Vanguard'then task.spawn(function()c:WaitForChild('LeftHand',10);if c.Parent then Visual.mount(c)end end)end
end
function A.cleanup(p)
 for _,list in {A.Projectiles,A.Smokes,A.Missiles}do
  for index=#list,1,-1 do local v=list[index]
   if v.Owner==p or(v.Model and v.Model:GetAttribute('OwnerId')==p.UserId)then
    if v.Model then v.Model:Destroy()end;if v.Warning then v.Warning:Destroy()end;table.remove(list,index)
   end
  end
 end
end
function A.start()
 if started then return end;started=true
 world=workspace:FindFirstChild('VanguardAbilities')or Instance.new('Folder');world.Name='VanguardAbilities';world.Parent=workspace
 local function connect(p)p.CharacterAdded:Connect(function(c)bind(p,c)end);if p.Character then bind(p,p.Character)end end
 Players.PlayerAdded:Connect(connect);for _,p in Players:GetPlayers()do connect(p)end;Players.PlayerRemoving:Connect(function(p)A.States[p]=nil end)
 F.VanguardAction.OnServerEvent:Connect(function(p,action,data)A.handle(p,action,data)end)
 Run.Heartbeat:Connect(function(dt)
  local time=now()
  for p,s in A.States do
   if s.RechargeAt and time>=s.RechargeAt then s.Charges=math.min(C.Tactical.Charges,s.Charges+1);s.RechargeAt=s.Charges<C.Tactical.Charges and time+C.Tactical.Recharge or nil;publish(p,s)end
   local c=p.Character;if c and c:GetAttribute('VanguardAim')and(not valid(p)or time>(s.AimEnds or 0))then c:SetAttribute('VanguardAim',nil)end
   local launcher=c and c:FindFirstChild('VanguardLauncher');if launcher then for _,v in launcher:GetDescendants()do if v:IsA('BasePart')then v.Transparency=(c:GetAttribute('VanguardAim')=='Smoke'or time-(c:GetAttribute('VanguardSmokeFiredAt')or -100)<.25)and(v:GetAttribute('DesignTransparency')or 0)or 1 end end end
  end
  for i=#A.Projectiles,1,-1 do local a=A.Projectiles[i]
   if not a.Model.Parent then table.remove(A.Projectiles,i);continue end
   local lim=a.Kind=='Smoke'and C.Tactical or C.Ultimate;a.Accumulator+=math.min(dt,.15);local hit
   while a.Accumulator>=C.Step do a.Accumulator-=C.Step;local dist;a.Position,a.Velocity,dist,hit=B.step(a.Position,a.Velocity,C.Step,lim.Range-a.Travel,rp(a.Owner));a.Travel+=dist;a.Time+=C.Step;if hit or a.Travel>=lim.Range-.01 or a.Time>=lim.FlightTime then break end end
   a.Model:PivotTo(CFrame.lookAt(a.Position,a.Position+a.Velocity))
   if hit or a.Travel>=lim.Range-.01 or a.Time>=lim.FlightTime then
    local ground=workspace:Raycast(a.Position+Vector3.new(0,2,0),Vector3.new(0,-20,0),rp(a.Owner));local pos=ground and ground.Position or a.Position
    if a.Kind=='Smoke'then A.smoke(a.Owner,pos,a.Direction)else A.barrage(a.Owner,pos,a.Direction)end
    a.Model:Destroy();table.remove(A.Projectiles,i)
   end
  end
  for i=#A.Missiles,1,-1 do local a=A.Missiles[i]
   if time>=a.SpawnAt and not a.Model then a.Model=Visual.build('ArtilleryMissile');a.Model.Name='ArtilleryMissile';a.Model.Parent=world end
   if a.Model then
    local alpha=math.clamp((time-a.SpawnAt)/C.Ultimate.DropTime,0,1)
    a.Model:PivotTo(CFrame.new(a.Target+Vector3.new(0,1.05+(1-alpha)*75,0))*CFrame.Angles(math.pi,0,.04))
    if alpha>=1 and not a.Landed then a.Landed=true;cue('ArtilleryImpact',a.Target)end
   end
   if time>=a.ExplodeAt then A.blast(a.Owner,a.Target);if a.Model then a.Model:Destroy()end;a.Warning:Destroy();table.remove(A.Missiles,i)end
  end
  for i=#A.Smokes,1,-1 do local a=A.Smokes[i];if time>=a.Ends or not a.Model.Parent then a.Model:Destroy();table.remove(A.Smokes,i)end end
 end)
end
return A
