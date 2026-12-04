-- First spawn uses the engine's StarterCharacter so normal player bootstrap,
-- spawn location and respawn handling remain intact. Future server-authorized
-- SelectedHero changes swap to registered templates, never arbitrary models.
local Players=game:GetService("Players")
local folder=game.ReplicatedStorage:WaitForChild("HeroMovement")
local Registry=require(folder.HeroRegistry)
local Rig=require(folder.HeroRig)
local templates=game.ServerStorage:WaitForChild("HeroCharacters")
local swapping={}
local function apply(player,character)
 if swapping[player] or not character or not character.Parent then return end
 local id=player:GetAttribute("SelectedHero") or Registry.DefaultHero
 local def=Registry.Heroes[id]
 if not def then return end
 if def.Hidden then player:SetAttribute("SelectedHero",Registry.DefaultHero);return end
 if character:GetAttribute("HeroId")==id then return end
 local template=templates:FindFirstChild(def.TemplateName)
 local ok,reason=Rig.validate(template)
 if not ok then warn("[HeroService] "..reason);return end
 swapping[player]=true
 local new=template:Clone();new.Name=player.Name
 Rig.prepare(new,id,def.DisplayName)
 new:PivotTo(character:GetPivot())
 new.Parent=workspace
 player.Character=new
 swapping[player]=nil
 character:Destroy()
end
local function connect(player)
 if not Registry.Heroes[player:GetAttribute("SelectedHero")] or Registry.Heroes[player:GetAttribute("SelectedHero")].Hidden then player:SetAttribute("SelectedHero",Registry.DefaultHero) end
 player.CharacterAdded:Connect(function(ch)
  task.defer(apply,player,ch)
  -- A custom swapped character still needs the same automatic death recovery.
  local h=ch:WaitForChild("Humanoid",10)
  if h then h.Died:Once(function()
   task.delay(Players.RespawnTime+.1,function()
    if player.Parent and player.Character==ch then player:LoadCharacterAsync() end
   end)
  end) end
 end)
 player:GetAttributeChangedSignal("SelectedHero"):Connect(function() apply(player,player.Character) end)
 if player.Character then task.defer(apply,player,player.Character) end
end
Players.PlayerAdded:Connect(connect)
for _,p in Players:GetPlayers() do connect(p) end
Players.PlayerRemoving:Connect(function(p) swapping[p]=nil end)
