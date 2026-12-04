local C=require(script.Parent.VanguardConfig);local B={}
function B.velocity(kind,d)local v=kind=='Smoke'and C.Tactical or C.Ultimate;return d*v.Speed+Vector3.new(0,v.Lift,0)end
function B.step(pos,velocity,dt,remaining,rp)
 local delta=velocity*dt+Vector3.new(0,-workspace.Gravity*.5*dt*dt,0)
 if delta.Magnitude>remaining then delta=delta.Unit*math.max(0,remaining)end
 local hit=delta.Magnitude>.001 and workspace:Spherecast(pos,C.ProjectileRadius,delta,rp)
 return hit and hit.Position+hit.Normal*.2 or pos+delta,velocity+Vector3.new(0,-workspace.Gravity*dt,0),delta.Magnitude,hit
end
function B.launch(c,d,kind,rp)
 local origin=c.Head.Position
 local base=kind=='Smoke'and(origin-c.HumanoidRootPart.CFrame.RightVector*.52+Vector3.new(0,-.43,0)+d*.5)or origin
 local start=base+d*.85
 local blocked=workspace:Spherecast(origin,C.ProjectileRadius,start-origin,rp)
 return start,blocked
end
function B.predict(c,d,kind,rp)
 local pos,blocked=B.launch(c,d,kind,rp);local points={pos};local velocity=B.velocity(kind,d);local v=kind=='Smoke'and C.Tactical or C.Ultimate;local travel,time=0,0;local hit
 if blocked then return {c.Head.Position,blocked.Position},blocked.Position,false end
 repeat local dist;pos,velocity,dist,hit=B.step(pos,velocity,C.Step,v.Range-travel,rp);travel+=dist;time+=C.Step;table.insert(points,pos)until hit or travel>=v.Range-.01 or time>=v.FlightTime
 local floor=workspace:Raycast(pos+Vector3.new(0,.5,0),Vector3.new(0,-18,0),rp)
 return points,floor and floor.Position or pos,floor~=nil and floor.Normal.Y>.55
end
function B.grid(position,forward)
 local f=Vector3.new(forward.X,0,forward.Z);f=f.Magnitude>.01 and f.Unit or Vector3.new(0,0,-1)
 local right=Vector3.new(-f.Z,0,f.X);local out={}
 for row=0,C.Ultimate.Rows-1 do for col=0,C.Ultimate.Columns-1 do table.insert(out,{Position=position+f*row*C.Ultimate.RowSpacing+right*(col-(C.Ultimate.Columns-1)/2)*C.Ultimate.ColumnSpacing,Row=row,Column=col})end end
 return out
end
return B
