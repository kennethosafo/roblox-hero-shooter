-- Shared hero-independent audio lifecycle. No client requests can emit world cues.
local Players=game:GetService('Players');local Run=game:GetService('RunService')
local F=game.ReplicatedStorage:WaitForChild('HeroWeapons');local Mix=require(F.SoundDesign)
local p=Players.LocalPlayer;local loop;local connections={};local current;local generation=0
local function stop()Mix.stop(loop);loop=nil;current=nil end
local function bind(c)
 generation+=1;local token=generation;stop();for _,cn in connections do cn:Disconnect()end;table.clear(connections)
 local function update()
  local id=c:GetAttribute('UsingSupply');if id==current then return end;stop();current=id
  if not id then return end
  local item=require(F.SurvivalConfig).Items[id];if not item then return end
  local shield=item.Kind=='Shield'
  if shield then
   -- Very faint, dry sine hum: no mechanical recording, crackle or echo.
   local duration=math.max(.1,(c:GetAttribute('SupplyEnds')or(workspace:GetServerTimeNow()+item.Duration))-workspace:GetServerTimeNow())
   loop=Mix.play('ShieldSoftTone',game.SoundService,0,.55,nil,{Loop=true,Dry=true,High=-30,Mid=-12,Low=-3})
   if loop then
    local tween=game:GetService('TweenService');tween:Create(loop,TweenInfo.new(.25),{Volume=.012}):Play()
    tween:Create(loop,TweenInfo.new(duration,Enum.EasingStyle.Linear),{PlaybackSpeed=.70}):Play()
   end
  else Mix.play('MedicalCloth',game.SoundService,.7,1.15,.5,{Start=.3});loop=Mix.play('MedicalCloth',game.SoundService,1.1,1.05,nil,{Loop=true,Start=.35,High=-3})end
 end
 table.insert(connections,c:GetAttributeChangedSignal('UsingSupply'):Connect(update))
 table.insert(connections,c:GetAttributeChangedSignal('FragEquipped'):Connect(function()if c:GetAttribute('FragEquipped')then Mix.reload(game.SoundService,1,'Grenade')end end))
 task.spawn(function()local h=c:WaitForChild('Humanoid',10);if h and token==generation then table.insert(connections,h.Died:Connect(stop))end end)
 update()
end
p.CharacterAdded:Connect(bind);if p.Character then bind(p.Character)end
F:WaitForChild('SoundCue').OnClientEvent:Connect(function(cue,position)
 if cue=='SupplyComplete'then
  local item=require(F.SurvivalConfig).Items[position];if item and item.Kind~='Shield'then Mix.reload(game.SoundService,3,'Medical')end
  return
 end
 Mix.world(cue,position)
end)
local world=workspace:WaitForChild('MiasmaAbilities');local zoneLoops={}
local function queue(m)
 task.spawn(function()
  for _=1,40 do
   if not m.Parent then return end
   if m:GetAttribute('GasZone')and m.PrimaryPart then
    zoneLoops[m]=Mix.play('GasPressure',m.PrimaryPart,.10,.78,nil,{Loop=true,Start=.5,High=-8,Range=55});return
   end
   if m:GetAttribute('Trap')or m:GetAttribute('Projectile')then return end
   task.wait(.05)
  end
 end)
end
world.ChildAdded:Connect(queue);for _,m in world:GetChildren()do queue(m)end
world.ChildRemoved:Connect(function(m)Mix.stop(zoneLoops[m]);zoneLoops[m]=nil end)
Run.Heartbeat:Connect(function()if current then local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');if not h or h.Health<=0 then stop()end end end)
