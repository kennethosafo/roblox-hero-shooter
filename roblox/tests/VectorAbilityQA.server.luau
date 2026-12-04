local p=game.Players:GetPlayers()[1];p:SetAttribute('SelectedHero','Vector');repeat task.wait()until p.Character and p.Character:GetAttribute('HeroId')=='Vector';task.wait(.6)
local A=require(game.ServerScriptService.HeroVectorAbilityService);local C=require(game.ReplicatedStorage.HeroAbilities.VectorConfig)
local checks={};local fixtures={};local function check(k,v)checks[k]=v==true;assert(v,k)end
local function run()
 local c=p.Character;local r=c.HumanoidRootPart;local s=A.States[p]
 local target=Instance.new('Part');target.Name='VectorQATarget';target.Anchored=true;target.Size=Vector3.new(12,6,6);target.Position=r.Position+Vector3.new(0,22,-40);target.Parent=workspace;table.insert(fixtures,target)
 check('Malformed grapple rejected',not A.handle(p,'Grapple',{Direction=Vector3.new(0/0,0,0)}));task.wait(.2)
 local direction=(target.Position-c.Head.Position).Unit;local began=r.Position
 check('Grapple accepted',A.handle(p,'Grapple',{Direction=direction}));check('One charge consumed',s.Charges==C.Grapple.Charges-1)
 task.wait(.45);local d=A.Grapples[p];check('Physical rope attached',d and d.Rope.Enabled and d.Rope.WinchEnabled)
 task.wait(.8);check('Physical movement',(r.Position-began).Magnitude>5);check('Speed remains bounded',r.AssemblyLinearVelocity.Magnitude<C.Grapple.SpeedCap+20)
 local velocity=r.AssemblyLinearVelocity;A.release(p,'QA');check('Release preserves velocity',(r.AssemblyLinearVelocity-velocity).Magnitude<.1);check('Release clears anchor',c:GetAttribute('GrappleAnchor')==nil);target:Destroy()
 s.RechargeAt=workspace:GetServerTimeNow()-.1;s.Charges=0;task.wait(.2);check('Charge recharges',s.Charges>0)
 task.wait(2.5)
 local q=require(game.ReplicatedStorage.HeroAbilities.VectorQuery);local floor=workspace:Raycast(r.Position,Vector3.new(0,-100,0),q.params(c));check('Ground available for route',floor~=nil)
 local a=Vector3.new(r.Position.X,floor.Position.Y+C.Zipline.PostHeight,r.Position.Z);local b=a+Vector3.new(45,0,0)
 local line=A.deploy(p,a,b);table.insert(fixtures,line);check('Route creates',A.Lines[line]~=nil)
 check('Can attach zipline',A.ride(p,line));check('Ride sets zipline state',c:GetAttribute('MovementState')=='Zipline')
 local before=r.Position;task.wait(.25);check('Ride moves',(r.Position-before).Magnitude>3)
 A.finishRide(p,'jumped',true);check('Dismount unanchors',not r.Anchored and not c.Humanoid.PlatformStand);check('Dismount keeps launch speed',r.AssemblyLinearVelocity.Magnitude>35)
 s.NextInput=0;c:SetAttribute('UsingSupply','ShieldCell');check('Healing rejects grapple',not A.handle(p,'Grapple',{Direction=direction}));c:SetAttribute('UsingSupply',nil)
 local hero=c:GetAttribute('HeroId');c:SetAttribute('HeroId','Echo');s.NextInput=0;check('Wrong hero rejected',not A.handle(p,'Grapple',{Direction=direction}));c:SetAttribute('HeroId',hero)
end
local ok,err=pcall(run);for _,v in fixtures do if v.Parent then v:Destroy()end end;A.release(p,'QA complete');A.finishRide(p,'QA complete');workspace:SetAttribute('VectorAbilityQA',game.HttpService:JSONEncode({Passed=ok,Error=err,Checks=checks}));print('[VectorAbilityQA]',ok,err or '')
