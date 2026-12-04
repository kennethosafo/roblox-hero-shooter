-- One isolated test tower; never replaces existing world geometry.
assert(not workspace:FindFirstChild("HeroZiplineLab"),"Zipline lab already exists")
local lab=Instance.new("Model");lab.Name="HeroZiplineLab"
local routes=workspace:FindFirstChild("HeroZiplines") or Instance.new("Folder",workspace);routes.Name="HeroZiplines"
local route=Instance.new("Model");route.Name="LabRooftop"
local function part(parent,name,size,position,color,collide)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Anchored=true
 p.Color=color;p.Material=Enum.Material.Metal;p.CanCollide=collide;p.CanQuery=collide;p.CanTouch=false;p.Parent=parent;return p
end
part(lab,"TestTower",Vector3.new(18,30,18),Vector3.new(48,15,-24),Color3.fromRGB(47,60,72),true)
part(lab,"RoofMark",Vector3.new(5,.04,5),Vector3.new(43,30.025,-18),Color3.fromRGB(80,220,171),false)
local start=part(route,"Start",Vector3.new(.6,.6,.6),Vector3.new(35,6,-18),Color3.fromRGB(250,205,65),false)
part(route,"End",Vector3.new(.6,.6,.6),Vector3.new(35,36,-18),Color3.fromRGB(250,205,65),false)
local exit=part(route,"Exit",Vector3.new(.2,.2,.2),Vector3.new(43,30.05,-18),Color3.fromRGB(80,220,171),false);exit.Transparency=1
part(lab,"Cable",Vector3.new(.12,32,.12),Vector3.new(35,20,-18),Color3.fromRGB(245,206,65),false)
part(lab,"TopBracket",Vector3.new(10,.3,.3),Vector3.new(39.5,36,-18),Color3.fromRGB(155,165,175),false)
local sign=part(lab,"ZiplineSign",Vector3.new(5,2,.2),Vector3.new(35,2,-16),Color3.fromRGB(27,39,49),false)
local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Back;gui.Parent=sign
local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text="ROOFTOP ZIPLINE\nAPPROACH · E TO RIDE";text.TextColor3=Color3.fromRGB(240,225,160);text.TextScaled=true;text.Font=Enum.Font.GothamBold;text.Parent=gui
route.Parent=routes;lab.Parent=workspace
return "Created lab rooftop zipline at (35, 6, -18), exit on 30-stud roof"
