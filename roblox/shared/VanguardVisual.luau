-- Generated meshes only. Source meshes are retained separately in ServerStorage.
local V={}
function V.build(name)
 local source=game.ReplicatedStorage.HeroAbilities.VanguardModels:FindFirstChild(name);assert(source,'Generated Vanguard prop missing: '..name)
 local m=source:Clone();m.Name=name
 for _,p in m:GetDescendants()do if p:IsA('BasePart')then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.CastShadow=true;p:SetAttribute('DesignTransparency',p.Transparency) elseif p:IsA('LuaSourceContainer')then p:Destroy()end end
 return m
end
function V.mount(c)
 local hand=c:FindFirstChild('LeftHand');if not hand then return end
 local old=c:FindFirstChild('VanguardLauncher');if old then return old end
 local m=V.build('SmokeLauncher');m.Name='VanguardLauncher';m:ScaleTo(m:GetScale()*.65)
 local contact=require(game.ReplicatedStorage.HeroWeapons.WeaponHandling).contact(hand)
 local offset=contact*CFrame.new(0,.18,-.20)
 m:PivotTo(hand.CFrame*offset)
 local root=m.PrimaryPart
 for _,p in m:GetDescendants()do if p:IsA('BasePart')then p.Anchored=false;if p~=root then local w=Instance.new('WeldConstraint');w.Part0=root;w.Part1=p;w.Parent=p end end end
 local w=Instance.new('Motor6D');w.Name='VanguardLauncherMount';w.Part0=hand;w.Part1=root;w.C0=offset;w.Parent=root;m.Parent=c
 return m
end
return V
