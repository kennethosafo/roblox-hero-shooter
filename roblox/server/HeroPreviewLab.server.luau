-- Studio-only character review. Production selection/abilities are separate work.
if not game:GetService('RunService'):IsStudio()then return end
local Players=game:GetService('Players')
local function prompt(model,id)
 local root=model and model:FindFirstChild('HumanoidRootPart');if not root then return end
 local q=Instance.new('ProximityPrompt');q.Name='HeroPreviewSelect';q.ActionText='Test character';q.ObjectText=id;q.KeyboardKeyCode=Enum.KeyCode.E;q.HoldDuration=.2;q.MaxActivationDistance=9;q.RequiresLineOfSight=false;q.Parent=root
 q.Triggered:Connect(function(player)if player.Parent==Players then player:SetAttribute('SelectedHero',id)end end)
end
local group=workspace:WaitForChild('NewHeroCandidates',10)
if group then for _,id in {'Vanguard','Echo'}do prompt(group:FindFirstChild(id..' Candidate'),id)end end
prompt(workspace:FindFirstChild('Miasma Prototype'),'Miasma')
