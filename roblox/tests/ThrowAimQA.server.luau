-- Play-only QA, excluded from production mapping. Native 3/LMB runs prediction check.
local A=require(game.ServerScriptService.HeroGasAbilityService)
local G=require(game.ServerScriptService.HeroFragGrenadeService)
local Flight=require(game.ReplicatedStorage.HeroWeapons.FragTrajectory)
local S=require(game.ServerScriptService.HeroWeaponService)
local p=game.Players:GetPlayers()[1];S.States[p].Inventory.Items.FragGrenade=6;S.Send(p)
local pos=Vector3.new(800,6,800)
local near=A.plant(p,p.Character,pos+Vector3.new(5,0,0));local far=A.plant(p,p.Character,pos+Vector3.new(19,0,0))
G.blast(pos,p,nil);assert(near.Triggered,'Near trap must burst');assert(not far.Triggered,'Outside blast radius')
local ends=near.Ends;G.blast(pos,p,nil);assert(near.Ends==ends,'No timer reset')
A.removeTrap(near,false);A.removeTrap(far,false)
local protected=A.plant(p,p.Character,pos+Vector3.new(5,0,0))
local wall=Instance.new('Part');wall.Size=Vector3.new(1,12,10);wall.Position=pos+Vector3.new(2.5,0,0);wall.Anchored=true;wall.Parent=workspace
G.blast(pos,p,nil);assert(not protected.Triggered,'Wall protects trap')
wall:Destroy();A.removeTrap(protected,false)
workspace:SetAttribute('TrapBlastQA','Near burst; far unaffected; wall protected; no timer reset')
local original=G.blast;local expected
game.ReplicatedStorage.HeroWeapons.Action.OnServerEvent:Connect(function(who,action,data)
 if who==p and action=='ThrowFrag'and type(data)=='table'then
  local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={p.Character,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')}
  local points,target=Flight.predict(p.Character.Head.Position,data.Direction,rp);expected=target
 end
end)
G.blast=function(actual,owner,ignore)
 if owner==p and expected then workspace:SetAttribute('FragPredictionError',(actual-expected).Magnitude)end
 return original(actual,owner,ignore)
end
