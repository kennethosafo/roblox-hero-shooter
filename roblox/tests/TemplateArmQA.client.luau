-- Play-only sample after the arm renderer, across native movement/item actions.
local Run=game:GetService('RunService');local p=game.Players.LocalPlayer
local samples,maxError,bad=0,0,0;local states={}
Run:BindToRenderStep('TemplateArmQA',Enum.RenderPriority.Camera.Value+7,function()
 local c=p.Character;local camera=workspace.CurrentCamera
 local model=camera and camera:FindFirstChild('HeroFirstPersonArms')
 if not model then return end
 samples+=1
 for _,side in {'Left','Right'}do
  local a=model:FindFirstChild(side..'Arm');local e=a and a:GetAttribute('ContactError')or 0
  maxError=math.max(maxError,e)
  if e>.0001 then bad+=1 end
 end
 for _,v in model:GetDescendants()do
  if v:IsA('BasePart')and(v.CanCollide or v.CanQuery or v.CanTouch)then bad+=1 end
  if v:IsA('Bone')or(v:IsA('BasePart')and v.Name:find('Hand'))then bad+=1 end
 end
 local state=c:GetAttribute('UsingSupply')or(c:GetAttribute('FragEquipped')and'Frag')or(c:GetAttribute('WeaponScopeActive')and'Scope')or c:GetAttribute('LocalMovementState')or'Idle'
 states[state]=true
 c:SetAttribute('ArmQASamples',samples);c:SetAttribute('ArmQAError',maxError);c:SetAttribute('ArmQAFailures',bad)
 local names={}for n in states do table.insert(names,n)end;table.sort(names);c:SetAttribute('ArmQAStates',table.concat(names,','))
end)
