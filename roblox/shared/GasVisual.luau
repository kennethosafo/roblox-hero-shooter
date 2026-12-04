-- The same generated tactical mesh is used in-hand flight and on the ground.
local Visual=require(game.ReplicatedStorage.HeroWeapons.GeneratedPropVisual)
local V={}
function V.canister(ultimate)
 local m=Visual.build(ultimate and 'GasGrenade' or 'GasTrap')
 if not ultimate then local _,size=m:GetBoundingBox();m:ScaleTo(m:GetScale()*require(script.Parent.GasAbilityConfig).Tactical.ModelHeight/size.Y) end
 return m
end
return V
