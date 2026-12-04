-- Fitted contact frames for the complete-import Miasma rig. Offsets are relative
-- to the prop centre; hands remain independent of its render/collision geometry.
local function cf(x,y,z,rx,ry,rz)return CFrame.new(x,y,z)*CFrame.Angles(math.rad(rx or 0),math.rad(ry or 0),math.rad(rz or 0))end
return {
 FragGrenade={Height=.95,Offset=cf(.60,-.74,-1.20),Left=false,Right=cf(0,-.18,.05),FP=cf(.44,-.94,-1.65),FPHeight=.65,Twist=.30},
 ShieldCell={FPRight=cf(.46,.28,-.12,0,10,80),Height=.75,Offset=cf(-.03,-.57,-1.36,0,-10,-8),Left=cf(-.29,-.34,.18,0,-15,-95),Right=cf(.19,.30,.12,0,10,80),FP=cf(.15,-.90,-1.65,0,-10,-8),FPHeight=.58,Twist=.30},
 ShieldBattery={FPRight=cf(.55,.32,-.14,0,10,80),Height=1,Offset=cf(-.08,-.66,-1.42,0,-10,-8),Left=cf(-.31,-.40,.18,0,-15,-95),Right=cf(.24,.39,.13,0,10,80),FP=cf(.15,-.98,-1.72,0,-10,-8),FPHeight=.72,Twist=.30},
 HealthPack={FPRight=cf(.46,.23,-.10,0,15,80),Height=.75,Offset=cf(-.08,-.71,-1.36,15,0,8),Left=cf(-.27,-.28,.17,0,-10,-85),Right=cf(.23,.25,.14,0,15,80),FP=cf(.12,-.96,-1.67,15,0,8),FPHeight=.58,Twist=.30},
 MedKit={FPRight=cf(.50,.27,-.12,0,15,80),Height=.85,Offset=cf(-.04,-.72,-1.42,12,0,6),Left=cf(-.32,-.34,.18,0,-10,-85),Right=cf(.27,.29,.15,0,15,80),FP=cf(.10,-1.01,-1.72,12,0,6),FPHeight=.64,Twist=.30},
}
