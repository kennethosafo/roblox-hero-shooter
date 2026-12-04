-- Server-only frag simulation. Inventory, fuse, collision and blast damage are authoritative.
local G={};local RS=game.ReplicatedStorage;local Run=game:GetService('RunService');local Debris=game:GetService('Debris')
local V=require(game.ServerScriptService.HeroSurvivalService)
local Flight=require(RS.HeroWeapons.FragTrajectory)
local active={};local started=false
local function valid(d)return typeof(d)=='Vector3' and d.X==d.X and d.Y==d.Y and d.Z==d.Z and math.abs(d.Magnitude-1)<.01 end
function G.blast(pos,owner,ignore)
 RS.HeroWeapons.SoundCue:FireAllClients('FragBlast',pos)
 -- Blast counterplay uses the same hard radius and cover test as damage.
 local Gas=require(game.ServerScriptService.HeroGasAbilityService)
 local cover=RaycastParams.new();cover.FilterType=Enum.RaycastFilterType.Exclude
 cover.FilterDescendantsInstances={ignore,workspace:FindFirstChild('MiasmaAbilities'),workspace:FindFirstChild('WeaponLoot')}
 for _,t in Gas.Traps do
  local delta=t.Position-pos
  if not t.Triggered and t.Model.Parent and delta.Magnitude<=18 then
   local obstruction=delta.Magnitude>.001 and workspace:Raycast(pos,delta,cover)or nil
   if not obstruction then Gas.trigger(t)end
  end
 end
 local fx=Instance.new('Explosion');fx.Position=pos;fx.BlastRadius=18;fx.BlastPressure=0;fx.DestroyJointRadiusPercent=0;fx.Parent=workspace;Debris:AddItem(fx,2)
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={ignore}
 local seen={}
 for _,part in workspace:GetPartBoundsInRadius(pos,18) do
  local c=part:FindFirstAncestorOfClass('Model');local h=c and c:FindFirstChildOfClass('Humanoid');local root=c and c:FindFirstChild('HumanoidRootPart')
  if not h or not root or seen[h] or h.Health<=0 then continue end;seen[h]=true
  local other=game.Players:GetPlayerFromCharacter(c)
  if other and other~=owner and not owner.Neutral and not other.Neutral and owner.Team==other.Team then continue end
  local delta=root.Position-pos;if delta.Magnitude>18 then continue end
  local hit=workspace:Raycast(pos,delta,rp)
  if not hit or hit.Instance:IsDescendantOf(c) then V.damage(h,100*(1-.75*math.clamp(delta.Magnitude/18,0,1)),other~=owner and owner or nil) end
 end
end
function G.handle(p,action,data,s,S)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');if not h or h.Health<=0 then return false end
 if action=='EquipFrag' then
  if c:GetAttribute('FragEquipped') then c:SetAttribute('FragEquipped',nil);s.Holstered=s.FragWasHolstered==true;S.Held(p);S.Send(p);return true end
  if (s.Inventory.Items.FragGrenade or 0)<1 then return false end
  if s.Using or s.Reloading or c:GetAttribute('MovementState')=='Zipline' then return false end
  s.FragWasHolstered=s.Holstered;s.Holstered=true;s.Aiming=false;c:SetAttribute('WeaponAiming',false);c:SetAttribute('FragEquipped',true);S.Held(p);S.Send(p);return true
 elseif action~='ThrowFrag' then return false end
 if not c:GetAttribute('FragEquipped') or s.Using or s.Reloading or c:GetAttribute('MovementState')=='Zipline' or (s.Inventory.Items.FragGrenade or 0)<1 or type(data)~='table' or not valid(data.Direction) then return false end
 local now=workspace:GetServerTimeNow();if now<(s.NextFrag or 0) then return false end
 local head=c:FindFirstChild('Head');if not head then return false end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={c,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')}
 local d=data.Direction;local pos=head.Position+d*.9
 if workspace:Spherecast(head.Position,.22,d*.9,rp) then return false end
 RS.HeroWeapons.SoundCue:FireAllClients('FragThrow',pos)
 local m=require(RS.HeroWeapons.SupplyVisual).build('FragGrenade');m.Name='ThrownFrag';m:PivotTo(CFrame.new(pos));m.Parent=workspace
 s.Inventory.Items.FragGrenade-=1;s.NextFrag=now+.65;c:SetAttribute('FragEquipped',nil);c:SetAttribute('FragThrownAt',now);s.Holstered=s.FragWasHolstered==true;S.Held(p);S.Send(p)
 table.insert(active,{Model=m,Position=pos,Velocity=Flight.velocity(d),Ends=now+Flight.Fuse,Owner=p,Params=rp})
 return true
end
function G.cleanup(p)
 for index=#active,1,-1 do if active[index].Owner==p then active[index].Model:Destroy();table.remove(active,index)end end
end
function G.start()
 if started then return end;started=true
 Run.Heartbeat:Connect(function(dt)
  for i=#active,1,-1 do local a=active[i]
   if not a.Model.Parent then table.remove(active,i);continue end
   if workspace:GetServerTimeNow()>=a.Ends then G.blast(a.Position,a.Owner,a.Model);a.Model:Destroy();table.remove(active,i);continue end
   a.Accumulated=a.Resting and 0 or (a.Accumulated or 0)+math.min(dt,.15)
   while a.Accumulated>=Flight.Step do local step=Flight.Step;a.Accumulated-=step
    a.Params.FilterDescendantsInstances={a.Owner.Character,a.Model,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')}
    local speed=a.Velocity.Magnitude;local hit,resting;a.Position,a.Velocity,hit,resting=Flight.step(a.Position,a.Velocity,step,a.Params)
    if hit and speed>8 and workspace:GetServerTimeNow()-(a.LastBounceSound or 0)>.15 then a.LastBounceSound=workspace:GetServerTimeNow();RS.HeroWeapons.SoundCue:FireAllClients('FragBounce',a.Position)end
    if resting then a.Resting=true;a.Accumulated=0;break end
   end
   a.Model:PivotTo(CFrame.new(a.Position)*CFrame.Angles(workspace:GetServerTimeNow()*7,0,0))
  end
 end)
end
return G
