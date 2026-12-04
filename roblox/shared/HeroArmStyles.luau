-- Visual-only skins for one shared first-person arm rig. Future heroes opt in via
-- HeroRegistry.Heroes[id].FirstPersonStyle; unknown heroes receive Default.
local Styles={
 Default={Width=.38,Length=3.2,EndColor=Color3.fromRGB(46,54,65),SleeveColor=Color3.fromRGB(88,101,118),AccentColor=Color3.fromRGB(210,220,230),AccentAt=.75},
 Miasma={Width=.38,Length=3.2,EndColor=Color3.fromRGB(25,31,49),SleeveColor=Color3.fromRGB(219,187,28),AccentColor=Color3.fromRGB(237,215,64),AccentAt=.75},
 Vanguard={Width=.38,Length=3.2,EndColor=Color3.fromRGB(34,39,47),SleeveColor=Color3.fromRGB(79,88,98),AccentColor=Color3.fromRGB(226,123,48),AccentAt=.75},
 Echo={Width=.38,Length=3.2,EndColor=Color3.fromRGB(40,44,49),SleeveColor=Color3.fromRGB(204,159,37),AccentColor=Color3.fromRGB(76,203,218),AccentAt=.75},
 Vector={Width=.38,Length=3.2,EndColor=Color3.fromRGB(58,72,82),SleeveColor=Color3.fromRGB(58,65,73),AccentColor=Color3.fromRGB(193,112,44),AccentAt=.75},
}
local Registry=require(script.Parent.HeroRegistry)
local S={}
function S.get(heroId)
 local hero=Registry.Heroes[heroId]
 return Styles[hero and hero.FirstPersonStyle or heroId] or Styles.Default
end
return S
