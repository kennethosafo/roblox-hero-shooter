-- Authored procedural reload phases; every transform derives from rest frames.
local P={}
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
function P.reload(progress,kind,rounds)
 local t=math.clamp(progress,0,1);kind=kind or 'Magazine'
 local envelope=smooth(t/.12)*(1-smooth((t-.88)/.12))
 local grab=smooth((t-.06)/.13)*(1-smooth((t-.76)/.20))
 local drop=smooth((t-.19)/.14)*(1-smooth((t-.48)/.21))
 local bolt=smooth((t-.73)/.06)*(1-smooth((t-.88)/.08))
 if kind=='ShellFeed' then
  local cycle=math.clamp((t-.12)/.72,0,.9999)*math.max(1,rounds or 1)
  drop=math.sin((cycle%1)*math.pi)^2*envelope
 end
 local roll=kind=='Dual' and -16 or kind=='ShellFeed' and 18 or kind=='Cell' and -18 or -22
 return {Grab=grab,Drop=drop,Roll=roll*envelope,Bolt=bolt,Hide=kind=='Magazine' and t>.35 and t<.47,
  Gun=CFrame.new(-.10*envelope,.10*envelope,.04*envelope)*CFrame.Angles(math.rad(-7*envelope),math.rad(6*envelope),math.rad(roll*envelope)),
  Prop=kind~='Magazine' and kind~='Dual' and t>.15 and t<.75,
  Envelope=envelope}
end
function P.magazineContact(part)
 return part.CFrame*CFrame.new(-part.Size.X/2-.025,0,0)
end
return P
