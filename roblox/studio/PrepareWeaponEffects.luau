-- Only vetted particle textures and separately selected free Sound assets are retained.
local folder=game.ReplicatedStorage.HeroWeapons
assert(not folder:FindFirstChild('Effects'),'Effects already exist')
local effects=Instance.new('Folder');effects.Name='Effects';effects.Parent=folder
local function emitter(name,texture,lifetime,speed,size)
 local e=Instance.new('ParticleEmitter');e.Name=name;e.Texture='rbxassetid://'..texture;e.Enabled=false;e.Rate=0;e.Lifetime=NumberRange.new(lifetime*.75,lifetime);e.Speed=NumberRange.new(speed*.6,speed);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size),NumberSequenceKeypoint.new(1,0)});e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,1)});e.EmissionDirection=Enum.NormalId.Front;e.LightEmission=1;e.SpreadAngle=Vector2.new(8,8);e.Parent=effects;return e
end
emitter('Flash','13974905557',.06,2,.24)
emitter('Spark','13974731802',.15,12,.05)
local smoke=emitter('Smoke','13974662820',.18,1,.14);smoke.LightEmission=.1;smoke.Transparency=NumberSequence.new(.75,1);smoke.Rotation=NumberRange.new(-180,180)
local inspection=assert(game.ServerStorage:FindFirstChild('WeaponVFXInspection'))
for _,name in {'RifleShot','EnergyShot','ReloadClick'} do
 local sound=assert(inspection:FindFirstChild(name)):Clone()
 for _,n in sound:GetDescendants() do n:Destroy() end
 sound.Name=name;sound.Looped=false;sound.Playing=false;sound.Volume=.4;sound.Parent=effects
end
effects:SetAttribute('ToolboxEffectAssetId','13979289996')
assert(not effects:FindFirstChildWhichIsA('LuaSourceContainer',true))
inspection:Destroy()
game:GetService('ChangeHistoryService'):SetWaypoint('Install audited script-free muzzle effects and free audio')
return {emitters=3,sounds=3,scripts=0}
