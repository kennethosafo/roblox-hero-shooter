-- Two-bone pose solver for the existing generated R15 joints; no substitute arms.
local Pose={}
local function rotationBetween(a,b)
 a=a.Unit;b=b.Unit;local dot=math.clamp(a:Dot(b),-1,1)
 if dot>.99999 then return CFrame.identity end
 local cross=a:Cross(b)
 if cross.Magnitude<1e-5 then cross=a:Cross(math.abs(a.Y)<.9 and Vector3.yAxis or Vector3.xAxis) end
 return CFrame.fromAxisAngle(cross.Unit,math.acos(dot))
end
function Pose.arm(joints,side,target,handRotation,elbowPole,wristTwistShare)
 local shoulder,elbow,wrist=joints[side..'Shoulder'],joints[side..'Elbow'],joints[side..'Wrist']
 if not shoulder or not elbow or not wrist then return end
 local start=shoulder.Part0.CFrame*shoulder.C0
 local upper=(shoulder.C1:Inverse()*elbow.C0).Position
 local lower=(elbow.C1:Inverse()*wrist.C0).Position
 local a,b=upper.Magnitude,lower.Magnitude
 if a<.01 or b<.01 then return end
 handRotation=handRotation or CFrame.identity
 target+=handRotation:VectorToWorldSpace(wrist.C1.Position)
 local delta=target-start.Position;local length=math.clamp(delta.Magnitude,math.abs(a-b)+.01,a+b-.01)
 local direction=delta.Magnitude>.01 and delta.Unit or -Vector3.yAxis
 local preference=start:VectorToWorldSpace(elbowPole or Vector3.new(side=='Right' and 1 or -1,-1,.25))
 local bend=preference-direction*preference:Dot(direction)
 if bend.Magnitude<.01 then bend=start.RightVector end
 local x=(a*a-b*b+length*length)/(2*length)
 local mid=start.Position+direction*x+bend.Unit*math.sqrt(math.max(0,a*a-x*x))
 shoulder.Transform=rotationBetween(upper,start:VectorToObjectSpace(mid-start.Position))
 local elbowFrame=start*shoulder.Transform*shoulder.C1:Inverse()*elbow.C0
 elbow.Transform=rotationBetween(lower,elbowFrame:VectorToObjectSpace(start.Position+direction*length-mid))
 local wristFrame=elbowFrame*elbow.Transform*elbow.C1:Inverse()*wrist.C0
 -- Put axial rotation into the forearm instead of crumpling it all at the wrist.
 if wristTwistShare and wristTwistShare>0 then
  local desired=wristFrame.Rotation:Inverse()*handRotation.Rotation*wrist.C1.Rotation
  local axis,angle=desired:ToAxisAngle()
  local basis=elbow.C1:Inverse()*wrist.C0
  local twistAxis=basis.Rotation:VectorToObjectSpace(lower.Unit)
  local projection=(axis*math.sin(angle/2)):Dot(twistAxis)
  local twist=2*math.atan2(projection,math.cos(angle/2))
  twist=(twist+math.pi)%(2*math.pi)-math.pi
  elbow.Transform=elbow.Transform*CFrame.fromAxisAngle(lower.Unit,twist*wristTwistShare)
  wristFrame=elbowFrame*elbow.Transform*elbow.C1:Inverse()*wrist.C0
 end
 wrist.Transform=wristFrame.Rotation:Inverse()*handRotation.Rotation*wrist.C1.Rotation
end
-- Rest/free hand follows the arm chain instead of retaining the mesh's A-pose.
function Pose.relax(joints,side,body,phase,speed,runWeight)
 local shoulder,elbow,wrist=joints[side..'Shoulder'],joints[side..'Elbow'],joints[side..'Wrist']
 if not shoulder or not elbow or not wrist then return end
 local sign=side=='Right' and 1 or -1
 local run=math.clamp(runWeight or 0,0,1)
 local swing=math.sin(phase)*sign*math.clamp(speed/24,0,1)*(.24+run*.15)
 local start=shoulder.Part0.CFrame*shoulder.C0
 local upper=(shoulder.C1:Inverse()*elbow.C0).Position
 local lower=(elbow.C1:Inverse()*wrist.C0).Position
 local down=body:VectorToWorldSpace(Vector3.new(sign*.09,-1,.04+swing).Unit)
 shoulder.Transform=rotationBetween(upper,start:VectorToObjectSpace(down))
 local ef=start*shoulder.Transform*shoulder.C1:Inverse()*elbow.C0
 local forward=body:VectorToWorldSpace(Vector3.new(sign*.06,-1+run*.3,-.12-run*.7+swing).Unit)
 elbow.Transform=rotationBetween(lower,ef:VectorToObjectSpace(forward));wrist.Transform=CFrame.identity
end

return Pose
