-- Actual round, opaque cable geometry. Rendering is independent of constraints.
local Cable={}
function Cable.build(a,b,parent,width)
 local m=Instance.new('Model');m.Name='Cable';m:SetAttribute('Width',width)
 for _,pair in {{'From',a},{'To',b}}do local v=Instance.new('ObjectValue');v.Name=pair[1];v.Value=pair[2];v.Parent=m end
 for i=1,16 do
  local p=Instance.new('Part');p.Name='Strand'..i;p.Shape=Enum.PartType.Cylinder;p.Material=Enum.Material.Metal
  p.Color=i%4==0 and Color3.fromRGB(155,128,79)or Color3.fromRGB(116,124,130)
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Size=Vector3.one*width;p.Parent=m
 end
 m.Parent=parent;Cable.update(m,a.WorldPosition,b.WorldPosition);return m
end
function Cable.update(m,from,to,sag)
 local span=to-from;if span.Magnitude<.001 then return end
 local width=m:GetAttribute('Width')or .12;sag=sag or math.min(.35,span.Magnitude*.002)
 local function point(t)return from+span*t-Vector3.yAxis*(4*t*(1-t)*sag)end
 for i=1,16 do
  local p=m:FindFirstChild('Strand'..i)
  if p then local a,b=point((i-1)/16),point(i/16);local d=b-a
   p.Size=Vector3.new(d.Magnitude+.015,width,width)
   p.CFrame=CFrame.lookAt((a+b)*.5,b)*CFrame.Angles(0,math.pi/2,0)
  end
 end
end
return Cable
