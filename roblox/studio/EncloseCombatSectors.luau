-- Repeatable edit-time installation: opaque faceted dome and screened spawn bays.
local C=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig)
local function part(parent,name,size,cf,color)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=name:find('Dome')and Enum.Material.SmoothPlastic or Enum.Material.Metal;p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.CanTouch=false;p.CastShadow=false;p.Parent=parent;return p
end
for _,id in C.Order do
 local map=workspace.CombatPOIs[id];local old=map:FindFirstChild('ArenaEnclosure');if old then old:Destroy()end
 local folder=Instance.new('Folder');folder.Name='ArenaEnclosure';folder.Parent=map
 local center=C.Maps[id].Center+Vector3.new(0,-10,0);local radius,height,segments,rings=178,124,32,8
 local color=C.Maps[id].Color
 for ring=1,rings do
  local low=(ring-1)*math.pi/(2*rings);local high=ring*math.pi/(2*rings);local mid=(low+high)/2
  local r0,r1=radius*math.sin(low),radius*math.sin(high);local y0,y1=height*math.cos(low),height*math.cos(high)
  for i=1,segments do
   local a=(i-.5)*math.pi*2/segments;local radial=Vector3.new(math.cos(a),0,math.sin(a));local pos=center+radial*((r0+r1)*.5)+Vector3.new(0,(y0+y1)*.5,0)
   local normal=(radial*height*math.sin(mid)+Vector3.yAxis*radius*math.cos(mid)).Unit
   local cf=CFrame.lookAt(pos,pos+normal,Vector3.yAxis)
   local width=2*r1*math.tan(math.pi/segments)+2;local length=math.sqrt((r1-r0)^2+(y1-y0)^2)+2
   local panel=part(folder,'DomePanel_'..ring..'_'..i,Vector3.new(width,length,1.5),cf,Color3.fromRGB(22+ring*2,33+ring*2,43+ring*2))
   panel:SetAttribute('ArenaBoundary',true)
   -- Structural seams, inset warning strips and an opaque interior hide the test world.
   if ring==rings then local stripe=part(folder,'BoundaryWarning',Vector3.new(width,.22,1.65),cf*CFrame.new(0,-length*.22,0),color);stripe.CanCollide=false;stripe.CanQuery=false end
  end
 end
 part(folder,'DomeCrown',Vector3.new(16,2,16),CFrame.new(center+Vector3.new(0,height-.5,0)),Color3.fromRGB(26,38,48))
 part(folder,'ArenaFoundation',Vector3.new(356,4,356),CFrame.new(center+Vector3.new(0,-2,0)),Color3.fromRGB(44,48,49))
 local bays=Instance.new('Folder');bays.Name='SpawnBays';bays.Parent=folder
 for _,spawn in map.Spawns:GetChildren()do
  local bay=Instance.new('Model');bay.Name=spawn.Name..'Bay';bay.Parent=bays
  local base=spawn.CFrame*CFrame.new(0,-4.8,0)
  local function wall(name,x,z,w,d)
   local cf=base*CFrame.new(x,6,z)
   part(bay,name,Vector3.new(w,12,d),cf,Color3.fromRGB(47,57,63))
   local trim=part(bay,name..'Cap',Vector3.new(w+.2,.25,d+.2),cf*CFrame.new(0,5.9,0),color);trim.CanCollide=false;trim.CanQuery=false
  end
  wall('RearArmor',0,8,19,1);wall('LeftArmor',-9,0,1,16);wall('RightArmor',9,2.5,1,11)
  wall('EntryScreen',0,-10,19,1);wall('OffsetReturn',18,-11,1,30)
  part(bay,'StandingPad',Vector3.new(17,.3,15),base*CFrame.new(0,-.15,0),Color3.fromRGB(49,54,57))
  -- Orient two bays away from existing buildings without opening a sightline.
  local turn=(id=='Vanguard'and spawn.Name=='Spawn6')and math.pi or(id=='Echo'and spawn.Name=='Spawn1')and math.pi/2 or(id=='Miasma'and spawn.Name=='Spawn5')and math.pi*1.5 or 0
  if turn~=0 then bay:PivotTo(spawn.CFrame*CFrame.Angles(0,turn,0)*spawn.CFrame:Inverse()*bay:GetPivot())end
  -- Low outward slots remain fully sheltered by the staggered entry screen.
  spawn:SetAttribute('SquadBay',true)
 end
 task.wait()
end
return 'Three opaque domes and eighteen screened squad spawn bays installed.'
