-- One fixed-step bounce solver for server flight and local aiming prediction.
local B={RangeMultiplier=2,Speed=58,Lift=13,Radius=.22,Fuse=3,Step=1/60,RestSpeed=4,Bounce=.45}
function B.velocity(d)
 local v=d*B.Speed+Vector3.new(0,B.Lift,0)
 -- Scale distance across the ground without lengthening vertical flight/fuse.
 return Vector3.new(v.X*B.RangeMultiplier,v.Y,v.Z*B.RangeMultiplier)
end
function B.step(pos,velocity,dt,params)
 local v=velocity+Vector3.new(0,-workspace.Gravity*dt,0)
 local move=(velocity+v)*.5*dt
 local resting=false
 local hit=move.Magnitude>.0001 and workspace:Spherecast(pos,B.Radius,move,params)or nil
 if hit then
  pos=hit.Position+hit.Normal*.24;v=(v-2*v:Dot(hit.Normal)*hit.Normal)*B.Bounce
  if hit.Normal.Y>.6 and Vector3.new(v.X/B.RangeMultiplier,v.Y,v.Z/B.RangeMultiplier).Magnitude<B.RestSpeed then v=Vector3.zero;resting=true end
 else pos+=move end
 return pos,v,hit,resting
end
function B.predict(head,d,params)
 local lead=workspace:Spherecast(head,B.Radius,d*.9,params)
 if lead then return {head,lead.Position},lead.Position,false end
 local pos=head+d*.9;local v=B.velocity(d);local points={pos};local contact
 for _=1,math.ceil(B.Fuse/B.Step)do
  local hit,resting;pos,v,hit,resting=B.step(pos,v,B.Step,params);if hit then contact=hit end
  table.insert(points,pos);if resting then break end
 end
 return points,pos,true,contact and contact.Normal or Vector3.yAxis
end
return B
