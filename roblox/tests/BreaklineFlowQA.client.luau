-- Temporary integration companion; deliberately not mapped into the shipped place.
local P=game.Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroPlaytest');local QA=F:WaitForChild('FlowQA',30);if not QA then return end
F.Action.OnClientEvent:Connect(function(kind,data)if kind=='Notice'then QA:FireServer('Notice',data)end end)
QA.OnClientEvent:Connect(function(action,data)
 if action=='Inspect'then
  local gui=P.PlayerGui:FindFirstChild('Breakline');local page=gui and gui.Canvas.Page;local count=0
  if page then for _,v in page:GetChildren()do if v.Name:match('^LockedHero')or v.Name:match('^HeroVanguard$')or v.Name:match('^HeroEcho$')or v.Name:match('^HeroMiasma$')then count+=1 end end end
  QA:FireServer('Inspected',{Phase=P:GetAttribute('SessionPhase'),GUI=gui~=nil,Portraits=count,Input=P.Character and P.Character:GetAttribute('InputCaptured')})
 else F.Action:FireServer(action,data)end
end)
