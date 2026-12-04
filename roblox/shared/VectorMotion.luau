-- Owner steering adds tangential force, never a teleport or constant target velocity.
local M={};local C=require(script.Parent.VectorConfig);local force;local attachment;local current;local launchedAt
function M.cap(c,ordinary)
 return c and workspace:GetServerTimeNow()<(c:GetAttribute('GrappleMomentumUntil')or 0)and math.max(ordinary,C.Grapple.SpeedCap)or ordinary
end
function M.clear()
 if force then force:Destroy();force=nil end;if attachment then attachment:Destroy();attachment=nil end
 if current and current.Parent then local h=current:FindFirstChildOfClass('Humanoid');if h and h.Health>0 and h:GetState()==Enum.HumanoidStateType.Physics then h:ChangeState(Enum.HumanoidStateType.Freefall)end end
 current=nil;launchedAt=nil
end
function M.step(c,move,dt)
 local r=c and c:FindFirstChild('HumanoidRootPart');local target=c and c:GetAttribute('GrappleAnchor')
 local h=c and c:FindFirstChildOfClass('Humanoid')
 if not r or not h or h.Health<=0 or not target then M.clear();return false end
 if current~=c then M.clear();current=c;attachment=Instance.new('Attachment');attachment.Name='VectorSteeringMount';attachment.Parent=r
  force=Instance.new('VectorForce');force.Name='VectorSwingSteering';force.Attachment0=attachment;force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true;force.Parent=r
 end
 if workspace:GetServerTimeNow()<(c:GetAttribute('GrappleAttachAt')or 0)then force.Force=Vector3.zero;return true end
 local attachAt=c:GetAttribute('GrappleAttachAt')
 if h:GetState()~=Enum.HumanoidStateType.Physics then h:ChangeState(Enum.HumanoidStateType.Physics)end
 if launchedAt~=attachAt then launchedAt=attachAt;r:ApplyImpulse(Vector3.yAxis*r.AssemblyMass*math.max(0,32-r.AssemblyLinearVelocity.Y))end
 local delta=target-r.Position;local direction=delta.Magnitude>.01 and delta.Unit or Vector3.yAxis
 local tangent=move-direction*move:Dot(direction)
 local acceleration=tangent*C.Grapple.SteerAcceleration+Vector3.yAxis*workspace.Gravity*C.Grapple.GravitySupport
 local velocity=r.AssemblyLinearVelocity
 -- Smooth speed governor removes acceleration along travel before limiting excess.
 if velocity.Magnitude>C.Grapple.SpeedCap then r.AssemblyLinearVelocity=velocity.Unit*C.Grapple.SpeedCap end
 force.Force=acceleration*r.AssemblyMass
 h.WalkSpeed=0;h:Move(Vector3.zero,false)
 return true
end
return M
