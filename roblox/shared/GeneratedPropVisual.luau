-- Read-only clones of validated generated mesh templates. No primitive fallback.
local models=game.ReplicatedStorage:WaitForChild('HeroProps'):WaitForChild('Models')
local V={}
function V.build(id)
 local source=models:FindFirstChild(id);assert(source,'Generated prop missing: '..tostring(id))
 local m=source:Clone();m.Name=id
 for _,d in m:GetDescendants() do if d:IsA('BasePart') then d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false end end
 return m
end
return V
