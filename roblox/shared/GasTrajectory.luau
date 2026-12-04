-- Shared ballistics for the authoritative projectile and its aiming preview.
local C=require(script.Parent.GasAbilityConfig)
local B={}
function B.limits(kind)return kind=='Tactical' and C.Toss or C.Ultimate end
function B.velocity(kind,d,held)
 if kind~='Tactical' then return d*C.Ultimate.ThrowSpeed+Vector3.new(0,C.Ultimate.ThrowLift,0) end
 local blend=math.clamp(((held or C.Toss.MaxHold)-C.Toss.HoldThreshold)/math.max(.1,C.Toss.MaxHold-C.Toss.HoldThreshold),0,1)
 local v=d*(C.Toss.MinSpeed+(C.Toss.MaxSpeed-C.Toss.MinSpeed)*blend)+Vector3.new(0,C.Toss.ThrowLift,0)
 return Vector3.new(v.X*C.Toss.RangeMultiplier,v.Y,v.Z*C.Toss.RangeMultiplier)
end
function B.step(position,velocity,dt,remaining,kind,params)
 local delta=velocity*dt+Vector3.new(0,-workspace.Gravity*.5*dt*dt,0)
 if delta.Magnitude>remaining then delta=delta.Unit*math.max(0,remaining) end
 local radius=kind=='Tactical' and C.Tactical.ProjectileRadius or .2
 local hit=delta.Magnitude>.001 and workspace:Spherecast(position,radius,delta,params) or nil
 return hit and hit.Position+hit.Normal*.22 or position+delta,velocity+Vector3.new(0,-workspace.Gravity*dt,0),delta.Magnitude,hit
end
function B.landing(position,kind,params)
 if kind~='Tactical' then return position,true end
 local floor=workspace:Raycast(position+Vector3.new(0,.4,0),Vector3.new(0,-12,0),params)
 if floor and floor.Normal.Y>=.65 then return floor.Position+Vector3.new(0,C.Tactical.ModelHeight/2,0),true end
 return position,false
end
function B.predict(head,d,kind,held,params)
 local radius=kind=='Tactical' and C.Tactical.ProjectileRadius or .2
 local blocked=workspace:Spherecast(head,radius,d*.8,params)
 if blocked then return {head,blocked.Position},blocked.Position,false end
 local position=head+d*.8;local velocity=B.velocity(kind,d,held);local limits=B.limits(kind)
 local points={position};local travel=0;local elapsed=0;local hit
 repeat
  local moved;position,velocity,moved,hit=B.step(position,velocity,1/60,limits.MaxRange-travel,kind,params)
  travel+=moved;elapsed+=1/60;table.insert(points,position)
 until hit or travel>=limits.MaxRange-.01 or elapsed>=limits.FlightLifetime
 local target,valid=B.landing(position,kind,params)
 return points,target,valid
end
return B
