-- Dress physical spawn screens with separated authored steel, not bare blocks.
local count=0
for _,map in workspace.CombatPOIs:GetChildren()do
 local source=assert(map.AuthoredMeshDetail:FindFirstChild('WallPanel'))
 local sheet=source:FindFirstChild('steel sheet_geom',true);local originalWidth,originalHeight=sheet.Size.X,sheet.Size.Y
 for _,bay in map.ArenaEnclosure.SpawnBays:GetChildren()do
  local previous=bay:FindFirstChild('MeshFinish');if previous then previous:Destroy()end
  local finish=Instance.new('Folder');finish.Name='MeshFinish';finish.Parent=bay
  for _,wall in bay:GetChildren()do if wall:IsA('Part')and wall.Size.Y>10 then
   local alongX=wall.Size.X>wall.Size.Z;local width=alongX and wall.Size.X or wall.Size.Z;local depth=alongX and wall.Size.Z or wall.Size.X
   local pieces=math.ceil(width/11);local tile=width/pieces
   for side=-1,1,2 do for index=1,pieces do
    local offset=-width*.5+tile*(index-.5);local rotation=alongX and(side==1 and 0 or math.pi)or(side==1 and math.pi/2 or -math.pi/2)
    local position=alongX and Vector3.new(offset,0,side*(depth*.5+.12))or Vector3.new(side*(depth*.5+.12),0,offset)
    local model=source:Clone();model.Name='SteelScreen';model:PivotTo(wall.CFrame*CFrame.new(position)*CFrame.Angles(0,rotation,0))
    local pivot=model:GetPivot();local stretch=Vector3.new(tile*.97/originalWidth,wall.Size.Y*.98/originalHeight,1)
    for _,part in model:GetDescendants()do if part:IsA('BasePart')then local frame=pivot:ToObjectSpace(part.CFrame);part.CFrame=pivot*CFrame.new(frame.Position*stretch)*frame.Rotation;part.Size*=stretch;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false;part.Anchored=true end end
    model.Parent=finish;count+=1
   end end
  end end
  task.wait()
 end
end
return count..' separated mesh screen panels installed.'
