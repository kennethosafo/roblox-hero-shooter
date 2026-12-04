-- Reusable thin beam arc and surface-aligned landing marker. Local cosmetics only.
local Preview={};Preview.__index=Preview
local function part(parent,name)
 local p=Instance.new('Part');p.Name=name;p.Size=Vector3.one*.02;p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
function Preview.new(name)
 local self=setmetatable({Nodes={},Beams={},Ring={}},Preview)
 local f=Instance.new('Folder');f.Name=name;f.Parent=workspace.CurrentCamera;self.Model=f
 for i=1,49 do
  local p=part(f,'ArcNode');local a=Instance.new('Attachment');a.Parent=p;self.Nodes[i]=p
  if i>1 then
   local b=Instance.new('Beam');b.Attachment0=self.Nodes[i-1].Attachment;b.Attachment1=a;b.Width0=.025;b.Width1=.025;b.FaceCamera=true;b.Segments=1;b.LightEmission=.65;b.Transparency=NumberSequence.new(.15);b.Enabled=false;b.Parent=p;self.Beams[i-1]=b
  end
 end
 for i=1,48 do local p=part(f,'LandingRing');p.Material=Enum.Material.Neon;self.Ring[i]=p end
 self.Marker=part(f,'LandingMarker')
 local gui=Instance.new('BillboardGui');gui.Name='LandingReticle';gui.Size=UDim2.fromOffset(22,22);gui.AlwaysOnTop=false;gui.MaxDistance=180;gui.Parent=self.Marker;self.MarkerGui=gui
 local circle=Instance.new('Frame');circle.Size=UDim2.fromScale(1,1);circle.BackgroundTransparency=.75;circle.BorderSizePixel=0;circle.Parent=gui;self.MarkerCircle=circle
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(1,0);corner.Parent=circle
 local stroke=Instance.new('UIStroke');stroke.Thickness=2;stroke.Parent=circle;self.MarkerStroke=stroke
 local dot=Instance.new('Frame');dot.Size=UDim2.fromOffset(4,4);dot.Position=UDim2.fromScale(.5,.5);dot.AnchorPoint=Vector2.new(.5,.5);dot.BorderSizePixel=0;dot.BackgroundColor3=Color3.new(1,1,1);dot.Parent=circle
 local round=Instance.new('UICorner');round.CornerRadius=UDim.new(1,0);round.Parent=dot
 self:hide();return self
end
function Preview:hide()
 self.Model:SetAttribute('Active',false);self.MarkerGui.Enabled=false
 for _,b in self.Beams do b.Enabled=false end
 for _,p in self.Ring do p.Transparency=1 end
end
function Preview:update(points,target,valid,normal,radius)
 self.Model.Parent=workspace.CurrentCamera;self.Model:SetAttribute('Active',true);self.Model:SetAttribute('Landing',target);self.Model:SetAttribute('Valid',valid)
 local color=valid and Color3.fromRGB(128,239,209)or Color3.fromRGB(255,111,99)
 local count=math.min(49,#points);local camera=workspace.CurrentCamera
 for i=1,count do
  local sample=1+(i-1)*(#points-1)/math.max(1,count-1);local lo=math.floor(sample);local hi=math.min(#points,lo+1)
  self.Nodes[i].Position=points[lo]:Lerp(points[hi],sample-lo)
 end
 for i,b in self.Beams do
  b.Enabled=i<count and camera.CFrame:PointToObjectSpace(self.Nodes[i].Position).Z< -2 and camera.CFrame:PointToObjectSpace(self.Nodes[i+1].Position).Z< -1.8 and (self.Nodes[i+1].Position-self.Nodes[i].Position).Magnitude>.001
  b.Color=ColorSequence.new(color)
 end
 self.Marker.Position=target+Vector3.new(0,.08,0);self.MarkerGui.Enabled=true;self.MarkerCircle.BackgroundColor3=color;self.MarkerStroke.Color=color
 normal=normal or Vector3.yAxis
 local up=math.abs(normal:Dot(Vector3.yAxis))>.98 and Vector3.zAxis or Vector3.yAxis
 local basis=CFrame.lookAt(target+normal*.045,target+normal,up)
 for i,p in self.Ring do
  local a=(i-1)*2*math.pi/#self.Ring;local b=i*2*math.pi/#self.Ring
  local from=basis:PointToWorldSpace(Vector3.new(math.cos(a)*radius,math.sin(a)*radius,0))
  local to=basis:PointToWorldSpace(Vector3.new(math.cos(b)*radius,math.sin(b)*radius,0));local delta=to-from
  p.Size=Vector3.new(.035,.035,delta.Magnitude);p.CFrame=CFrame.lookAt((from+to)/2,to);p.Color=color;p.Transparency=.12
 end
end
return Preview
