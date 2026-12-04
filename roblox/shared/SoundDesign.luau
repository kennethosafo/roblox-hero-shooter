-- Local mix only. Authoritative server cues choose WHEN a world effect happens.
local S={};local Palette=require(script.Parent.SoundPalette)
local SS=game:GetService('SoundService');local Debris=game:GetService('Debris')
local Tween=game:GetService('TweenService');local voices={};local random=Random.new()
local bus=SS:FindFirstChild('HeroSoundMix')or Instance.new('SoundGroup');bus.Name='HeroSoundMix';bus.Volume=.85;bus.Parent=SS
if not bus:FindFirstChild('MixCompressor')then
 local c=Instance.new('CompressorSoundEffect');c.Name='MixCompressor';c.Threshold=-9;c.Ratio=3;c.Attack=.008;c.Release=.12;c.GainMakeup=0;c.Parent=bus
end
-- A dry, unprocessed route for the deliberately subtle shield tone.
local dryBus=SS:FindFirstChild('HeroShieldDry')or Instance.new('SoundGroup');dryBus.Name='HeroShieldDry';dryBus.Volume=1;dryBus.Parent=SS
local function prune()
 for i=#voices,1,-1 do if not voices[i].Parent then table.remove(voices,i)end end
 while #voices>=48 do
  local index=1;for i,v in voices do if not v.Looped then index=i;break end end
  local old=table.remove(voices,index);old:Destroy()
 end
end
function S.play(name,parent,gain,pitch,duration,options)
 local id=Palette.Sources[name];if not id then return end;options=options or {};prune()
 local s=Instance.new('Sound');s.Name='Designed_'..name;s.SoundId='rbxassetid://'..id;s.SoundGroup=options.Dry and dryBus or bus
 s.Volume=gain or .3;s.PlaybackSpeed=pitch or 1;s.RollOffMode=Enum.RollOffMode.InverseTapered;s.RollOffMinDistance=10;s.RollOffMaxDistance=options.Range or 300
 s.Looped=options.Loop==true;s.TimePosition=options.Start or 0;s.Parent=parent or SS
 local eq=Instance.new('EqualizerSoundEffect');eq.LowGain=options.Low or 0;eq.MidGain=options.Mid or 0;eq.HighGain=options.High or 0;eq.Parent=s
 s:SetAttribute('CueSource',name);s:Play();table.insert(voices,s)
 if not s.Looped then
  local length=duration or 1
  task.delay(math.max(.02,length-.07),function()if s.Parent then Tween:Create(s,TweenInfo.new(.07),{Volume=0}):Play()end end)
  Debris:AddItem(s,length+.03)
 end
 return s
end
function S.stop(s)
 if s and s.Parent then s:Stop();s:Destroy()end
end
local function sourcePosition(parent)
 if parent and parent:IsA('Attachment')then return parent.WorldPosition end
 if parent and parent:IsA('BasePart')then return parent.Position end
end
function S.weapon(def,parent,quiet,remote)
 local profile=Palette.Weapons[def.Id]or Palette.Weapons[def.WeaponId]
 if not profile then
  profile=def.Class=='Sniper'and Palette.Weapons.SR_A or def.Class=='Shotgun'and Palette.Weapons.SG_PUMP or def.Class=='SMG'and Palette.Weapons.SMG_F or def.Class=='Pistol'and Palette.Weapons.Pistol_G or def.Ammo=='Energy'and Palette.Weapons.EN_BURST or Palette.Weapons.AR_O
 end
 local position=sourcePosition(parent);local camera=workspace.CurrentCamera;local distance=position and camera and(position-camera.CFrame.Position).Magnitude or 0
 local far=remote and math.clamp((distance-35)/130,0,1)or 0;local blocked=false
 if remote and position and camera and distance>3 then
  local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={game.Players.LocalPlayer.Character,parent.Parent,workspace:FindFirstChild('WeaponLoot')}
  blocked=workspace:Raycast(camera.CFrame.Position,position-camera.CFrame.Position,rp)~=nil
 end
 local gain=profile.Gain*(quiet and .28 or 1)*(blocked and .55 or 1)
 local high=-(far*9+(blocked and 13 or 0)+(quiet and 7 or 0))
 local pitch=profile.Pitch*random:NextNumber(.987,1.013)
 S.play(profile.Body,parent,gain,pitch,profile.Duration,{Low=profile.Low,High=high,Range=quiet and 110 or 420})
 -- Mechanical transient stays intimate; distant reports shed close-up handling.
 if far<.7 then S.play('Mechanism',parent,.065*(1-far)*(quiet and .75 or 1),1.2,.16,{Start=.46,Low=-8,High=1})end
 if profile.Sub and not quiet then S.play('DeepImpact',parent,profile.Sub*(1-far*.5),1.25,.45,{Low=3,Mid=-12,High=-20})end
end
function S.reload(parent,phase,kind)
 local speed=phase==1 and .9 or phase==2 and 1.03 or 1.16
 S.play('Mechanism',parent,phase==3 and .23 or .17,speed,.30,{Start=.43,Low=-4,High=2,Range=45})
 if phase==1 then S.play('MedicalCloth',parent,.16,1.25,.35,{Start=.4,High=-5,Range=30})end
 if kind=='Cell'and phase==2 then S.play('EnergyDischarge',parent,.10,1.4,.35,{Low=-8,High=-3,Range=35})end
end
function S.world(cue,position)
 if typeof(position)~='Vector3' then return end
 local p=Instance.new('Part');p.Name='SoundEmitter_'..cue;p.Size=Vector3.one*.05;p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Position=position;p.Parent=workspace;Debris:AddItem(p,7)
 if cue=='ArtilleryBlast'then
  S.play('FragBlast',p,.65,.85,3,{Low=2,High=-3,Range=550});S.play('DeepImpact',p,.3,.75,2.4,{Low=3,Mid=-9,High=-18,Range=450})
 elseif cue=='ArtilleryIncoming'then S.play('GasPressure',p,.17,1.5,1.1,{High=-7,Range=250})
 elseif cue=='ArtilleryImpact'then S.play('DeepImpact',p,.16,1.3,.4,{Low=1,High=-10,Range=140})
 elseif cue=='SmokeBloom'then S.play('GasPressure',p,.25,.85,1.5,{High=-6,Range=100})
 elseif cue=='SmokeLaunch'then S.play('Mechanism',p,.23,1.2,.3,{Start=.43,Range=110});S.play('GasPressure',p,.15,1.5,.25,{Range=110})
 elseif cue=='BeaconThrow'then S.play('MedicalCloth',p,.25,1.2,.3,{Range=45})
 elseif cue=='FragBlast'then
  S.play('FragBlast',p,.58,.98,2.8,{Low=1,High=-1,Range=500})
  S.play('DeepImpact',p,.25,.85,2.0,{Low=3,Mid=-8,High=-18,Range=350})
 elseif cue=='GasBurst'or cue=='GasUltimate'then
  S.play('GasPressure',p,cue=='GasUltimate'and .5 or .38,cue=='GasUltimate'and .82 or 1.05,1.3,{High=-2,Range=140})
  S.play('Mechanism',p,.18,.82,.23,{Start=.43,Range=90})
 elseif cue=='FragBounce'then S.play('Mechanism',p,.16,1.65,.13,{Start=.48,Low=-7,High=-3,Range=50})
 elseif cue=='FragThrow'then S.play('MedicalCloth',p,.22,1.35,.3,{Start=.4,Range=40})
 elseif cue=='TrapDeploy'or cue=='TrapRecall'or cue=='TrapDestroy'then
  S.play('Mechanism',p,.25,cue=='TrapDestroy'and .7 or 1,.32,{Start=.4,Range=70})
 end
end
-- Warm recordings off the input path; never block firing waiting for audio.
task.spawn(function()
 local list={};for name,id in Palette.Sources do local s=Instance.new('Sound');s.Name=name;s.SoundId='rbxassetid://'..id;s.Parent=script;table.insert(list,s)end
 game:GetService('ContentProvider'):PreloadAsync(list)
 for _,s in list do s:Destroy()end
end)
return S
