-- Generated textured equipment, separate from authoritative travel/anchor geometry.
local V={}
local models=script.Parent:WaitForChild('VectorModels')
function V.clone(name,parent,frame)
 local source=assert(models:FindFirstChild(name),'Missing generated Vector equipment: '..name)
 local m=source:Clone();m.Name=name
 for _,p in m:GetDescendants()do
  if p:IsA('BasePart')then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true end
 end
 m:PivotTo(frame);m.Parent=parent;return m
end
function V.anchorFrame(position,toward,height)
 local base=position-Vector3.yAxis*height
 local flat=Vector3.new(toward.X-base.X,0,toward.Z-base.Z)
 return CFrame.lookAt(base+Vector3.yAxis*height*.5,base+Vector3.yAxis*height*.5+flat.Unit)
end
function V.wallFrame(surface,normal)
 local up=math.abs(normal:Dot(Vector3.yAxis))>.95 and Vector3.zAxis or Vector3.yAxis
 return CFrame.lookAt(surface+normal*.28,surface+normal*2,up)
end
function V.wallAnchor(parent,surface,normal)
 return V.clone('WallAnchor',parent,V.wallFrame(surface,normal))
end
function V.anchor(parent,position,toward,height)
 local m=V.clone('ZiplineAnchor',parent,V.anchorFrame(position,toward,height))
 m:ScaleTo(m:GetScale()*height/m:GetExtentsSize().Y)
 return m
end
return V
