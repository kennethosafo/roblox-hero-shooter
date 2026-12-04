-- Run once in Edit mode after organize-imports.luau. Anchored visual display only.
local library=assert(game.ServerStorage:FindFirstChild('WeaponAssets'))
assert(not workspace:FindFirstChild('WeaponImportReview'),'Review already exists')
local review=Instance.new('Folder');review.Name='WeaponImportReview';review.Parent=workspace
local row=0;local total=0;local names={}
for _,key in {'Guns','AR3','Pistol2','Pistol3','SMG2'} do
 local pack=library[key];local weapons={}
 for _,m in pack:GetChildren() do if m:IsA('Model') and m:GetAttribute('IsMainWeapon') then table.insert(weapons,m) end end
 table.sort(weapons,function(a,b)return a.Name<b.Name end)
 for i,source in weapons do
  local subrow=math.floor((i-1)/7);local col=(i-1)%7
  local x,z=-12-col*5,8+(row+subrow)*6
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={review}
  local hit=assert(workspace:Raycast(Vector3.new(x,100,z),Vector3.new(0,-300,0),params),'No ground for display')
  local pedestal=Instance.new('Part');pedestal.Name=key..'_'..source.Name..'_Stand';pedestal.Size=Vector3.new(4,.4,5);pedestal.CFrame=CFrame.new(x,hit.Position.Y+.2,z);pedestal.Anchored=true;pedestal.Material=Enum.Material.SmoothPlastic;pedestal.Color=Color3.fromRGB(27,34,45);pedestal.Parent=review
  local copy=source:Clone();copy.Name=key..'_'..source.Name
  for _,n in copy:GetDescendants() do if n:IsA('PackageLink') then n:Destroy() elseif n:IsA('BasePart') then n.Anchored=true;n.CanCollide=false;n.CanTouch=false;n.CanQuery=false end end
  copy.Parent=review
  -- All imported source axes are Y-up with longitudinal +Z. Rigidly turn for a side-on gallery.
  copy:PivotTo(CFrame.Angles(0,math.rad(90),0)*copy:GetPivot())
  local cf,size=copy:GetBoundingBox();local target=Vector3.new(x,hit.Position.Y+.5+size.Y/2,z)
  copy:PivotTo(CFrame.new(target-cf.Position)*copy:GetPivot())
  local label=Instance.new('SurfaceGui');label.Name='WeaponLabel';label.Face=Enum.NormalId.Top;label.CanvasSize=Vector2.new(700,180);label.Parent=pedestal
  local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text=key..' / '..source.Name;text.TextColor3=Color3.fromRGB(225,238,249);text.TextScaled=true;text.Font=Enum.Font.GothamBold;text.Parent=label
  total+=1;table.insert(names,copy.Name)
 end
 row+=math.ceil(#weapons/7)
 task.wait()
end
assert(total==34,'Expected 34 main weapon displays')
game:GetService('ChangeHistoryService'):SetWaypoint('Create weapon import review display')
return {displayCount=total,folder=review:GetFullName(),names=names}
