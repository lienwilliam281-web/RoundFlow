# RoundFlow

Run independent, server-controlled rounds in Roblox. Each arena owns its clock and player list. No dependencies or background loops inside the module.

**Waiting → Countdown → Playing → Results → Waiting**

A countdown cancels if too few players are ready. The roster locks at the start of play. A spectator joining at the same time as a participant leaves cannot silently take their slot.

## Try it in Studio

Create a ModuleScript named RoundFlow in ServerScriptService and paste in RoundFlow.luau. Add a sibling Script with the following code. Use two test players or set the minimum to 1 for a solo demo.

```luau
local Players = game:GetService("Players")
local RoundFlow = require(script.Parent.RoundFlow)
local arena = RoundFlow.new(2, 5, 90, 8)

while true do
    local ready = {}
    for _, player in Players:GetPlayers() do
        if player.Presence == Enum.PlayerPresence.Connected then
            table.insert(ready, player.UserId)
        end
    end
    local state = arena.step(os.clock(), ready)
    if state.changed then
        print(state.roundId, state.phase, state.reason)
    end
    workspace:SetAttribute("RoundPhase", state.phase)
    workspace:SetAttribute("SecondsLeft", state.secondsLeft)
    task.wait(0.1)
end
```

## API

- `RoundFlow.new(minimum, countdown, duration, results)` takes a positive integer player minimum and three positive durations in seconds. Use one instance per arena.
- `arena.step(now, readyIds, finishRoundId?)` accepts a monotonic time in seconds and a dense array of ready user IDs. Duplicates count once. Pass the current round ID when the server verifies an objective. Older IDs are ignored.
- `arena.isPlaying(userId)` checks active participation. A player dropped from the roster must wait for the next round.

Each step returns a frozen snapshot with phase, changed, roundId, secondsLeft and reason. Only one transition occurs per step so a delayed update cannot skip a phase. The timer starts when the phase actually begins. Results report TooFewPlayers, Objective or Timeout, in that priority order. Use changed to trigger one-time actions. Your game supplies scoring, spawns and UI.

## Checks

Paste Checks.server.luau into a sibling Script in a test place. Run Play and check Output for “RoundFlow checks passed”. The checks use a simulated clock and require no connected players.
