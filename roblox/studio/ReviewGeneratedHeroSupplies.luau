-- Static contact checks on disposable copies, not a claim of all-pose collision freedom.
local F=game.ReplicatedStorage.HeroWeapons;local H=require(F.CharacterHolding)
local Handling=require(F.WeaponHandling);local results={}
local stage=Instance.new('Folder');stage.Name='TrioSupplyPoseQA';stage.Parent=workspace
for _,hero in {'Vanguard','Echo','Vector'}do
 local c=game.ServerStorage.HeroRigCandidates[hero]:Clone();c.Parent=stage
 for _,v in c:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanQuery=false end end
 local function fk()
  local todo={};for _,v in c:GetDescendants()do if v:IsA('Motor6D')then table.insert(todo,v)end end
  local done={[c.HumanoidRootPart]=true}
  for _=1,18 do for i=#todo,1,-1 do local j=todo[i];if done[j.Part0]then j.Part1.CFrame=j.Part0.CFrame*j.C0*j.Transform*j.C1:Inverse();done[j.Part1]=true;table.remove(todo,i)end end end
 end
 results[hero]={}
 for _,id in {'ShieldCell','ShieldBattery','HealthPack','MedKit','FragGrenade'}do
  H.restore();c:SetAttribute('UsingSupply',id);c:SetAttribute('SupplyEnds',workspace:GetServerTimeNow()+3)
  H.syncItem(c)
  for _=1,3 do H.apply(c);fk()end
  local base,time=H.itemFrame(c,id);local left,right=H.contacts(base,id,time)
  local r=c.RightHand.CFrame*Handling.contact(c.RightHand)
  local l=c.LeftHand.CFrame*Handling.contact(c.LeftHand)
  results[hero][id]={RightError=(r.Position-right.Position).Magnitude,LeftError=left and(l.Position-left.Position).Magnitude or nil}
 end
 c:Destroy()
end
stage:Destroy();return results
