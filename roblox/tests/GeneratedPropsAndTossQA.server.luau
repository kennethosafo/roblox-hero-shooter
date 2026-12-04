-- Play-only integration checks for generated presentation and short tactical toss.
local F=game.ReplicatedStorage.HeroWeapons;local P=require(F.GeneratedPropVisual);local V=require(F.SupplyVisual)
local A=require(game.ServerScriptService.HeroGasAbilityService);local S=require(game.ServerScriptService.HeroWeaponService)
local C=require(game.ReplicatedStorage.HeroAbilities.GasAbilityConfig)
local p=game.Players:GetPlayers()[1];local c=p.Character;local root=c.HumanoidRootPart;local original=c:GetPivot()
local output=Instance.new('StringValue');output.Name='GeneratedPropsQAResult';output.Parent=game.ReplicatedStorage
local checks=0;local evidence={};local fixtures=Instance.new('Folder');fixtures.Name='GeneratedPropsQAFixtures';fixtures.Parent=workspace
local function check(v,msg)assert(v,msg);checks+=1 end
local function meshOnly(m)
 local meshes=0
 for _,d in m:GetDescendants() do
  check(not d:IsA('LuaSourceContainer'),'No prop scripts')
  if d:IsA('BasePart') then
   check(d.Transparency>=.99 or d:IsA('MeshPart'),'Visible geometry is generated mesh')
   check(not d.CanCollide and not d.CanQuery and not d.CanTouch,'Prop collision disabled')
   if d:IsA('MeshPart') then meshes+=1;check(d.MeshId~='','Mesh content assigned') end
  end
 end
 check(meshes>0,'Has generated meshes');check(m:GetAttribute('GeneratedProp')==true,'Generated marker');check(m.PrimaryPart~=nil,'Stable origin root')
end
local ok,err=xpcall(function()
 for _,id in {'ShieldCell','ShieldBattery','HealthPack','MedKit','BackpackWhite','BackpackBlue','BackpackPurple','GasTrap','GasGrenade','AmmoLight','AmmoHeavy','AmmoEnergy','AmmoShells'} do local m=P.build(id);meshOnly(m);m:Destroy()end
 for _,id in {'White','Blue','Purple'} do local m=V.backpack(id);check(m:GetAttribute('BackpackId')==id,'Backpack identity');m:Destroy()end
 for _,m in workspace.WeaponLoot:GetChildren() do
  local k=m:GetAttribute('LootKind')
  if k=='Supply' or k=='Ammo' or k=='Backpack' then meshOnly(m);check(m.PrimaryPart:FindFirstChild('LootPrompt')~=nil,'Native pickup prompt') end
 end
 -- Drop operations must clone generated mesh templates, retaining quantities.
 S.Drop(Vector3.new(-55,1,-20),'Ammo',{Id='Light',Amount=17})
 local drop=workspace.WeaponLoot:FindFirstChild('Dropped_Light');check(drop~=nil,'Ammo drop exists');check(S.Loot[drop].Amount==17,'Ammo amount retained');meshOnly(drop);drop:Destroy()
 S.Drop(Vector3.new(-55,1,-20),'Supply','ShieldCell');local supply=workspace.WeaponLoot:FindFirstChild('Dropped_ShieldCell');meshOnly(supply);supply:Destroy()
 A.cleanup(p);local state=A.States[p];state.Charges=3;state.RechargeAt=nil;state.LastAction=-math.huge;A.sync(p)
 root.Anchored=true;c:PivotTo(CFrame.new(-90,3.45,-25))
 local d=Vector3.new(0,0,-1);local before=state.Charges
 check(not A.toss(p,Vector3.zero,1),'Invalid toss direction rejected');check(state.Charges==before,'Rejected toss free')
 state.LastAction=-math.huge;c:SetAttribute('UsingSupply','ShieldCell');check(not A.toss(p,d,1),'No toss while healing');c:SetAttribute('UsingSupply',nil)
 state.LastAction=-math.huge;local success,projectile=A.toss(p,d,1);check(success,'Short toss launches')
 check(#A.Projectiles==1 and #A.Traps==0,'Trap arms only after landing');check(state.Charges==2,'Toss consumes exactly one charge');check(c:GetAttribute('GasTrapsPlaced')==1,'Flying trap reserves active slot')
 local deadline=workspace:GetServerTimeNow()+3
 repeat task.wait(.05) until #A.Projectiles==0 or workspace:GetServerTimeNow()>deadline
 check(#A.Projectiles==0 and #A.Traps==1,'Toss lands as trap');local trap=A.Traps[1]
 meshOnly(trap.Model);check(projectile.Travel<=C.Toss.MaxRange+.001,'Hard short-throw travel cap');evidence.tossTravel=projectile.Travel
 task.wait(C.Tactical.ArmTime+.2);check(trap.Model:GetAttribute('Armed')==true,'Landed trap arms')
 local target=Instance.new('Model');target.Name='TossTriggerTarget';target:SetAttribute('WeaponTarget',true)
 local part=Instance.new('Part');part.Name='HumanoidRootPart';part.Size=Vector3.new(1,2,1);part.Anchored=true;part.Position=trap.Position+Vector3.new(3,2,0);part.Parent=target
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.MaxHealth=500;h.Health=500;h.Parent=target;target.PrimaryPart=part;target.Parent=fixtures
 task.wait(.5);check(trap.Triggered==true,'Thrown trap retains enemy proximity trigger');task.wait(1.6);check(h.Health<500,'Thrown trap gas damages enemy')
 A.cleanup(p);state.Charges=3
 for i=1,3 do state.LastAction=-math.huge;check(A.toss(p,d,.7),'Flying trap '..i)end
 state.LastAction=-math.huge;state.Charges=3;check(not A.toss(p,d,1),'Flying traps count towards max active');check(not A.deploy(p,d),'Cannot bypass flying limit with tap')
 A.cleanup(p);check(#A.Projectiles==0 and #A.Traps==0 and #A.Zones==0,'Cleanup removes airborne/ground gas objects')
 state.Charges=3;state.RechargeAt=nil;A.sync(p)
end,debug.traceback)
root.Anchored=false;c:PivotTo(original);fixtures:Destroy()
output.Value=game.HttpService:JSONEncode({ok=ok,passed=checks,error=ok and '' or tostring(err),evidence=evidence})
