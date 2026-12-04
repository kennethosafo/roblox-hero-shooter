-- Spectator-only animation. Never changes physics, camera, or LocalGait* inputs.
-- Foot-space contact/recovery curves are retargeted to each rig's measured bones.
local W={}
local caches=setmetatable({},{__mode='k'})
local TAU=math.pi*2
local function rad(x,y,z)return CFrame.Angles(math.rad(x or 0),math.rad(y or 0),math.rad(z or 0))end
local function smooth(a,b,k,dt)return a+(b-a)*(1-math.exp(-k*dt))end
local function between(a,b)
 a=a.Unit;b=b.Unit;local dot=math.clamp(a:Dot(b),-1,1)
 if dot>.99999 then return CFrame.identity end
 local axis=a:Cross(b);if axis.Magnitude<1e-5 then axis=a:Cross(Vector3.xAxis)end
 return CFrame.fromAxisAngle(axis.Unit,math.acos(dot))
end
local function rig(c)
 local d=caches[c];if d then return d end
 local j={};for _,v in c:GetDescendants()do if v:IsA('Motor6D')and not v:IsDescendantOf(c:FindFirstChild('EquippedWeapon')or script)then j[v.Name]=v end end
 if not j.Root or not j.LeftHip or not j.RightHip then return end
 d={Joints=j,Phase=0,Weight=0,Run=0,Slide=0,Velocity=Vector3.zero,Legs={},Direction=Vector3.new(0,0,-1)}
 local pelvis=j.Root.C0*j.Root.C1:Inverse()
 for _,side in {'Left','Right'}do
  local h,k,a=j[side..'Hip'],j[side..'Knee'],j[side..'Ankle'];if not h or not k or not a then return end
  local upper=h.C1:Inverse()*k.C0;local lower=k.C1:Inverse()*a.C0
  local foot=pelvis*h.C0*upper*lower*a.C1:Inverse()
  d.Legs[side]={Upper=upper.Position,Lower=lower.Position,A=upper.Position.Magnitude,B=lower.Position.Magnitude,Foot=foot,Height=a.Part1.Size.Y*.5,Size=a.Part1.Size}
 end
 caches[c]=d;return d
end
-- Coordinates: travel is +1 at the front of the stride, -1 at the rear.
-- Uneven timing distinguishes loaded stance from an unweighted recovering leg.
local walk={{0,.50,0,10},{.10,.32,0,0},{.30,-.06,0,0},{.56,-.50,0,-24},{.67,-.42,.12,-18},{.80,.04,.25,4},{.92,.42,.10,12},{1,.50,0,10}}
local run={{0,.42,0,8},{.10,.16,0,-2},{.30,-.45,0,-28},{.39,-.62,.10,-32},{.57,-.46,.57,-12},{.73,.02,.67,12},{.89,.45,.26,16},{1,.42,0,8}}
local function sample(keys,u)
 for i=1,#keys-1 do
  local a,b=keys[i],keys[i+1]
  if u<=b[1]then
   local t=math.clamp((u-a[1])/(b[1]-a[1]),0,1)
   local prev=i>1 and keys[i-1]or {keys[#keys-1][1]-1,keys[#keys-1][2],keys[#keys-1][3],keys[#keys-1][4]}
   local nextKey=i+2<=#keys and keys[i+2]or {keys[2][1]+1,keys[2][2],keys[2][3],keys[2][4]}
   local values={}
   for field=2,4 do
    local m0=(b[field]-prev[field])/(b[1]-prev[1]);local m1=(nextKey[field]-a[field])/(nextKey[1]-a[1])
    local span=b[1]-a[1]
    values[field]=(2*t^3-3*t^2+1)*a[field]+(t^3-2*t^2+t)*span*m0+(-2*t^3+3*t^2)*b[field]+(t^3-t^2)*span*m1
   end
   return values[2],math.max(0,values[3]),values[4]
  end
 end
 return keys[1][2],keys[1][3],keys[1][4]
end
local function solveLeg(d,t,side,target,rotation,pole)
 local j=d.Joints;local leg=d.Legs[side]
 local h,k,a=j[side..'Hip'],j[side..'Knee'],j[side..'Ankle']
 local pelvis=j.Root.C0*t.Root*j.Root.C1:Inverse()
 local origin=pelvis*h.C0
 local ankle=target+rotation:VectorToWorldSpace(a.C1.Position)
 local delta=ankle-origin.Position;local distance=math.clamp(delta.Magnitude,math.abs(leg.A-leg.B)+.015,leg.A+leg.B-.015)
 local direction=delta.Magnitude>.001 and delta.Unit or -Vector3.yAxis
 local bend=pole-direction*pole:Dot(direction)
 if bend.Magnitude<.01 then bend=Vector3.new(0,0,-1)end
 local along=(leg.A*leg.A-leg.B*leg.B+distance*distance)/(2*distance)
 local knee=origin.Position+direction*along+bend.Unit*math.sqrt(math.max(0,leg.A*leg.A-along*along))
 local hip=between(leg.Upper,origin:VectorToObjectSpace(knee-origin.Position))
 local kneeFrame=origin*hip*h.C1:Inverse()*k.C0
 local kneeRotation=between(leg.Lower,kneeFrame:VectorToObjectSpace(origin.Position+direction*distance-knee))
 local ankleFrame=kneeFrame*kneeRotation*k.C1:Inverse()*a.C0
 t[side..'Hip']=hip;t[side..'Knee']=kneeRotation
 t[side..'Ankle']=ankleFrame.Rotation:Inverse()*rotation*a.C1.Rotation
end
function W.step(c,velocity,state,grounded,dt,hipHeight)
 local d=rig(c);if not d then return end;dt=math.min(dt,.1)
 d.Velocity=d.Velocity:Lerp(Vector3.new(velocity.X,0,velocity.Z),1-math.exp(-dt*10))
 local speed=d.Velocity.Magnitude
 local low=state=='Slide';d.Slide=smooth(d.Slide,low and 1 or 0,low and 15 or 11,dt)
 d.Weight=smooth(d.Weight,grounded and not low and math.clamp(speed/5,0,1)or 0,low and 16 or 10,dt)
 d.Run=smooth(d.Run,state=='Sprint'and 1 or 0,8,dt)
 if speed>.5 then d.Direction=d.Direction:Lerp(d.Velocity.Unit,1-math.exp(-dt*12));if d.Direction.Magnitude>.01 then d.Direction=d.Direction.Unit end end
 local cadence=(1.45+d.Run*.50)*math.clamp(speed/(18+d.Run*10),.3,1.25)
 d.Phase=(d.Phase+dt*cadence*d.Weight)%1
 if state=='Crouch'or state=='Zipline'then d.Slide=0;return end
 local w,r=d.Weight,d.Run;local p=d.Phase;local sway=math.sin(p*TAU)
 local t={Root=CFrame.new(sway*.045*w,-(.12+r*.12)*w+math.cos(p*TAU*2)*(.025+r*.065)*w,0)*rad(-(3+r*7)*w,sway*(2+r)*w,-sway*1.3*w),Waist=rad((2+r*3)*w,-sway*(3+r*2)*w,-d.Direction.X*2*w),Neck=rad((1+r*3)*w,sway*1.2*w,0)}
 local s=d.Slide
 if s>.001 then
  -- Side-seated slide, grounded lead heel and folded trailing leg; chest stays up.
  local desired=CFrame.new(.10,-.23,.20)*rad(23,-9,-7)
  t.Root=t.Root:Lerp(desired,s);t.Waist=t.Waist:Lerp(rad(-9,8,6),s);t.Neck=t.Neck:Lerp(rad(-4,0,0),s)
 end
 -- Existing physical hip lowering is preserved; compensate only the rendered body.
 local actualDrop=math.max(0,(c:GetAttribute('StandingHipHeight')or hipHeight)-hipHeight)
 for _,side in {'Left','Right'}do
  local sign=side=='Left'and -1 or 1;local u=(p+(side=='Left'and 0 or .5))%1
  local travel,lift,toe=sample(walk,u);local rt,rl,rp=sample(run,u)
  travel+=(rt-travel)*r;lift+=(rl-lift)*r;toe+=(rp-toe)*r
  local leg=d.Legs[side];local length=leg.A+leg.B
  local stride=length*(.72+r*.30)
  local target=leg.Foot.Position+d.Direction*(travel*stride*w)+Vector3.new(0,lift*length*.58*w,0)
  -- Narrow running track and slight outward knee preference avoid crossing shins.
  target+=Vector3.new(sign*.025*w,0,0)
  target=Vector3.new(sign*math.max(.18,sign*target.X),target.Y,target.Z)
  local rotation=rad(toe*w*(-d.Direction.Z),d.Direction.X*5*w,0)
  if s>.001 then
   local lead=side=='Left';local floor=leg.Foot.Y+actualDrop
   local slideTarget=Vector3.new(lead and -.53 or .61,floor+(lead and .03 or .12),lead and -2.20 or -.30)
   target=target:Lerp(slideTarget,s)
   rotation=rotation:Lerp(rad(lead and 20 or -12,lead and -5 or 15,lead and -3 or 8),s)
  end
  -- Roll around the sole rather than dipping the toe/heel through the floor.
  local lowest=math.huge;local size=leg.Size*.5
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do lowest=math.min(lowest,(rotation*Vector3.new(size.X*x,size.Y*y,size.Z*z)).Y)end end end
  target+=Vector3.new(0,-size.Y-lowest,0)
  solveLeg(d,t,side,target,rotation,Vector3.new(sign*.10,0,-1))
 end
 -- Free arms are also rebuilt here; held-item IK remains the final owner of hands.
 d.Targets=t
 return t
end
function W.freeArm(c,joints,side)
 local d=rig(c);if not d then return false end
 local shoulder,elbow,wrist=joints[side..'Shoulder'],joints[side..'Elbow'],joints[side..'Wrist'];if not shoulder or not elbow or not wrist then return false end
 local sign=side=='Right'and 1 or -1
 local w,r=d.Weight,d.Run;local phase=d.Phase*TAU+(side=='Right'and math.pi or 0)
 local swing=-math.cos(phase)*w;local upperAngle=math.rad(swing*(18+r*16)-r*8*w)
 local bend=math.rad(18+r*53*w+swing*7)
 local slide=d.Slide
 upperAngle=upperAngle*(1-slide)+math.rad(side=='Left'and 18 or -12)*slide
 bend=bend*(1-slide)+math.rad(side=='Left'and 60 or 95)*slide
 local start=shoulder.Part0.CFrame*shoulder.C0
 local body=c.UpperTorso.CFrame
 local upper=(shoulder.C1:Inverse()*elbow.C0).Position;local lower=(elbow.C1:Inverse()*wrist.C0).Position
 local upperDirection=body:VectorToWorldSpace(Vector3.new(sign*.10,-math.cos(upperAngle),-math.sin(upperAngle)))
 shoulder.Transform=between(upper,start:VectorToObjectSpace(upperDirection))
 local ef=start*shoulder.Transform*shoulder.C1:Inverse()*elbow.C0
 local lowerDirection=body:VectorToWorldSpace(Vector3.new(sign*.08,-math.cos(upperAngle+bend),-math.sin(upperAngle+bend)))
 elbow.Transform=between(lower,ef:VectorToObjectSpace(lowerDirection))
 -- Keep the wrist neutral in the forearm; never independently windmill the hand.
 wrist.Transform=CFrame.identity
 return true
end
return W
