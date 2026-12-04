local p=game.Players:GetPlayers()[1];p:SetAttribute('SelectedHero','Echo');repeat task.wait()until p.Character and p.Character:GetAttribute('HeroId')=='Echo';task.wait(.5)
local A=require(game.ServerScriptService.HeroEchoAbilityService);local S=require(game.ServerScriptService.HeroWeaponService);local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory)
local checks={};local function check(k,v)checks[k]=v==true;assert(v,k)end
local function run()
 local c=p.Character;local r=c.HumanoidRootPart;local h=c.Humanoid
 local gun=I.weapon('AR_L','GravityQA');gun.Magazine=28;local ws=S.States[p];ws.Inventory.Slots={gun,false};ws.Inventory.Active=1;ws.Holstered=false;S.Held(p);S.Send(p)
 A.States[p].NextInput=0;A.States[p].TacticalAt=0;check('Tactical creates',A.handle(p,'Tactical'));local d=A.States[p].Tactical
 -- Lift only the fixture decoy, not the player, well above the old ray reach.
 d.Model:PivotTo(d.Model:GetPivot()+Vector3.new(0,30,0));d.Travel=d.Distance;d.Mimic=true;d.Model:SetAttribute('Mimicking',true)
 task.wait(1.5)
 local ground=workspace:Raycast(d.Model.PrimaryPart.Position,Vector3.new(0,-100,0),require(game.ReplicatedStorage.HeroAbilities.VectorQuery).params(c))
 check('Airborne decoy lands',ground and math.abs(d.Model.PrimaryPart.Position.Y-ground.Position.Y-d.RootHeight)<.5)
 local model=d.Model:FindFirstChild('EquippedWeapon');local weld=model and model.PrimaryPart:FindFirstChild('DecoyWeaponHold')
 check('Decoy gun uses hand motor',weld and weld:IsA('Motor6D')and weld.Part0==d.Model.RightHand)
 check('Grip offset exact',weld and weld.C0:ToObjectSpace(require(game.ReplicatedStorage.HeroWeapons.WeaponHandling).contact(d.Model.RightHand)*model.PrimaryPart.GripPoint.CFrame:Inverse()).Position.Magnitude<.001)
 local before={};for _,v in workspace.WeaponLoot:GetChildren()do before[v]=true end
 S.Drop(r.Position+Vector3.new(5,25,0),'Supply','ShieldCell');local drop
 for _,v in workspace.WeaponLoot:GetChildren()do if not before[v]then drop=v end end
 check('Loot created',drop~=nil);local y=drop:GetPivot().Y;task.wait(1.5)
 check('Loot falls',drop:GetPivot().Y<y-15);check('Loot settles',drop:GetAttribute('LootSettled')==true)
 local box,size=drop:GetBoundingBox();check('Loot bottom rests on floor',math.abs(box.Position.Y-size.Y*.5)<.2)
 drop:Destroy();A.clear(p)
end
local ok,err=pcall(run);workspace:SetAttribute('GravityRepairQA',game.HttpService:JSONEncode({Passed=ok,Error=err,Checks=checks}));print('[GravityRepairQA]',ok,err or '')
