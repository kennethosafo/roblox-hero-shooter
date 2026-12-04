-- Edit-time setup only; intentionally never runs in a live server.
local existing=workspace:FindFirstChild("HeroMovementCourse")
if existing then error("HeroMovementCourse already exists; preserve and inspect before rebuilding") end
local model=Instance.new("Model");model.Name="HeroMovementCourse"
local function part(name,size,position,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Anchored=true
 p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=model;return p
end
local graphite=Color3.fromRGB(38,48,60)
local lime=Color3.fromRGB(126,231,171)
local amber=Color3.fromRGB(246,185,70)
local red=Color3.fromRGB(226,88,98)
local function label(name,text,pos,color,width)
 local marker=part(name,Vector3.new(.2,.2,.2),pos,color);marker.Transparency=1;marker.CanCollide=false;marker.CanQuery=false
 local gui=Instance.new("BillboardGui");gui.Name="Label";gui.Size=UDim2.fromOffset(width or 260,65);gui.AlwaysOnTop=false;gui.MaxDistance=65;gui.Parent=marker
 local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundColor3=graphite;t.BackgroundTransparency=.15;t.TextColor3=color;t.Font=Enum.Font.GothamBold;t.TextSize=17;t.TextWrapped=true;t.Text=text;t.Parent=gui
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=t
end
part("StartStrip",Vector3.new(76,.1,1),Vector3.new(0,.06,-18),lime)
label("MovementControls","MOVEMENT LAB\nSHIFT sprint  /  C slide  /  SPACE jump  /  E zipline",Vector3.new(0,7,-19),lime,420)
for _,x in {-27,0,27} do part("LaneGuide",Vector3.new(.16,.08,104),Vector3.new(x,.055,-72),graphite) end
part("Climb_8_Studs",Vector3.new(15,8,6),Vector3.new(-27,4,-45),lime)
label("Climb8Label","8 STUDS\nSTATIC OBSTACLE",Vector3.new(-27,10.3,-45),lime)
part("TooHigh_12_Studs",Vector3.new(15,12,6),Vector3.new(-27,6,-79),red)
label("TooHighLabel","12 STUDS\nTOO HIGH",Vector3.new(-27,14,-79),red)
part("LowLedge_4_Studs",Vector3.new(15,4,6),Vector3.new(27,2,-45),amber)
label("LowLedgeLabel","4 STUDS\nSTATIC OBSTACLE",Vector3.new(27,6.3,-45),amber)
part("TunnelRoof",Vector3.new(14,.6,16),Vector3.new(27,5.3,-82),graphite)
for _,x in {19.7,34.3} do part("TunnelSide",Vector3.new(.6,4.9,16),Vector3.new(x,2.45,-82),graphite) end
label("TunnelLabel","CROUCH CLEARANCE\nRELEASE UNDER ROOF TO TEST",Vector3.new(27,7.6,-81),amber,340)
local ramp=part("SlideSlope",Vector3.new(17,1,32),Vector3.new(0,5.8,-95),graphite)
ramp.CFrame=CFrame.new(ramp.Position)*CFrame.Angles(math.rad(18),0,0)
for i=1,6 do part("SlopeStep"..i,Vector3.new(6,i*1.4,2),Vector3.new(13,i*.7,-81-i*4),amber) end
label("SlopeLabel","MOMENTUM SLOPE\nSPRINT + C DOWNHILL",Vector3.new(0,14,-104),lime,310)
model:SetAttribute("OwnedBy","HeroMovementPrototype")
model.Parent=workspace
return "Created movement course with 4/8/12 stud walls, crouch tunnel and slope."
