-- Shared canonical arm-end contacts, independent of a hero's anatomical hands.
-- World holding continues to use HoldingPoses; these frame only the camera rig.
local function frame(x,y,z,rx,ry,rz)return CFrame.new(x,y,z)*CFrame.Angles(math.rad(rx or 0),math.rad(ry or 0),math.rad(rz or 0))end
return {
 ShieldCell={Height=.58,Frame=frame(.10,-.67,-1.7,0,-10,-8),Left=frame(-.22,-.10,.01),Right=frame(.14,.24,.02)},
 ShieldBattery={Height=.72,Frame=frame(.12,-.68,-1.85,0,-10,-8),Left=frame(-.26,-.14,.01),Right=frame(.16,.31,.02)},
 HealthPack={Height=.58,Frame=frame(.08,-.64,-1.7,10,0,8),Left=frame(-.23,-.12,.02),Right=frame(.20,.10,.03)},
 MedKit={Height=.68,Frame=frame(.10,-.65,-1.85,10,0,8),Left=frame(-.28,-.14,.02),Right=frame(.25,.12,.03)},
 FragGrenade={Height=.58,Frame=frame(.40,-.64,-1.65),Right=frame(.06,-.12,.02)},
}
