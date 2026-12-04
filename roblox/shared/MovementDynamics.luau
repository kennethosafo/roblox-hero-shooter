-- Pure, frame-rate-independent bounded horizontal acceleration.
local D={}
function D.approach(current,target,rate,dt)
 local delta=target-current;local step=rate*math.clamp(dt,0,.1)
 return delta.Magnitude>step and current+delta.Unit*step or target
end
function D.rate(current,wish,cfg)
 if wish.Magnitude<.01 then return cfg.GroundDeceleration end
 if current.Magnitude>.1 and current.Unit:Dot(wish.Unit)<.25 then return cfg.StrafeAcceleration end
 return cfg.GroundAcceleration
end
return D
