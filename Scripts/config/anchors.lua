-- Engine paths and property names (game v1.0.0, RE-UE4SS v4.0.0).
-- A game update that renames any of these is fixed here.
return {
  challenge = {
    gameLevelProp = "CurrentGameLevel",
    gameLevelValue = 5,
    roundSetterFn = "/Script/Bacchus.BCS_PlayerProgressSubsystem:SetCurrentRoundIndex",
  },
  bust = {
    fn = "/Script/Bacchus.BCS_DrinkerStatusComponent:Bust",
  },
  endings = {
    resolveFn = "/Script/Bacchus.BCS_PlayerProgressSubsystem:AchieveEnding",
  },
  tripDeath = {
    chanceProp = "TripDeathChance",
    afterAchievedProp = "TripDeathChanceAfterAchieved",
  },
  stateAbilities = {
    transitionsFn = "/Script/Bacchus.BCS_MainGameStateAbility:TransitionToNextState",
  },
}
