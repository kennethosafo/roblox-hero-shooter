-- Prototype defaults. Server also accepts live Experience Config keys prefixed Movement_.
-- Studio tuning: edit attributes on ReplicatedStorage.HeroMovement.Settings before Play.
return {
 WalkSpeed = 18, SprintSpeed = 28, CrouchSpeed = 8,
 GroundAcceleration = 160, GroundDeceleration = 220, StrafeAcceleration = 260, AirAcceleration = 25, ADSMoveScale = .86,
 JumpVelocity = 49, CoyoteTime = 0.10, JumpBuffer = 0.12,
 CrouchHipDrop = 1.1, TransitionSharpness = 14,
 SlideMinSpeed = 20, SlideEntryBoost = 2, SlideMaxSpeed = 43,
 SlideFriction = 17, SlideDuration = 1.15, SlideCooldown = 0.65,
 SlideSteering = 0.9, SlopeGravityScale = 0.5,
 ZiplineSpeed = 24, ZiplineRange = 7, ZiplineRideOffset = 2.4, ZiplineStandoff = 0.65,
 WalkFOV = 80, SprintFOV = 86, SlideFOV = 92,
 CameraBob = 0.018, CameraRoll = .65, MouseSensitivity = 0.14,
}
