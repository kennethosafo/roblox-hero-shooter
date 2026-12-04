-- Native tubular optics and a circular ADS view. The 1x/2x imported optics are
-- intentionally untouched. No generated images, external assets or runtime APIs.
local Scope={}
function Scope.model(id)
 local sniper=id=='Scope6x';local length=sniper and 1.16 or .72
 local m=Instance.new('Model');m.Name=id..'_Rifle'
 local function part(name,size,cf,color,shape)
  local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color or Color3.fromRGB(29,33,38)
  p.Material=Enum.Material.Metal;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if shape then p.Shape=shape end;p.Parent=m;return p
 end
 local root=part('OpticRoot',Vector3.new(.04,.04,.04),CFrame.identity);root.Transparency=1;m.PrimaryPart=root
 part('RailMount',Vector3.new(.23,.10,.38),CFrame.new(0,.05,0))
 local axisY=.24
 local function ring(name,z,radius,depth)
  local n=24
  for i=1,n do
   local a=2*math.pi*(i-1)/n
   part(name..i,Vector3.new(.027,2*radius*math.tan(math.pi/n)+.004,depth),CFrame.new(math.cos(a)*radius,axisY+math.sin(a)*radius,z)*CFrame.Angles(0,0,a))
  end
 end
 ring('Tube',0,.125,length)
 ring('Eyepiece',length*.43,.16,.18)
 ring('Objective',-length*.43,sniper and .20 or .17,.20)
 -- A thin, clear disc defines the real optical centre/eye relief.
 local lens=part('RearLens',Vector3.new(.008,.29,.29),CFrame.new(0,axisY,length*.43+.095)*CFrame.Angles(0,math.pi/2,0),Color3.fromRGB(126,163,172),Enum.PartType.Cylinder)
 -- Cylinders run along local X: rotate X onto the optic's Z axis.
 lens.Material=Enum.Material.Glass;lens.Transparency=.97;lens.Reflectance=.04
 part('ElevationTurret',Vector3.new(.14,.13,.14),CFrame.new(0,axisY+.16,0),Color3.fromRGB(43,48,54))
 part('WindageTurret',Vector3.new(.11,.12,.12),CFrame.new(.17,axisY,0),Color3.fromRGB(43,48,54))
 m:SetAttribute('NativeTubeScope',true);return m
end
function Scope.gui(parent)
 local group=Instance.new('CanvasGroup');group.Name='MagnifiedScope';group.Size=UDim2.fromScale(1,1);group.BackgroundTransparency=1;group.GroupTransparency=1;group.Visible=false;group.ZIndex=20;group.Parent=parent
 local function frame(name,parent,color)
  local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color or Color3.fromRGB(5,6,8);f.ZIndex=20;f.Parent=parent;return f
 end
 local top,bottom=frame('MaskTop',group),frame('MaskBottom',group)
 local left,right=frame('MaskLeft',group),frame('MaskRight',group)
 local mask=Instance.new('ImageLabel');mask.Name='ScopeMask';mask.Image='rbxassetid://136403727925248';mask.BackgroundTransparency=1;mask.AnchorPoint=Vector2.new(.5,.5);mask.Position=UDim2.fromScale(.5,.5);mask.ZIndex=20;mask.Parent=group
 local lens=frame('Lens',group);lens.BackgroundTransparency=1;lens.AnchorPoint=Vector2.new(.5,.5);lens.Position=UDim2.fromScale(.5,.5)
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(.5,0);corner.Parent=lens
 local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(25,29,34);stroke.Thickness=12;stroke.Parent=lens
 local centre=frame('Reticle',lens);centre.BackgroundTransparency=1;centre.Size=UDim2.fromOffset(1,1);centre.AnchorPoint=Vector2.new(.5,.5);centre.Position=UDim2.fromScale(.5,.5)
 local ink=Color3.fromRGB(13,17,19)
 local function line(name,x,y,w,h)
  local f=frame(name,centre,ink);f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h);return f
 end
 line('HorizontalLeft',-140,0,136,1);line('HorizontalRight',4,0,136,1)
 line('VerticalTop',0,-140,1,136);line('VerticalBottom',0,4,1,160)
 local dot=line('AimDot',-1,-1,2,2);dot.BackgroundColor3=Color3.fromRGB(189,42,36)
 for i=1,5 do
  local y=i*22;line('HoldTick'..i,-5,y,11,1)
  line('RangeLeft'..i,-i*22,-3,1,7);line('RangeRight'..i,i*22,-3,1,7)
 end
 local info=Instance.new('TextLabel');info.Name='ScopeReadout';info.BackgroundTransparency=1;info.TextColor3=Color3.fromRGB(185,209,192);info.TextStrokeTransparency=.55;info.Font=Enum.Font.Code;info.TextSize=14;info.Size=UDim2.fromOffset(260,40);info.AnchorPoint=Vector2.new(.5,1);info.Position=UDim2.new(.5,0,1,-24);info.ZIndex=21;info.Parent=lens
 local lastSize=Vector2.zero;local lastRange=0;local distance='—'
 local controller={Group=group}
 function controller:update(camera,enabled,blend,zoom,character)
  local alpha=enabled and math.clamp((blend-.88)/.105,0,1) or 0
  group.Visible=alpha>.001;group.GroupTransparency=1-alpha
  if alpha<=.001 then return false end
  local size=camera.ViewportSize
  if size~=lastSize then
   lastSize=size;local diameter=math.min(size.X,size.Y)*.80;local r=diameter/2;local cx,cy=size.X/2,size.Y/2
   lens.Size=UDim2.fromOffset(diameter,diameter)
   local square=diameter/.96;mask.Size=UDim2.fromOffset(square,square)
   local x,y=cx-square/2,cy-square/2
   top.Position=UDim2.fromOffset(0,0);top.Size=UDim2.fromOffset(size.X,math.max(0,y)+1)
   bottom.Position=UDim2.fromOffset(0,cy+square/2);bottom.Size=UDim2.fromOffset(size.X,math.max(0,size.Y-cy-square/2)+1)
   left.Position=UDim2.fromOffset(0,0);left.Size=UDim2.fromOffset(math.max(0,x)+1,size.Y)
   right.Position=UDim2.fromOffset(cx+square/2,0);right.Size=UDim2.fromOffset(math.max(0,size.X-cx-square/2)+1,size.Y)
  end
  if os.clock()-lastRange>.1 then
   lastRange=os.clock();local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={character,camera}
   local hit=workspace:Raycast(camera.CFrame.Position,camera.CFrame.LookVector*1500,params)
   distance=hit and tostring(math.floor(hit.Distance+.5))..' studs' or '—'
  end
  info.Text=string.format('%dx  •  %s',zoom,distance)
  return alpha>=.99
 end
 return controller
end
return Scope
