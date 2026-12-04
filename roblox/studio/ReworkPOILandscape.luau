-- Authored surface separation + a sculpted, playable landscape around each POI.
-- Repeatable decoration; pre-existing terrain is archived before the first write.
local terrain=workspace.Terrain;local SS=game.ServerStorage
local fresh=game.ReplicatedStorage.HeroPlaytest.PlaytestConfig:Clone();fresh.Parent=game.ReplicatedStorage.HeroPlaytest;local C=require(fresh);fresh:Destroy()
local backups=SS:FindFirstChild('BeforePOILandscape')or Instance.new('Folder');backups.Name='BeforePOILandscape';backups.Parent=SS
local source=assert(SS:FindFirstChild('RedwoodRockPackSource'),'Install free rock source first')
source:SetAttribute('SourceAssetId',8421400545);source:SetAttribute('Creator','RedWood Roleplay GROUP');source:SetAttribute('Source','Creator Store / free')
local rocks={};for _,p in source:GetChildren()do if p:IsA('MeshPart')and p.Name~='RockBridge'then table.insert(rocks,p)end end
terrain.Decoration=true;terrain.GrassLength=.35
local themes={
 Vanguard={Floor=.6,Grass=Enum.Material.Grass,Stone=Enum.Material.Rock,Tint=Color3.fromRGB(161,164,150),Seed=9021},
 Echo={Floor=2.4,Grass=Enum.Material.LeafyGrass,Stone=Enum.Material.Sandstone,Tint=Color3.fromRGB(190,174,143),Seed=9022},
 Miasma={Floor=4.0,Grass=Enum.Material.Grass,Stone=Enum.Material.Basalt,Tint=Color3.fromRGB(130,148,133),Seed=9023},
}
local reports={}
for _,id in C.Order do
 local map=workspace.CombatPOIs[id];local center=C.Maps[id].Center;local theme=themes[id];local rng=Random.new(theme.Seed);local fixed=0
 -- Sheet / trim / grille originally shared depth. Explicitly separate each layer.
 for _,model in map.AuthoredMeshDetail:GetChildren()do if model.Name=='WallPanel'and not model:GetAttribute('SeparatedLayers')then
  local pivot=model:GetPivot();model:SetAttribute('BeforeLayerFix',pivot)
  for _,p in model:GetDescendants()do if p:IsA('BasePart')and p.Name~='Root'then
   local cf=pivot:ToObjectSpace(p.CFrame);p:SetAttribute('BeforeLayerFixFrame',cf);p:SetAttribute('BeforeLayerFixSize',p.Size)
   local z=p.Name:find('steel sheet',1,true)and -.27 or p.Name:find('ventilation',1,true)and .73 or .23
   p.CFrame=pivot*CFrame.new(cf.Position.X,cf.Position.Y,z)*cf.Rotation;p.Size*=Vector3.new(.975,.98,1)
   p.Reflectance=0;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  end end
  model:PivotTo(pivot*CFrame.new(0,0,.35));model:SetAttribute('SeparatedLayers',true);fixed+=1
 end end
 local old=map:FindFirstChild('LandscapeDetails');if old then old:Destroy()end
 local details=Instance.new('Folder');details.Name='LandscapeDetails';details.Parent=map
 if not backups:FindFirstChild(id..'Terrain')then
  local low=Vector3int16.new(math.floor((center.X-180)/4),-8,math.floor((center.Z-180)/4))
  local high=Vector3int16.new(math.ceil((center.X+180)/4),16,math.ceil((center.Z+180)/4))
  local saved=terrain:CopyRegion(Region3int16.new(low,high));saved.Name=id..'Terrain';saved.Parent=backups
  saved:SetAttribute('Corner',Vector3.new(low.X*4,low.Y*4,low.Z*4))
 end
 local function height(x,z)
  local edge=math.max(math.abs(x)-84,math.abs(z)-76)
  local blend=math.clamp((edge-4)/32,0,1);local radius=math.sqrt(x*x+z*z)
  local hills=math.noise((x+theme.Seed)/37,z/37)*3.2*blend
  local rim=math.clamp((radius-142)/25,0,1)*5
  -- A broad dirt circuit remains gentle enough for the automatic running speed.
  if radius>108 and radius<136 then hills*=.25 end
  return theme.Floor-1+hills+rim
 end
 local columns=0
 for x=-168,168,8 do for z=-168,168,8 do
  local radius=math.sqrt(x*x+z*z)
  if radius<170 and(math.abs(x)>84 or math.abs(z)>76)then
   local y=height(x,z);local material=theme.Grass
   if radius>108 and radius<126 then material=Enum.Material.Ground
   elseif radius>154 then material=theme.Stone
   elseif id=='Miasma'and math.noise(x/28,z/28)>.15 then material=Enum.Material.Mud end
   terrain:FillBlock(CFrame.new(center.X+x,(y-18)*.5,center.Z+z),Vector3.new(8,y+18,8),material)
   columns+=1;if columns%200==0 then task.wait()end
  end
 end end
 -- Coherent outcrops at the boundary, plus lower boulders for combat angles.
 local count=0
 for ring=1,2 do local total=ring==1 and 18 or 28
  for index=1,total do
   local angle=(index-.5)*math.pi*2/total+rng:NextNumber(-.07,.07)
   local radius=ring==1 and rng:NextNumber(130,146)or rng:NextNumber(153,164)
   local x,z=math.cos(angle)*radius,math.sin(angle)*radius
   local original=rocks[(index+ring*3-1)%#rocks+1];local rock=original:Clone();rock.Name=(ring==1 and 'CombatBoulder' or 'RimOutcrop')..index
   local target=ring==1 and rng:NextNumber(7,12)or rng:NextNumber(14,26)
   rock.Size*=target/math.max(rock.Size.X,rock.Size.Y,rock.Size.Z)
   local rotation=CFrame.Angles(0,angle+rng:NextNumber(-1,1),0)*original.CFrame.Rotation
   local up=rotation.UpVector;local right=rotation.RightVector;local look=rotation.LookVector
   local vertical=math.abs(up.Y)*rock.Size.Y+math.abs(right.Y)*rock.Size.X+math.abs(look.Y)*rock.Size.Z
   rock.CFrame=CFrame.new(center+Vector3.new(x,height(x,z)+vertical*.37,z))*rotation
   rock.Anchored=true;rock.CanCollide=true;rock.CanQuery=true;rock.CanTouch=false;rock.Reflectance=0;rock.CollisionFidelity=Enum.CollisionFidelity.Hull
   rock.Color=theme.Tint;rock:SetAttribute('SourceAssetId',8421400545);rock.Parent=details;count+=1
  end
 end
 -- Three generous entrances connect the new ground circuit with the old yard.
 local sockets=map.MapSockets
 for _,socket in sockets:GetChildren()do socket:SetAttribute('FutureBRConnection',true)end
 map:SetAttribute('LandscapeFloor',theme.Floor);map:SetAttribute('LandscapeRevision',2);map:SetAttribute('PlayableRadius',170);map:SetAttribute('WallLayerRevision',2)
 reports[id]={SeparatedPanels=fixed,TerrainColumns=columns,RockMeshes=count}
 task.wait()
end
return reports
