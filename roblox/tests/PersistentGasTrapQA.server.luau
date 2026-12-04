-- Play-only. Covers persistent seven-trap rotation, recall security and shared aim physics.
local A=require(game.ServerScriptService.HeroGasAbilityService);local F=game.ReplicatedStorage.HeroAbilities
local C=require(F.GasAbilityConfig);local B=require(F.GasTrajectory);local p=game.Players:GetPlayers()[1];local c=p.Character;local r=c.HumanoidRootPart
local out=Instance.new('StringValue');out.Name='PersistentTrapQAResult';out.Parent=game.ReplicatedStorage
local n=0;local evidence={};local original=c:GetPivot();local fixtures=Instance.new('Folder');fixtures.Name='PersistentTrapQAFixtures';fixtures.Parent=workspace
local function check(v,msg)assert(v,msg);n+=1 end
local function move(pos)c:PivotTo(CFrame.new(pos));r.AssemblyLinearVelocity=Vector3.zero end
local ok,err=xpcall(function()
 A.cleanup(p);local s=A.States[p];s.Charges=3;s.LastAction=-math.huge;s.RechargeAt=nil;A.sync(p);r.Anchored=true;move(Vector3.new(-110,3.45,-30))
 local d=Vector3.new(0,0,-1);local first
 for i=1,7 do
  s.Charges=3;s.LastAction=-math.huge;move(Vector3.new(-110+(i-1)*5,3.45,-30))
  local accepted,t=A.deploy(p,d);check(accepted,'Deploy trap '..i);first=first or t
  check(t.Ends==nil and t.Model:GetAttribute('EndAt')==nil,'No untriggered lifetime')
  check(select(2,t.Model:GetBoundingBox()).Y>=2.95,'Larger three-stud trap')
 end
 check(#A.Traps==7,'Seven deployed');s.Charges=3;s.LastAction=-math.huge
 local second=A.Traps[2];local accepted,eighth=A.deploy(p,d);check(accepted and #A.Traps==7,'Eighth rotates without increasing cap');check(not first.Model.Parent,'Oldest trap recalled');check(second.Model.Parent~=nil,'Second trap retained')
 s.Charges=3;s.LastAction=-math.huge;check(A.deploy(p,d),'Ninth placement');check(not second.Model.Parent and #A.Traps==7,'Rotation remains oldest first')
 local target=A.Traps[1];local targetPos=target.Position
 move(targetPos+Vector3.new(0,2,80));local head=c.Head.Position;local aim=(targetPos-head).Unit
 s.Charges=0;check(A.recall(p,target.Model,aim),'Look-to-recall at 80 studs');check(s.Charges==1 and not target.Model.Parent,'Recall refunds once');check(not A.recall(p,target.Model,aim) and s.Charges==1,'No duplicate refund')
 target=A.Traps[1];move(target.Position+Vector3.new(0,2,80));head=c.Head.Position;aim=(target.Position-head).Unit
 check(not A.recall(p,target.Model,-aim),'Cannot recall while looking away')
 local wall=Instance.new('Part');wall.Name='RecallWall';wall.Size=Vector3.new(15,12,1);wall.Anchored=true;wall.Position=(head+target.Position)/2;wall.Parent=fixtures
 check(not A.recall(p,target.Model,aim),'Cover blocks recall');wall:Destroy()
 local owner=target.Owner;target.Owner={};check(not A.recall(p,target.Model,aim),'Foreign owner rejected');target.Owner=owner
 move(target.Position+Vector3.new(0,2,C.Tactical.RecallRange+20));head=c.Head.Position;aim=(target.Position-head).Unit;check(not A.recall(p,target.Model,aim),'Recall range enforced')
 -- The old 45-second deadline has no representation on any unused trap.
 for _,t in A.Traps do check(t.Ends==nil and t.Model.Parent~=nil,'Unused trap stays armed without deadline')end
 -- Gas duration starts on burst and still clears both zone and used canister.
 target=A.Traps[1];check(A.trigger(target),'Trigger gas');check(target.Ends~=nil and target.Ends>workspace:GetServerTimeNow(),'Gas timer starts only on burst')
 check(not A.recall(p,target.Model,(target.Position-c.Head.Position).Unit),'Burst trap cannot refund')
 target.Ends=workspace:GetServerTimeNow()-.1;target.Zone.Ends=target.Ends;task.wait(.35);check(not target.Model.Parent,'Used canister expires');check(not target.Zone.Model.Parent,'Released cloud expires')
 -- Reserve a thrown trap slot before it lands and cap at seven during flight.
 A.cleanup(p);s.Charges=3;s.LastAction=-math.huge;move(Vector3.new(-110,3.45,-30))
 for i=1,7 do local t=A.plant(p,c,Vector3.new(-100+i*4,1.5,-45));check(t.Model.Parent~=nil,'Persistent fixture '..i) end
 local oldest=A.Traps[1];s.LastAction=-math.huge;local tossed,projectile=A.toss(p,d,1);check(tossed,'Toss at capacity');check(not oldest.Model.Parent,'Airborne eighth recalls oldest');check(#A.Traps+#A.Projectiles==7,'Airborne slot cap')
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={c,workspace.MiasmaAbilities,workspace:FindFirstChild('WeaponLoot')}
 local points,predicted,valid=B.predict(c.Head.Position,d,'Tactical',1,params);check(valid and #points>3,'Trajectory predicts landing')
 local deadline=workspace:GetServerTimeNow()+3;repeat task.wait(.05) until #A.Projectiles==0 or workspace:GetServerTimeNow()>deadline
 check(#A.Projectiles==0 and #A.Traps==7,'Toss lands without cap growth');local landed
 for _,t in A.Traps do if t.Order==projectile.Order then landed=t end end
 check(landed~=nil,'Landing preserves launch order');local error=(landed.Position-predicted).Magnitude;evidence.previewError=error;check(error<.75,'Preview agrees with server tactical landing')
 A.cleanup(p);s.Charges=3;s.LastAction=-math.huge;s.UltimateAt=0
 local _,prediction,legal=B.predict(c.Head.Position,d,'Ultimate',1,params);check(legal,'Ultimate prediction legal')
 local launched,ult=A.throw(p,d);check(launched,'Ultimate launch');repeat task.wait(.05) until #A.Projectiles==0
 local zone=A.Zones[1];local err=(zone.Position-prediction).Magnitude;evidence.ultimatePreviewError=err;check(err<.75,'Ultimate preview agrees with server impact');A.cleanup(p)
 s.Charges=3;s.RechargeAt=nil;s.UltimateAt=0;A.sync(p)
end,debug.traceback)
r.Anchored=false;c:PivotTo(original);fixtures:Destroy();out.Value=game.HttpService:JSONEncode({ok=ok,passed=n,error=ok and '' or tostring(err),evidence=evidence})
