return {
  enabled = true,
  dryRun = false,                  -- true = only log what would be blocked
  suppressIn99Only = true,         -- never touch Story-mode endings
  blockBadEnds = { "PERDITION", "DARLING_DIED", "SELF_POLLUTION",
                   "PANDORAS_BOX", "LUSSURIA", "COCYTUS", "BEHOLD_HELL_IS_WITHIN_YOU" },
  candleLossRetrySameRound = true, -- a loss with 0 candles is treated like losing a candle
  selfPollutionMinMax = 1,         -- in 99 mode, the player's alcohol limit never drops below this
  -- Optional story-flavour extension, not part of bad-end blocking. 99 mode only: after a loss,
  -- Femme skips her reaction animations (including the eerie one) and plays her normal idle.
  neutralFamOnLoss = false,
  neutralFamAnimTag = "Bacchus.Anim.Fam.MainGame.Idle",
  debugLog = false,
  debugHotkeys = false,            -- F4=restore max, F5=max 0, F6=bust, F7=status, F9=overkill bust
  -- Semantic name -> in-game EndingID (game v1.0.0).
  endingIdMap = {
    PERDITION = 1,
    LUSSURIA = 2,
    RIVEDER_LE_STELLE = 3,
    COCYTUS = 4,
    DARLING_DIED = 5,
    SELF_POLLUTION = 6,
    PANDORAS_BOX = 7,
    BEHOLD_HELL_IS_WITHIN_YOU = 8,
    GODDESS_REGAINED = 9,
    PARADISE_LOST = 10,
    A_TOAST_TO_HELL = 11,
  },
  candlePropCandidates = { "CurrentLP" },
}
