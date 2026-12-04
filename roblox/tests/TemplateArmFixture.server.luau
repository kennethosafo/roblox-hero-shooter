-- Play-only manual QA fixture; not mapped into the place. Never run in Edit.
assert(game:GetService('RunService'):IsRunning(),'Play only')
local S=require(game.ServerScriptService.HeroWeaponService)
local V=require(game.ServerScriptService.HeroSurvivalService)
local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory)
local C=require(game.ReplicatedStorage.HeroWeapons.SurvivalConfig)
local p=game.Players:GetPlayers()[1];local st=S.States[p]
local function equip(id)
 local g=I.weapon(id,'template-qa-'..id);g.Magazine=math.max(1,math.floor(S.Definitions[id].Magazine/2))
 st.Inventory.Slots={g,false};st.Inventory.Active=1;st.Inventory.Ammo={Light=240,Heavy=240,Energy=240,Shells=80}
 st.Inventory.Items={ShieldCell=5,ShieldBattery=2,HealthPack=3,MedKit=1,FragGrenade=2}
 st.Holstered=false;st.SwitchUntil=0;st.Reloading=nil;V.cancel(p,st);S.Held(p);S.Send(p)
end
workspace:GetAttributeChangedSignal('ArmQAWeapon'):Connect(function()equip(workspace:GetAttribute('ArmQAWeapon'))end)
workspace:GetAttributeChangedSignal('ArmQASupply'):Connect(function()
 local id=workspace:GetAttribute('ArmQASupply');V.cancel(p,st)
 if not id or id==''then S.Send(p);return end
 p.Character.Humanoid.Health=50;p.Character:SetAttribute('Shield',10)
 C.Items[id].Duration=30 -- Review pose; this changes the runtime module only.
 assert(V.use(p,st,id,S),'Could not use QA supply')
end)
equip('AR_O')
