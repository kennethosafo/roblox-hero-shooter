-- BREAKLINE public playtest. Match clocks are server authoritative.
local C={
 Brand='BREAKLINE',Version='PUBLIC PLAYTEST / 01',
 Maps={
  Vanguard={Name='Vanguard Relay Depot',Theme='Military command yard',Center=Vector3.new(0,0,700),Color=Color3.fromRGB(212,119,65)},
  Echo={Name='Echo Signal Exchange',Theme='Signal market and service alleys',Center=Vector3.new(360,0,700),Color=Color3.fromRGB(60,183,204)},
  Miasma={Name='Miasma Containment Works',Theme='Laboratory and processing yard',Center=Vector3.new(720,0,700),Color=Color3.fromRGB(184,195,75)},
 },
 Order={'Vanguard','Echo','Miasma'},Heroes={'Vanguard','Echo','Miasma'},
 MaxSquad=3,MaxPlayers=12,MaxSquads=6,MinSquads=2,MatchSeconds=120,
 LoadingSeconds=5,CharacterSeconds=20,LoadoutSeconds=25,CountdownSeconds=4,
 SpawnProtection=2.5,RespawnSeconds=3,InviteSeconds=30,QueueBatchSeconds=5,
 -- Small public playtest: match ready squads in this server without a global handoff.
 GlobalMatchmaking=false,QueueTTL=90,ArrivalSeconds=30,
 Roles={{Name='ASSAULT',Count=5},{Name='SKIRMISHER',Count=7},{Name='RECON',Count=6},{Name='SUPPORT',Count=6},{Name='CONTROLLER',Count=4}},
 HeroInfo={
  Vanguard={Role='ASSAULT',Title='FRONTLINE COMMANDER',Tactical='Smoke launcher',Ultimate='Artillery barrage',Passive='Combat mobility',Color=Color3.fromRGB(217,126,74)},
  Echo={Role='SKIRMISHER',Title='HOLOGRAPHIC TRICKSTER',Tactical='Controllable decoy',Ultimate='Decoy squad',Passive='Misdirection',Color=Color3.fromRGB(66,192,205)},
  Miasma={Role='CONTROLLER',Title='AREA DENIAL SPECIALIST',Tactical='Gas trap',Ultimate='Gas grenade',Passive='Gas resistance',Color=Color3.fromRGB(196,198,82)},
 },
 Loadouts={
  {Name='CLOSE QUARTERS',Weapons={'SMG_F','SG_AUTO'},Description='Fast pressure / room clearing'},
  {Name='HEAVY',Weapons={'AR_M','Pistol_G'},Description='Hard hits / akimbo backup'},
  {Name='ASSAULT',Weapons={'AR_O','SMG_H'},Description='Versatile rifle / heavy SMG'},
  {Name='SPECIALIST',Weapons={'EN_BURST','SG_PUMP'},Description='Energy burst / pump shotgun'},
  {Name='LONG RANGE',Weapons={'SR_A','AR_N'},Description='Precision rifle / energy marksman'},
 },
}
return C
