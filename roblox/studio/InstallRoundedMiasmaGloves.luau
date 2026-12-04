-- Generated mitten cosmetic; original hand meshes, joints and contact frames remain
-- intact beneath it. Source and complete pre-change templates are preserved.
local SS=game:GetService('ServerStorage')
local source=SS:WaitForChild('RoundedMiasmaGloveSource')
local mesh=source:FindFirstChildWhichIsA('MeshPart',true);assert(mesh,'Generated mitten mesh missing')
local backups=SS:FindFirstChild('HeroCharacterBackups')
local function fit(c)
 if not c or c:GetAttribute('GloveStyle')=='Rounded' then return end
 local backup=c:Clone();backup.Name=c.Name..'BeforeRoundedGloves';backup.Parent=backups
 local backup=c:Clone();backup.Name=c.Name..'_BeforeRoundedGloves';backup.Parent=backups
 for _,side in {'Left','Right'}do
  local hand=c[side..'Hand'];hand:SetAttribute('OriginalHandTransparency',hand.Transparency);hand.Transparency=1
  local grip=hand:FindFirstChild(side..'GripAttachment')
  local glove=mesh:Clone();glove.Name='RoundedGlove'
  for _,child in glove:GetChildren()do child:Destroy()end
  glove.Size=Vector3.new(.72,.80,.64);glove.Color=Color3.fromRGB(24,28,38);glove.TextureID='';glove.Material=Enum.Material.SmoothPlastic
  glove.Anchored=false;glove.Massless=true;glove.CanCollide=false;glove.CanTouch=false;glove.CanQuery=false
  local offset=CFrame.new(grip.Position+Vector3.new(0,.08,.08))*CFrame.Angles(0,side=='Right' and math.pi or 0,0)
  glove.Size=Vector3.new(.64,.80,.60)
  glove.CFrame=hand.CFrame*offset;glove.Parent=hand;hand.Transparency=1
  local weld=Instance.new('Weld');weld.Name='RoundedGloveWeld';weld.Part0=hand;weld.Part1=glove;weld.C0=offset;weld.Parent=glove
  hand:SetAttribute('GloveStyle','Rounded')
 end
 c:SetAttribute('GloveStyle','Rounded')
end
fit(SS.HeroCharacters.Miasma)
fit(game.StarterPlayer:FindFirstChild('StarterCharacter'))
fit(workspace:FindFirstChild('Miasma Prototype'))
return 'Rounded glove cosmetics installed; original skeleton/contact frames preserved'
