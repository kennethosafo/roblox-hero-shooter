-- Deterministic weapon cadence/thermal state. Callers supply monotonic time.
-- Server state is authoritative; the client uses an independent prediction copy.
local F={}
function F.update(gun,def,now)
 local previous=gun.ThermalAt or now
 local last=gun.LastFired or -math.huge
 if def.Heat then
  local elapsed=math.max(0,now-math.max(previous,last+def.Heat.CoolDelay))
  gun.Heat=math.max(0,(gun.Heat or 0)-elapsed*def.Heat.CoolRate)
  if gun.Overheated and now>=(gun.LockedUntil or 0) and gun.Heat<=def.Heat.Unlock then gun.Overheated=false end
 end
 if def.Charge then
  local elapsed=math.max(0,now-math.max(previous,last+def.Charge.DecayDelay))
  gun.Charge=math.max(0,(gun.Charge or 0)-elapsed*def.Charge.DecayRate)
 end
 gun.ThermalAt=now
end
function F.ready(gun,def,now)
 F.update(gun,def,now)
 if gun.Overheated then return false,'Overheated' end
 if now+.008<(gun.NextShot or 0) then return false,'Cadence' end
 return true
end
function F.interval(gun,def)
 local acceleration=def.Charge and (1-(gun.Charge or 0)*def.Charge.MaxAcceleration) or 1
 if def.Burst and (gun.BurstIndex or 0)>=def.Burst-1 then return def.BurstPause*acceleration end
 return 60/def.RPM*acceleration
end
function F.commit(gun,def,now)
 F.update(gun,def,now)
 local hand=def.Dual and ((gun.Hand or 0)==0 and 'Right' or 'Left') or 'Right'
 if def.Charge then gun.Charge=math.min(1,(gun.Charge or 0)+def.Charge.PerShot) end
 local interval=F.interval(gun,def)
 -- Preserve server-owned cadence across frame jitter, with at most .10 s catch-up.
 -- No client timestamp is trusted and long idle periods cannot bank shots.
 local previous=gun.NextShot or 0
 local recovery=def.Burst and (gun.BurstIndex or 0)>=def.Burst-1
 local anchor=previous>0 and previous>=now-.10 and not recovery and previous or now
 gun.NextShot=anchor+interval
 gun.BurstIndex=def.Burst and ((gun.BurstIndex or 0)+1)%def.Burst or 0
 if def.Dual then gun.Hand=1-(gun.Hand or 0) end
 if def.Heat then
  gun.Heat=math.min(1,(gun.Heat or 0)+def.Heat.PerShot)
  if gun.Heat>=1 then gun.Overheated=true;gun.LockedUntil=now+def.Heat.MinLock end
 end
 gun.LastFired=now;gun.ThermalAt=now
 return interval,hand
end
function F.cancel(gun,def,now)
 if not gun then return end
 F.update(gun,def,now)
 -- Interrupt a partial burst without shortening its recovery or clearing heat.
 if def.Burst and (gun.BurstIndex or 0)>0 then gun.NextShot=math.max(gun.NextShot or 0,now+def.BurstPause) end
 gun.BurstIndex=0
end
return F
