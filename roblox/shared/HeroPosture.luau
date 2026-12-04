-- Shared absolute poses and rig-specific foot-height compensation.
local P={}
local function angles(x,y,z) return CFrame.Angles(math.rad(x),math.rad(y or 0),math.rad(z or 0)) end
-- Shared arm intent for body and FPS interaction rig; tuned on the real Miasma joints.
function P.armTargets(name,ziplinePhase)
 local t={}
 if name=="Zipline" then
  for _,side in {"Left","Right"} do
   local sign=side=="Left" and -1 or 1
   t[side.."Shoulder"]=angles(-8,0,-sign*35)
   t[side.."Elbow"]=angles(15);t[side.."Wrist"]=CFrame.identity
  end
  if ziplinePhase~="Exit" then
   t.RightShoulder=angles(160,105,-60)
   t.RightElbow=angles(40);t.RightWrist=angles(25)
  end
 elseif name=="Slide" then
  -- Elbows folded back beside the ribs, hands close to the abdomen.
  t.RightShoulder=angles(40,110,-80);t.RightElbow=angles(125);t.RightWrist=angles(-5,-10,-8)
  t.LeftShoulder=angles(35,-110,80);t.LeftElbow=angles(115);t.LeftWrist=angles(5,10,8)
 end
 return t
end
function P.targets(name,phase,speed,ziplinePhase)
 local t={Root=CFrame.identity,Waist=CFrame.identity,Neck=CFrame.identity}
 local moving=math.clamp((speed or 0)/8,0,1)
 for _,side in {"Left","Right"} do
  local sign=side=="Left" and -1 or 1
  if name=="Zipline" then
   t[side.."Hip"]=angles(12);t[side.."Knee"]=angles(-24);t[side.."Ankle"]=angles(12)
  elseif name=="Slide" then
   -- Seated slide: lead leg reaches forward, trailing knee folds; torso reclines.
   t.Root=angles(24,0,5);t.Waist=angles(-8);t.Neck=angles(-12)
   local lead=side=="Left"
   t[side.."Hip"]=angles(lead and 65 or 90,0,sign*4)
   t[side.."Knee"]=angles(lead and -12 or -110)
   t[side.."Ankle"]=angles(lead and -77 or -4)
  else
   -- Athletic crouch: hips back, chest slightly forward, head level; not a kneel.
   t.Root=CFrame.new(0,0,.18);t.Waist=angles(-22);t.Neck=angles(18)
   local stride=math.sin(phase or 0)*sign*moving
   t[side.."Hip"]=angles(55+stride*12,0,sign*3)
   t[side.."Knee"]=angles(-110-math.max(0,stride)*18)
   t[side.."Ankle"]=angles(55-stride*12+math.max(0,stride)*18)
   t[side.."Shoulder"]=angles(12-stride*9,0,-sign*35);t[side.."Elbow"]=angles(35)
  end
 end
 for n,cf in P.armTargets(name,ziplinePhase) do t[n]=cf end
 return t
end
function P.joints(ch)
 local j={}
 for _,v in ch:GetDescendants() do
  if v:IsA("Motor6D") or v:IsA("AnimationConstraint") then j[v.Name]=v end
 end
 return j
end
local function sole(joints,targets,side)
 local cf=CFrame.identity
 for _,name in {"Root",side.."Hip",side.."Knee",side.."Ankle"} do
  local j=joints[name];if not j then return nil end
  cf=cf*j.C0*(targets[name] or CFrame.identity)*j.C1:Inverse()
 end
 local foot=joints[side.."Ankle"].Part1
 -- Relative lowest bounding-box corner; compare the same mesh in both poses.
 local size=foot.Size*.5
 local lowest=math.huge
 for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
  lowest=math.min(lowest,(cf*Vector3.new(size.X*x,size.Y*y,size.Z*z)).Y)
 end end end
 return lowest
end
function P.drop(joints,targets)
 local lift=math.huge
 for _,side in {"Left","Right"} do
  local before=sole(joints,{},side);local after=sole(joints,targets,side)
  if before and after then lift=math.min(lift,after-before) end
 end
 return lift==math.huge and 0 or math.max(0,lift)
end
function P.hipDrop(ch,name)
 return math.clamp(P.drop(P.joints(ch),P.targets(name)),0,1.6)
end
function P.strafeTargets(localVelocity,phase,speed)
 local lateral=math.clamp(localVelocity.X/math.max(speed,1),-1,1)
 if math.abs(lateral)<.05 then return {} end
 local stride=math.sin(phase or 0)*lateral
 local leftLift=math.max(0,stride);local rightLift=math.max(0,-stride)
 return {Waist=angles(0,0,-lateral*2),LeftHip=angles(-leftLift*8,-lateral*12,lateral*4+stride*13),RightHip=angles(-rightLift*8,-lateral*12,lateral*4-stride*13),LeftKnee=angles(leftLift*18),RightKnee=angles(rightLift*18),LeftAnkle=angles(-leftLift*10,0,-lateral*4),RightAnkle=angles(-rightLift*10,0,-lateral*4)}
end
-- Imported v3 rig: explicitly animate its Motor6Ds when stock R15 tracks do
-- not evaluate. Arms remain owned by CharacterHolding and its hand-contact IK.
function P.gaitTargets(velocity,phase,running,weight)
 -- Continuous walk/run blend. Weight includes start/stop and airborne easing.
 local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
 local amount=math.clamp(weight or 0,0,1);local run=math.clamp(running or 0,0,1)
 local forward=math.clamp(-velocity.Z/math.max(speed,1),-1,1)
 local lateral=math.clamp(velocity.X/math.max(speed,1),-1,1)
 local t={Root=angles(-(2+run*3)*amount),Waist=angles(0,math.sin(phase)*1.5*amount,-lateral*1.5*amount)}
 for _,side in {'Left','Right'}do
  local cycle=phase+(side=='Left'and math.pi or 0)
  local swing=math.sin(cycle)
  -- The rear leg folds for recovery; the planted leg stays long. Modest knee
  -- lift and near-level ankles avoid the previous marching/toe-flick motion.
  local recovery=math.max(0,-math.cos(cycle))^2
  local hip=swing*(20+run*12)*forward*amount
  local knee=(3+recovery*(24+run*18))*amount
  local toe=swing*(4+run*3)*forward*amount
  t[side..'Hip']=angles(hip,-lateral*5*amount,swing*lateral*(12+run*3)*amount)
  t[side..'Knee']=angles(-knee)
  t[side..'Ankle']=angles(-hip+knee+toe,0,-swing*lateral*8*amount)
 end
 return t
end
return P
