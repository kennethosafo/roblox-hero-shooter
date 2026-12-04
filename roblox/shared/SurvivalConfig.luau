-- Local prototype tuning. Items are consumed only after a successful timed use.
local C={MaxHealth=100,MaxShield=50,PackSlots=16,AttachmentStack=1}
C.Backpacks={{Id='White',Name='White backpack',Slots=8,Color=Color3.fromRGB(226,233,241)},{Id='Blue',Name='Blue backpack',Slots=12,Color=Color3.fromRGB(86,166,255)},{Id='Purple',Name='Purple backpack',Slots=16,Color=Color3.fromRGB(185,126,245)}}
C.Order={'ShieldCell','ShieldBattery','HealthPack','MedKit'}
C.Items={
 FragGrenade={Name='Frag grenade',Short='FRAG',Kind='Grenade',Stack=2,Color=Color3.fromRGB(184,205,125)},
 ShieldCell={Name='Shield cell',Short='CELL',Kind='Shield',Amount=25,Duration=2.5,Stack=4,Color=Color3.fromRGB(67,151,255)},
 ShieldBattery={Name='Shield battery',Short='BATTERY',Kind='Shield',Amount=1000,Duration=4,Stack=2,Color=Color3.fromRGB(165,105,245)},
 HealthPack={Name='Health pack',Short='HEALTH',Kind='Health',Amount=25,Duration=3,Stack=4,Color=Color3.fromRGB(245,105,107)},
 MedKit={Name='Medical kit',Short='MED KIT',Kind='Health',Amount=1000,Duration=5,Stack=2,Color=Color3.fromRGB(245,105,107)},
}
C.Tiers={{Shield=50,Goal=200,Color=Color3.fromRGB(220,231,238)},{Shield=75,Goal=500,Color=Color3.fromRGB(55,155,255)},{Shield=100,Goal=900,Color=Color3.fromRGB(170,100,245)},{Shield=125,Color=Color3.fromRGB(242,80,96)}}
return C
