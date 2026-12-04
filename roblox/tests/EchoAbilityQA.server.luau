-- Play-only fixture; never mapped into production.
local p=game.Players:GetPlayers()[1];local A=require(game.ServerScriptService.HeroEchoAbilityService);local C=require(game.ReplicatedStorage.HeroAbilities.EchoConfig)
local results={};local function check(name,value)results[name]=value==true;assert(value,name)end
local function reset()A.clear(p);local s=A.States[p];s.NextInput=0;s.TacticalAt=0;s.UltimateAt=0;p.Character:SetAttribute('InputCaptured',true)end
local function count(kind)local n=0;for _,d in A.Decoys do if not kind or d.Kind==kind then n+=1 end end;return n end
local function run()
 check('Echo selected',p.Character:GetAttribute('HeroId')=='Echo');reset()
 check('Tactical accepted',A.handle(p,'Tactical'));local d=A.States[p].Tactical;local began=d.Model.PrimaryPart.Position
 check('Tactical rate limited',not A.handle(p,'Tactical'));task.wait(1)
 check('Forward travel',(d.Model.PrimaryPart.Position-began).Magnitude>5)
 check('Owner appearance exact',d.Model.Head.MeshId==p.Character.Head.MeshId)
 check('No cloned scripts',d.Model:FindFirstChildWhichIsA('LuaSourceContainer',true)==nil)
 local head=p.Character.Head;local direction=(d.Model.PrimaryPart.Position-head.Position).Unit
 check('Mimic enabled',A.handle(p,'Toggle',{Target=d.Model,Direction=direction})and d.Model:GetAttribute('Mimicking'))
 task.wait(.15)
 check('Malformed aim rejected',not A.handle(p,'Toggle',{Target=d.Model,Direction=Vector3.new(0/0,0,0)}))
 task.wait(.15)
 check('Mimic cancelled',A.handle(p,'Toggle',{Target=d.Model,Direction=direction})and not d.Model:GetAttribute('Mimicking'))
 check('Own shot preserves decoy',A.hit(d.Model.Head,p)and d.Model.Parent~=nil)
 local skip={};A.excludeFriendly(p,skip);check('Friendly ballistic exclusion',table.find(skip,d.Model)~=nil)
 local enemy={Neutral=true};check('Enemy hit destroys decoy',A.hit(d.Model.Head,enemy)and d.Model.Parent==nil)
 reset();check('Ultimate accepted',A.handle(p,'Ultimate'));check('Nine ultimate decoys',count('Ultimate')==9)
 check('Ultimate rate limited',not A.handle(p,'Ultimate'))
 local angles={};for _,x in A.Decoys do table.insert(angles,x.Forward);local dir=(x.Model.PrimaryPart.Position-head.Position);dir=dir.Magnitude>.1 and dir.Unit or Vector3.zAxis;check('Ultimate cannot mimic',not A.handle(p,'Toggle',{Target=x.Model,Direction=dir}))end
 check('Scatter directions differ',angles[1]:Dot(angles[2])<.99)
 for _,x in A.Decoys do x.Ends=workspace:GetServerTimeNow()-.1 end;task.wait(.2);check('Decoy expiry',count()==0)
 reset();p.Character:SetAttribute('UsingSupply','ShieldCell');check('Healing rejects cast',not A.handle(p,'Tactical'));p.Character:SetAttribute('UsingSupply',nil)
 local hero=p.Character:GetAttribute('HeroId');p.Character:SetAttribute('HeroId','Miasma');check('Wrong hero rejected',not A.handle(p,'Ultimate'));p.Character:SetAttribute('HeroId',hero)
 reset();A.handle(p,'Tactical');p.Character:FindFirstChildOfClass('Humanoid').Health=0;task.wait(.1);check('Death clears decoys',count()==0)
end
local ok,err=pcall(run);workspace:SetAttribute('EchoQA',game.HttpService:JSONEncode({Passed=ok,Error=err,Checks=results}));print('[EchoQA]',ok,err or '')
