local p=game.Players:GetPlayers()[1];local A=require(game.ServerScriptService.HeroEchoAbilityService);local S=require(game.ServerScriptService.HeroWeaponService);local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory)
local results={};local function check(k,v)results[k]=v==true;assert(v,k)end
local function reset()A.clear(p);A.States[p].TacticalAt=0;A.States[p].NextInput=0 end
local function run()
 reset();local r=p.Character.HumanoidRootPart;local forward=r.CFrame.LookVector;forward=Vector3.new(forward.X,0,forward.Z).Unit
 local wall=Instance.new('Part');wall.Name='EchoQAWall';wall.Anchored=true;wall.Size=Vector3.new(12,10,1);wall.CFrame=CFrame.lookAt(r.Position+forward*7,r.Position+forward*8);wall.Parent=workspace
 check('Wall cast accepted',A.handle(p,'Tactical'));local d=A.States[p].Tactical;task.wait(.8)
 check('Decoy stops before wall',(d.Model.PrimaryPart.Position-r.Position).Magnitude<7);wall:Destroy();reset()
 local ws=S.States[p];local gun=I.weapon('AR_L','EchoEnergyQA');gun.Magazine=30;ws.Inventory.Slots={gun,false};ws.Inventory.Active=1;ws.Inventory.Ammo.Energy=200;ws.Holstered=false;ws.SwitchUntil=0;ws.Reloading=nil;S.Held(p);S.Send(p)
 A.handle(p,'Tactical');d=A.States[p].Tactical;task.wait(1.5)
 local prop=d.Model:FindFirstChild('EquippedWeapon');check('Gun cloned',prop~=nil)
 for _,w in prop:GetDescendants()do if w:IsA('WeldConstraint')or w:IsA('JointInstance')then check('Equipment joints stay in clone',(not w.Part0 or w.Part0:IsDescendantOf(d.Model))and(not w.Part1 or w.Part1:IsDescendantOf(d.Model)))end end
 -- Treat this fixture as an enemy-owned decoy; the shooter still uses real Fire.
 d.Owner={Neutral=true,UserId=-999,Character=p.Character};d.Travel=d.Distance
 local origin=p.Character.Head.Position;local dir=(d.Model.Head.Position-origin).Unit
 ws.Aiming=true;ws.AimStarted=os.clock()-3;gun.NextShot=0
 local accepted,reason=S.Fire(p,{Uid=gun.Uid,Origin=origin,Direction=dir,Aiming=true,AimBlend=1})
 check('Authoritative bullet accepted',accepted==true);check('Bullet destroys enemy decoy',d.Model.Parent==nil)
 reset();task.wait(.2)
end
local ok,err=pcall(run);local wall=workspace:FindFirstChild('EchoQAWall');if wall then wall:Destroy()end
workspace:SetAttribute('EchoCollisionQA',game.HttpService:JSONEncode({Passed=ok,Error=err,Checks=results}));print('[EchoCollisionQA]',ok,err or '')
