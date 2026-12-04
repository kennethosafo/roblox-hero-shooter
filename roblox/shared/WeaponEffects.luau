-- Client cosmetics only. Damage and ammunition never originate here.
local Debris=game:GetService('Debris')
local Run=game:GetService('RunService')
local Config=require(script.Parent.WeaponConfig)
local assets=script.Parent:WaitForChild('Effects')
local Effects={}
local Audio=require(script.Parent.SoundDesign)
function Effects.reload(parent,phase,kind)Audio.reload(parent,phase or 3,kind)end
function Effects.muzzle(model,definition,quiet,remote)
 local mount=model and model.PrimaryPart and model.PrimaryPart:FindFirstChild('MuzzleMount')
 if not mount then return end
 local emitter=mount:FindFirstChild('ShotFlash')
 if not emitter then
  emitter=assets.Flash:Clone();emitter.Name='ShotFlash';emitter.Parent=mount
  local smoke=assets.Smoke:Clone();smoke.Name='ShotSmoke';smoke.Parent=mount
  local light=Instance.new('PointLight');light.Name='ShotLight';light.Enabled=false;light.Range=5;light.Brightness=1;light.Shadows=false;light.Parent=mount
 end
 emitter.Color=ColorSequence.new(Config.Ammo[definition.Ammo].Color)
 emitter:Emit(quiet and 1 or 3)
 mount.ShotSmoke:Emit(quiet and 1 or 2)
 local light=mount.ShotLight;light.Color=Config.Ammo[definition.Ammo].Color
 light.Enabled=not quiet;task.delay(.035,function()if light.Parent then light.Enabled=false end end)
 Audio.weapon(definition,mount,quiet,remote)
end
function Effects.remoteShot(data)
 local p=Instance.new('Part');p.Name='RemoteMuzzleEffect';p.Size=Vector3.one*.05;p.Transparency=1;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Anchored=true;p.CFrame=CFrame.lookAt(data.From,data.To);p.Parent=workspace
 local a=Instance.new('Attachment');a.Name='MuzzleMount';a.Parent=p
 local m={PrimaryPart=p}
 -- Reuse the same attachment effect without adding any game scripts.
 Effects.muzzle(m,Config.Weapons[data.WeaponId] or {Ammo=data.Ammo,Class=data.Class},data.Quiet,true);Debris:AddItem(p,3)
end
-- Short travelling streaks only: never draw muzzle-to-impact laser rods.
local streaks={}
Run.RenderStepped:Connect(function(dt)
 for i=#streaks,1,-1 do
  local d=streaks[i];d.Distance+=dt*d.Speed
  if not d.Part.Parent or d.Distance-d.Length>=d.Range then
   d.Part:Destroy();table.remove(streaks,i)
  else
   local head=math.min(d.Distance,d.Range);local tail=math.max(0,d.Distance-d.Length)
   local length=math.max(.01,head-tail)
   d.Part.Size=Vector3.new(d.Width,d.Width,length)
   local middle=d.From+d.Direction*(tail+length*.5)
   d.Part.CFrame=CFrame.lookAt(middle,middle+d.Direction)
  end
 end
end)
function Effects.tracer(from,to,data)
 local delta=to-from;local range=delta.Magnitude
 if range<2 or #streaks>=96 then return end
 local energy=data.Ammo=='Energy'
 local p=Instance.new('Part');p.Name='WeaponBallisticStreak';p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Material=Enum.Material.Neon;p.Color=energy and Color3.fromRGB(202,228,211)or Color3.fromRGB(255,218,155)
 p.Transparency=data.Quiet and .75 or .35;p.Size=Vector3.one*.025;p.CFrame=CFrame.new(from);p.Parent=workspace
 table.insert(streaks,{Part=p,From=from,Direction=delta.Unit,Range=range,Distance=0,Speed=energy and 1350 or 1800,Length=math.min(range,energy and 1.1 or 2.2),Width=energy and .035 or .02})
 Debris:AddItem(p,1)
end
function Effects.impact(data)
 if not data.Hit then return end
 local p=Instance.new('Part');p.Name='BulletImpact';p.Size=Vector3.one*.04;p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CFrame=CFrame.lookAt(data.To,data.To+data.Normal);p.Parent=workspace
 local attachment=Instance.new('Attachment');attachment.Parent=p
 local e=assets.Spark:Clone();e.Color=ColorSequence.new(data.Damage>0 and Color3.fromRGB(255,196,105) or Color3.fromRGB(193,193,179));e.Parent=attachment;e:Emit(5)
 Debris:AddItem(p,.45)
end
return Effects
