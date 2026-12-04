-- Play-only integration test; never install in Edit or the saved game.
local A=require(game.ServerScriptService.HeroGasAbilityService)
local C=require(game.ReplicatedStorage.HeroAbilities.GasAbilityConfig)
local p=game.Players:GetPlayers()[1];local c=p.Character;local root=c.HumanoidRootPart
local output=Instance.new('StringValue');output.Name='MiasmaGasQAResult';output.Parent=game.ReplicatedStorage
local fixtures=Instance.new('Folder');fixtures.Name='MiasmaGasQAFixtures';fixtures.Parent=workspace
local checks=0;local evidence={}
local function check(v,msg)assert(v,msg);checks+=1 end
local function dummy(name,pos)
 local m=Instance.new('Model');m.Name=name;m:SetAttribute('WeaponTarget',true)
 local r=Instance.new('Part');r.Name='HumanoidRootPart';r.Size=Vector3.new(1,2,1);r.Position=pos;r.Anchored=true;r.Color=Color3.fromRGB(223,126,101);r.Parent=m
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.MaxHealth=1000;h.Health=1000;h.Parent=m;m.PrimaryPart=r;m.Parent=fixtures;return m
end
local function block(name,pos,size)
 local a=Instance.new('Part');a.Name=name;a.Size=size;a.Position=pos;a.Anchored=true;a.Parent=fixtures;return a
end
local s=A.States[p];local original=root.CFrame
local ok,err=xpcall(function()
 A.cleanup(p);root.Anchored=true;c:PivotTo(CFrame.new(-90,3.45,-25));s.Charges=3;s.RechargeAt=nil;s.UltimateAt=0;s.LastAction=-math.huge;A.sync(p)
 local ownHealth,ownShield=c.Humanoid.Health,c:GetAttribute('Shield')
 local d=Vector3.new(0,0,-1)
 for _,bad in {Vector3.zero,Vector3.new(0/0,0,0),Vector3.new(0,0,-10),'bad'} do s.LastAction=-math.huge;check(not A.deploy(p,bad),'Malformed placement rejected') end
 c:SetAttribute('UsingSupply','ShieldCell');s.LastAction=-math.huge;check(not A.deploy(p,d),'No cast during healing');c:SetAttribute('UsingSupply',nil)
 c:SetAttribute('MovementState','Zipline');check(not A.throw(p,d),'No ultimate on zipline');c:SetAttribute('MovementState','Walk')
 local traps={}
 for i=1,3 do s.LastAction=-math.huge;local success,t=A.deploy(p,d);check(success,'Valid trap placement '..i);table.insert(traps,t) end
 check(s.Charges==0,'Three charges consumed')
 s.LastAction=-math.huge;s.Charges=3;check(not A.deploy(p,d),'Maximum three deployed traps');check(s.Charges==3,'Rejected fourth trap consumes nothing');s.Charges=0;A.sync(p)
 local position=traps[1].Position
 local target=dummy('TriggerEnemy',position+Vector3.new(4,2,0))
 local outside=dummy('OutsideTacticalRadius',position+Vector3.new(13.5,2,0))
 local shielded=dummy('ShieldedEnemy',position+Vector3.new(-4,2,0));shielded:SetAttribute('Shield',100);shielded:SetAttribute('MaxShield',100)
 local protected=dummy('WallProtectedEnemy',position+Vector3.new(0,2,8))
 block('OcclusionWall',position+Vector3.new(0,2,5),Vector3.new(10,8,.4))
 task.wait(C.Tactical.ArmTime+.4)
 for _,t in traps do check(t.Triggered,'Enemy proximity triggers trap') end
 task.wait(C.Tactical.Growth+.3)
 for _,t in traps do check(t.Zone and t.Zone.CurrentRadius<=C.Tactical.Radius and t.Zone.CurrentRadius>=C.Tactical.Radius-.01,'Tactical hard radius cap') end
 check(target.Humanoid.Health<1000,'Target receives gas damage')
 check(outside.Humanoid.Health==1000,'Outside tactical cap unaffected')
 check(protected.Humanoid.Health==1000,'Wall blocks gas damage')
 check(shielded.Humanoid.Health<1000 and shielded:GetAttribute('Shield')==100,'Gas bypasses shields')
 check(c.Humanoid.Health==ownHealth and c:GetAttribute('Shield')>=ownShield,'Owner immune')
 local before=target.Humanoid.Health;task.wait(1.05);local taken=before-target.Humanoid.Health
 check(taken>0 and taken<C.Tactical.DamagePerSecond*1.6,'Overlapping clouds do not stack damage');evidence.overlapDamage=taken
 local endAt=traps[1].Ends
 while workspace:GetServerTimeNow()<endAt+.4 do
  for _,z in A.Zones do check(z.CurrentRadius<=z.Radius,'Radius never overshoots') end
  task.wait(.2)
 end
 check(#A.Traps==0 and #A.Zones==0,'Tactical trap/cloud automatically removed')
 -- Blocked throw must not consume ultimate readiness.
 s.UltimateAt=0;s.LastAction=-math.huge
 local head=c.Head.Position;local wall=block('ThrowBlock',head+d*.55,Vector3.new(4,4,.2))
 check(not A.throw(p,d),'Nearby obstruction rejects throw');check(s.UltimateAt==0,'Rejected throw does not spend ultimate');wall:Destroy()
 s.LastAction=-math.huge;local launched,projectile=A.throw(p,d);check(launched,'Ultimate launches')
 check(s.UltimateAt>workspace:GetServerTimeNow()+C.Ultimate.Cooldown-1,'Ultimate cooldown spent on launch')
 s.LastAction=-math.huge;check(not A.throw(p,d),'Ultimate cooldown rejects second throw')
 local deadline=workspace:GetServerTimeNow()+4
 repeat task.wait(.05) until #A.Projectiles==0 or workspace:GetServerTimeNow()>deadline
 check(#A.Projectiles==0,'Projectile collides/detonates within fuse')
 local zone=A.Zones[1];check(zone~=nil,'Ultimate creates gas zone')
 check(projectile.Travel<=C.Ultimate.MaxRange+.001,'Projectile travel hard cap')
 local wide=dummy('InsideWideUltimate',zone.Position+Vector3.new(20,2,0))
 local far=dummy('OutsideUltimateRadius',zone.Position+Vector3.new(27,2,0))
 task.wait(C.Ultimate.Growth+.5)
 check(zone.CurrentRadius==26 and zone.CurrentRadius>C.Tactical.Radius,'Ultimate wider fixed spread cap')
 check(wide.Humanoid.Health<1000,'Ultimate reaches beyond tactical range')
 check(far.Humanoid.Health==1000,'Outside ultimate cap unaffected')
 evidence.ultimateRadius=zone.CurrentRadius;evidence.ultimateTravel=projectile.Travel
 while workspace:GetServerTimeNow()<zone.Ends+.4 do check(zone.CurrentRadius<=C.Ultimate.Radius,'Ultimate never overshoots');task.wait(.25) end
 check(#A.Zones==0 and #A.Projectiles==0,'Ultimate automatically clears')
 check(s.Charges>=1,'Tactical charges recharge over time')
 -- Owner cleanup removes every owned object without affecting other owners.
 s.LastAction=-math.huge;s.Charges=1;check(A.deploy(p,d),'Deploy before cleanup');A.zone(p,position,'Ultimate')
 A.cleanup(p);check(#A.Traps==0 and #A.Zones==0 and #A.Projectiles==0,'Cleanup clears all owned effects')
end,debug.traceback)
root.Anchored=false;c:PivotTo(original);fixtures:Destroy()
output.Value=game.HttpService:JSONEncode({ok=ok,passed=checks,error=ok and '' or tostring(err),evidence=evidence})
