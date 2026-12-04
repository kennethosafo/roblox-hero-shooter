-- Add future validated R15 templates to ServerStorage.HeroCharacters and list
-- them here. All heroes use the same movement controller unless approved later.
local Registry = {
 DefaultHero = "Miasma",
 Heroes = {
  Miasma = {
   DisplayName = "Miasma",
   TemplateName = "Miasma",
   FirstPersonStyle = "Miasma",
   Animations = {
    Idle = "rbxassetid://507766388",
    Walk = "rbxassetid://913402848",
    Sprint = "rbxassetid://913376220",
    Jump = "rbxassetid://507765000",
    Fall = "rbxassetid://507767968",
   },
  },
 },
}

for _,id in {'Vanguard','Echo','Vector'}do
 Registry.Heroes[id]={DisplayName=id,TemplateName=id,FirstPersonStyle=id,Animations=table.clone(Registry.Heroes.Miasma.Animations),Candidate=true,AbilitiesReady=false}
end
Registry.Heroes.Vanguard.AbilitiesReady=true
Registry.Heroes.Echo.AbilitiesReady=true
Registry.Heroes.Vector.AbilitiesReady=true
Registry.Heroes.Vector.Hidden=true -- User requested temporary removal; source preserved.
return Registry
