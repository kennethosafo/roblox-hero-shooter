-- Run after RebuildMiasmaV2Rig and candidate validation. Keeps v1/v2 backups intact.
local SS=game.ServerStorage;local backups=SS.HeroCharacterBackups
local candidate=SS:FindFirstChild('MiasmaRepairedCandidate') or workspace:FindFirstChild('MiasmaRepairedCandidate')
assert(candidate,'Build the complete-import candidate first')
local Rig=require(game.ReplicatedStorage.HeroMovement.HeroRig);assert(Rig.validate(candidate))
local function archive(m,name)
 if not backups:FindFirstChild(name)then m.Name=name;m.Parent=backups else m:Destroy()end
end
local m=candidate:Clone();m.Name='Miasma';m:PivotTo(backups.Miasma_v1_template.HumanoidRootPart.CFrame)
Rig.prepare(m,'Miasma','Miasma')
archive(SS.HeroCharacters.Miasma,'Miasma_v2_before_complete_rig_repair')
archive(game.StarterPlayer.StarterCharacter,'Miasma_v2_Starter_before_complete_rig_repair')
m.Parent=SS.HeroCharacters
local starter=m:Clone();starter.Name='StarterCharacter';starter.Parent=game.StarterPlayer
local old=workspace:FindFirstChild('Miasma Prototype')
if old then
 local cf=old.HumanoidRootPart.CFrame
 local preview=candidate:Clone();preview.Name='Miasma Prototype';preview:PivotTo(cf)
 for _,v in old:GetDescendants()do if v:IsA('BillboardGui')then local copy=v:Clone();copy.Parent=preview:FindFirstChild(v.Parent.Name,true) or preview end end
 old.Name='Miasma_v1_preview_before_complete_rig_repair';old.Parent=backups;preview.Parent=workspace
end
candidate.Parent=SS
game.ChangeHistoryService:SetWaypoint('Install validated complete-import Miasma character')
return 'Installed repaired Miasma in both spawn templates and preview; v1/v2 backups retained'
