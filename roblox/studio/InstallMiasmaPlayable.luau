-- Modules/controllers must already be installed. Preserve Workspace preview.
local folder=game.ReplicatedStorage:FindFirstChild("HeroMovement")
assert(folder,"Movement package required")
local Rig=require(folder.HeroRig)
local Registry=require(folder.HeroRegistry)
local preview=workspace:FindFirstChild("Miasma Prototype")
local ok,reason=Rig.validate(preview);assert(ok,reason)
assert(not game.StarterPlayer:FindFirstChild("StarterCharacter"),"Existing StarterCharacter must be reviewed before replacing")
local templates=game.ServerStorage:FindFirstChild("HeroCharacters")
if not templates then templates=Instance.new("Folder");templates.Name="HeroCharacters";templates.Parent=game.ServerStorage end
assert(not templates:FindFirstChild("Miasma"),"Miasma template exists; inspect before replacing")
local character=preview:Clone();character.Name="Miasma"
Rig.prepare(character,"Miasma",Registry.Heroes.Miasma.DisplayName)
character.Parent=templates
local starter=character:Clone();starter.Name="StarterCharacter";starter.Parent=game.StarterPlayer
return game.HttpService:JSONEncode({template=character:GetFullName(),starter=starter:GetFullName(),rigValid=true,
 eyeHeight=starter:GetAttribute("CameraEyeHeight"),hip=starter.Humanoid.HipHeight,previewPreserved=preview.Parent==workspace})
