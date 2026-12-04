-- Geometry/config regression checks for the current no-climbing prototype.
local folder=game.ReplicatedStorage:FindFirstChild("HeroMovement");assert(folder)
local function fresh(module)
 local copy=module:Clone();copy.Parent=folder;local value=require(copy);copy:Destroy();return value
end
local Query=fresh(folder.MovementQuery)
local Posture=fresh(folder.HeroPosture)
local cfg=fresh(folder.MovementConfig)
local fixture=Instance.new("Model");fixture.Name="HeroMovementValidationFixture";fixture.Parent=workspace
local rig=Instance.new("Model");rig.Parent=fixture
local root=Instance.new("Part");root.Name="HumanoidRootPart";root.Size=Vector3.new(2,2,1);root.Anchored=true;root.Position=Vector3.new(330,1.9,0);root.Parent=rig
local h=Instance.new("Humanoid");h.RequiresNeck=false;h.HipHeight=0;h.Parent=rig
local roof=Instance.new("Part");roof.Size=Vector3.new(10,.6,10);roof.Position=Vector3.new(330,4.6,0);roof.Anchored=true;roof.Parent=fixture
local checks={}
local function check(name,value)table.insert(checks,{name=name,passed=not not value})end
local ok,err=pcall(function()
 check("Finite direction",Query.finite(Vector3.new(0,0,-1)))
 check("Reject non-vector",not Query.finite("invalid"))
 check("Reject NaN",not Query.finite(Vector3.new(0/0,0,0)))
 check("Climbing query removed",Query.findClimb==nil and Query.ledgeMode==nil)
 check("Climbing defaults removed",cfg.MaxClimbHeight==nil and cfg.HangTimeout==nil)
 check("Cannot stand beneath roof",not Query.canStand(rig,1.1))
 root.Position=Vector3.new(345,1.9,0)
 check("Can stand in open space",Query.canStand(rig,1.1))
 local hero=game.ServerStorage.HeroCharacters.Miasma
 local crouch=Posture.hipDrop(hero,"Crouch");local slide=Posture.hipDrop(hero,"Slide")
 check("Crouch hip drop bounded",crouch>.3 and crouch<1.6)
 check("Slide lower than crouch",slide>crouch and slide<=1.6)
 local targets=Posture.targets("Slide")
 check("Asymmetric slide legs",targets.LeftKnee~=targets.RightKnee)
 local joints=Posture.joints(hero)
 local function hand(pose,side)
  local cf=CFrame.identity
  for _,name in {"Root","Waist",side.."Shoulder",side.."Elbow",side.."Wrist"} do
   local j=joints[name];cf=cf*j.C0*(pose[name] or CFrame.identity)*j.C1:Inverse()
  end
  return cf
 end
 local zip=Posture.targets("Zipline")
 local grip=hand(zip,"Right")*hero.RightHand.RightGripAttachment.CFrame
 check("Zip grip fitted to cable",(grip.Position-Vector3.new(0,2.4,-.65)).Magnitude<.1)
 check("Zip free arm lowered",hand(zip,"Left").Y<-.5 and hand(zip,"Right").Y>2)
 local x=Posture.targets("Zipline",0,0,"Exit")
 check("Zip exit releases raised arm",hand(x,"Right").Y<-.5)
 local ex=targets.RightElbow:ToEulerAnglesXYZ()
 check("Slide elbows tucked near torso",math.deg(ex)>100 and math.abs(hand(targets,"Right").Z)<1)

end)
fixture:Destroy();assert(ok,err)
local failed=0;for _,c in checks do if not c.passed then failed+=1 end end
return {passed=failed==0,total=#checks,failures=failed,checks=checks}
