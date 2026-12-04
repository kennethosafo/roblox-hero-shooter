# Combat audio sources and mix

New free Creator Store audio inserted into the current place. All loaded in Studio on 2026-11-28. SoundPalette IDs make playback reconstructible without source templates. Templates are retained in ReplicatedStorage.HeroWeapons.SoundDesignSources, muted and stopped. Original Effects sound templates remain archived in place but no longer have an active playback path.

| Palette source | Asset ID | Creator / source title |
| --- | --- | --- |
| AssaultCrack | 9113181642 | ProSoundEffects / Assault Rifle 21 |
| SMGCrack | 9113181639 | ProSoundEffects / Assault Rifle 20 |
| HeavyReport | 9118173988 | ProSoundEffects / Rifle Single Shots 3 |
| PistolReport | 9117402631 | ProSoundEffects / Pistol Single Shots 5 |
| ShotgunReport | 9114712952 | ProSoundEffects / Gun Live Ammunition 1 |
| Mechanism | 9117889370 | ProSoundEffects / Ppsh Burp Gun 1 |
| GasPressure | 9116496050 | ProSoundEffects / Medium Pressure Air Release 7 |
| MedicalCloth | 9113837381 | ProSoundEffects / Cloth Rub Soft Rustle 3 |
| EnergyDischarge | 9116279560 | ProSoundEffects / Lightning Flashes Quick Electrical Bursts 56 |
| DeepImpact | 9125484367 | ProSoundEffects / Deep Hits Big Reverberant Booms Rumbling Tail |
| FragBlast | 138533090376585 | 0FFZ3TI / Explosion Blast Impact Boom |
| ShieldCharge | 9125784811 | ProSoundEffects / Power Throb Tonal Hum Slow Pulse Electrical |

Source names/creators verified with MarketplaceService.GetProductInfo. These are library recordings, not original Apex/RIVALS recordings. Several weapons share source reports; profiles vary EQ, level, duration and pitch, with mechanism layers and low-end layers for shotgun/sniper. This is not 13 separately recorded guns.

SoundDesign owns local playback, preloading, 48 voices, mix compression and transient fades. SoundCue is server-to-client only. Reloads have three cues aligned to existing procedural reload progress. Shield/medical audio is local to the using player; spatial action cues and gas are heard by nearby clients. No custom footsteps or hit confirmation audio were added.

Tests validate loading, event routing, lifecycle and sampled headroom. They do not certify final premium sound quality. Listen in headphones to the full roster, suppressors, multiplayer near/far balance, sustained automatic fire and medical cloth levels before creative approval.

## Shield revision
User rejected the first shield sound. ShieldRechargeV2 (122698243579876, Trime_X24, “Energy Shield charge”) now supplies a continuous phrase fitted to cell/battery use duration with a short fade-in and softened highs. The old ShieldCharge source remains archived but is no longer played. Shield actions no longer use EnergyDischarge; completion uses a quiet mechanism close. Both completed uses and cancellation were checked in fresh Play; subjective approval remains pending.

User clarification: shield cell and battery should be toned down, charging only. Reduced charge gain to .07/.085 (about 9 dB lower) and removed the completion click. Medical completion remains separate. Live source checked; no gameplay timing changes.

Further user correction: prior recording still sounded loud/mechanical. Replaced shield playback with a faint 440 Hz sine source (80768358891915, BuilderBillbert), pitched gradually from .55 to .70, gain .012 with softened EQ. Separate HeroShieldDry route has no compressor, echo or reverb effects. No mechanical recording or completion click. Fresh Play confirmed loaded/playing, .012 volume and zero bus effects. Creative listening approval pending.

## Energy report replacement — 2026-11-28

User rejected the electrical frying texture. All four energy report profiles (AR_L, AR_N, EN_HEAT, EN_BURST) now use **EnergyPulse**, free Creator Store asset **71286443122760**, “Exo Laser Shoot,” creator **TheBaconHair_745**. Imported source retained as EnergyPulse_ExoLaserShoot. Source duration 0.663s; reports are trimmed to 0.21–0.33s with distinct pitches/gains and existing intimate mechanism layer. The previous Lightning recording is no longer a weapon firing body. ShieldSoftTone and its quiet dry charging route are unchanged. Asset loading and native firing tested; subjective listening approval remains with the user.
