-- Uniformly lengthen each rigid arm segment around its authored sockets.
-- Preserve head/costume materials and compact hand size; raw sources remain untouched.
local ss=game.ServerStorage;local backups=ss.HeroCharacterBackups;local result={}
local function scaled(cf,f)return CFrame.new(cf.Position*f)*cf.Rotation end
for index,id in {'Vanguard','Echo','Vector'}do
 local c=ss.HeroRigCandidates[id];local j=require(game.ReplicatedStorage.HeroMovement.HeroPosture).joints(c)
 if not c:GetAttribute('ArmReachFitted')then
  local b=c:Clone();b.Name=id..'_before_arm_reach_fit';b.Parent=backups
  for _,side in {'Left','Right'}do
   local s,e,w=j[side..'Shoulder'],j[side..'Elbow'],j[side..'Wrist']
   local length=(s.C1:Inverse()*e.C0).Position.Magnitude+(e.C1:Inverse()*w.C0).Position.Magnitude
   local f=math.max(1,2.15/length)
   if f>1.001 then
    assert(f<1.5,'Generation has unusable arm proportions: '..id)
    local socket=s.Part0.CFrame*s.C0
    s.C1=scaled(s.C1,f);e.C0=scaled(e.C0,f);e.C1=scaled(e.C1,f);w.C0=scaled(w.C0,f)
    for _,part in {s.Part1,e.Part1}do
     part.Size*=f
     for _,d in part:GetChildren()do
      if d:IsA('Attachment')then d.CFrame=scaled(d.CFrame,f)
      elseif d:IsA('Vector3Value')and d.Name=='OriginalSize'then d.Value=part.Size end
     end
    end
    s.Part1.CFrame=socket*s.C1:Inverse()
    e.Part1.CFrame=s.Part1.CFrame*e.C0*e.C1:Inverse()
    w.Part1.CFrame=e.Part1.CFrame*w.C0*w.C1:Inverse()
    for _,motor in {s,e,w}do for _,pair in {{motor.Part0,motor.C0},{motor.Part1,motor.C1}}do local a=pair[1]:FindFirstChild(motor.Name..'RigAttachment');if a then a.CFrame=pair[2]end end end
   end
  end
  c:SetAttribute('ArmReachFitted',true)
 end
 local lengths={};for _,side in {'Left','Right'}do local s,e,w=j[side..'Shoulder'],j[side..'Elbow'],j[side..'Wrist'];lengths[side]=(s.C1:Inverse()*e.C0).Position.Magnitude+(e.C1:Inverse()*w.C0).Position.Magnitude end
 result[id]=lengths
 local old=workspace.NewHeroCandidates:FindFirstChild(id..' Candidate');if old then old.Name=id..'_preview_before_arm_reach_fit';old.Parent=backups end
 local preview=c:Clone();preview.Name=id..' Candidate';preview:PivotTo(CFrame.new(55+(index-1)*7,c.Humanoid.HipHeight+1.03,12))
 for _,v in preview:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false end end
 preview.Parent=workspace.NewHeroCandidates
end
return result
