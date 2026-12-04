-- Play-only integration fixture, not mapped into production.
local p=game.Players:GetPlayers()[1];p:SetAttribute('SelectedHero','Vector')
repeat task.wait()until p.Character and p.Character:GetAttribute('HeroId')=='Vector'
task.wait(.6)
local A=require(game.ServerScriptService.HeroVectorAbilityService)
local Q=require(game.ReplicatedStorage.HeroAbilities.VectorQuery)
local C=require(game.ReplicatedStorage.HeroAbilities.VectorConfig)
local c=p.Character;local r=c.HumanoidRootPart;local checks={};local objects={}
local function check(name,value)checks[name]=value==true;assert(value,name)end
local function run()
 check('New combat rig validates',require(game.ReplicatedStorage.HeroMovement.HeroRig).validate(c))
 local floor=workspace:Raycast(r.Position,-Vector3.yAxis*25,Q.params(c));check('Start ground found',floor~=nil)
 local a=floor.Position+Vector3.yAxis*C.Zipline.PostHeight
 local b=a+Vector3.new(32,18,0)
 local line=A.deploy(p,a,b,{Wall=true,EndSurface=b-Vector3.xAxis*C.Zipline.WallStandoff,EndNormal=Vector3.xAxis})
 table.insert(objects,line)
 check('Wall clamp installed',line:FindFirstChild('WallAnchor')~=nil)
 check('Combat mast installed',line:FindFirstChild('ZiplineAnchor')~=nil)
 local cable=line.Start:FindFirstChild('Cable');check('Opaque rendered cable installed',cable and cable:IsA('Model')and #cable:GetChildren()==18)
 check('Cable segments visible',cable.Strand1.Transparency==0 and cable.Strand1.Size.Y>=.16)
 check('Can ride inclined wall route',A.ride(p,line))
 local before=r.Position;task.wait(.3);check('Inclined ride advances',(r.Position-before).Magnitude>5)
 A.finishRide(p,'surface QA',true)
 check('Wall ride dismount restores physics',not r.Anchored and not c.Humanoid.PlatformStand)
 check('Dismount momentum retained',r.AssemblyLinearVelocity.Magnitude>35)
end
local ok,err=pcall(run);A.release(p,'QA');A.finishRide(p,'QA');for _,o in objects do A.Lines[o]=nil;o:Destroy()end
workspace:SetAttribute('VectorCombatSurfaceQA',game.HttpService:JSONEncode({Passed=ok,Error=err,Checks=checks}))
print('[VectorCombatSurfaceQA]',ok,err or '')
