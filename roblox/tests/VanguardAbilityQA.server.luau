-- Play-only server fixture. Never mapped into the production tree.
local A=require(game.ServerScriptService.HeroVanguardAbilityService)
local C=require(game.ReplicatedStorage.HeroAbilities.VanguardConfig)
local p=game.Players:GetPlayers()[1];local results={};local folder=Instance.new('Folder');folder.Name='VanguardQA';folder.Parent=workspace
local function check(n,ok,details)results[n]={Passed=not not ok,Details=details};workspace:SetAttribute('VanguardQAResults',game.HttpService:JSONEncode(results))end
local floor=Instance.new('Part');floor.Name='QAFloor';floor.Anchored=true;floor.Size=Vector3.new(310,1,180);floor.Position=Vector3.new(300,.5,-30);floor.Parent=folder
local function target(name,pos)
 local c=Instance.new('Model');c.Name=name;c:SetAttribute('WeaponTarget',true);c:SetAttribute('Shield',50);c:SetAttribute('MaxShield',50)
 local root=Instance.new('Part');root.Name='HumanoidRootPart';root.Size=Vector3.new(1,2,1);root.Anchored=true;root.Position=pos;root.Parent=c
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.Parent=c;c.PrimaryPart=root;c.Parent=folder;return c,h
end
local open,h=target('OpenTarget',Vector3.new(250,2.5,4));local covered=target('CoveredTarget',Vector3.new(258,2.5,0));local far=target('FarTarget',Vector3.new(250,2.5,16))
local wall=Instance.new('Part');wall.Name='Cover';wall.Anchored=true;wall.Size=Vector3.new(1,12,15);wall.Position=Vector3.new(254,6,0);wall.Parent=folder
A.blast(p,Vector3.new(250,1,0))
check('ShieldFirst40Damage',open:GetAttribute('Shield')==10 and h.Health==100,{Shield=open:GetAttribute('Shield'),Health=h.Health})
check('CoverBlocksDamage',covered:GetAttribute('Shield')==50)
check('RadiusLimited',far:GetAttribute('Shield')==50)
check('SlowApplied',(open:GetAttribute('ArtillerySlowUntil')or 0)>workspace:GetServerTimeNow())
local roof=Instance.new('Part');roof.Name='Roof';roof.Anchored=true;roof.Size=Vector3.new(90,2,100);roof.Position=Vector3.new(360,14,-28);roof.Parent=folder
check('RoofRejectsMissiles',A.barrage(p,Vector3.new(360,1,0),Vector3.new(0,0,-1))==0)
local state=A.States[p];local before=state.Charges
check('RejectsNaN',not A.handle(p,'Smoke',{Direction=Vector3.new(0/0,0,-1)})and state.Charges==before)
local ch=p.Character;ch:SetAttribute('UsingSupply','ShieldCell');check('RejectsWhileHealing',not A.handle(p,'Smoke',{Direction=Vector3.new(0,0,-1)}));ch:SetAttribute('UsingSupply',nil)
local hero=ch:GetAttribute('HeroId');ch:SetAttribute('HeroId','Echo');check('RejectsWrongHero',not A.handle(p,'Smoke',{Direction=Vector3.new(0,0,-1)}));ch:SetAttribute('HeroId',hero)
local duration=C.Tactical.Duration;C.Tactical.Duration=1.2;A.smoke(p,Vector3.new(280,1,-20),Vector3.new(0,0,-1));C.Tactical.Duration=duration
local initial=#A.Smokes;task.wait(1.4);check('SmokeExpires',initial>=3 and #A.Smokes==0)
local victim,vh=target('BarrageTarget',Vector3.new(200,2.5,0))
local n=A.barrage(p,Vector3.new(200,1,0),Vector3.new(0,0,-1));check('FifteenMissilesQueued',n==15,n)
check('NoDamageOnWarning',victim:GetAttribute('Shield')==50)
task.wait(2.1)
local landed=0;for _,m in A.Missiles do if m.Landed then landed+=1 end end
check('LandBeforeDetonation',landed>0 and victim:GetAttribute('Shield')==50,landed)
task.wait(3)
check('DetonationDamagesAfterDelay',victim:GetAttribute('Shield')==10 and vh.Health==100,{Shield=victim:GetAttribute('Shield'),Health=vh.Health})
task.wait(1.7);check('MissilesCleaned',#A.Missiles==0,#A.Missiles)
workspace:SetAttribute('VanguardQADone',true)
