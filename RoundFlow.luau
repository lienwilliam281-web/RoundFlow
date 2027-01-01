--!strict
-- One independent clock and roster per arena. No background tasks.
local RoundFlow = {}

function RoundFlow.new(minimum: number, countdown: number, duration: number, results: number)
    assert(minimum >= 1 and minimum % 1 == 0, "Expected a positive integer minimum")
    for _, seconds in { countdown, duration, results } do
        assert(seconds > 0 and seconds < math.huge, "Expected finite positive seconds")
    end

    local phase: string = "Waiting"
    local deadline, roundId, last = 0, 0, -math.huge
    local roster: {[number]: boolean} = {}
    local reason: string? = nil
    local arena = {}

    function arena.step(now: number, readyIds: {number}, finishRoundId: number?)
        assert(now >= last and math.abs(now) < math.huge, "Clock must be finite and monotonic")
        local ready: {[number]: boolean} = {}
        local count = 0
        for _, id in readyIds do
            if not ready[id] then
                ready[id] = true
                count += 1
            end
        end
        last = now
        local previous = phase
        if phase == "Waiting" then
            if count >= minimum then
                phase, deadline = "Countdown", now + countdown
            end
        elseif phase == "Countdown" then
            if count < minimum then
                phase = "Waiting"
            elseif now >= deadline then
                roundId += 1
                roster = ready
                phase, deadline = "Playing", now + duration
            end
        elseif phase == "Playing" then
            -- Late arrivals cannot replace participants who left.
            local remaining = 0
            for id in roster do
                if ready[id] then
                    remaining += 1
                else
                    roster[id] = nil
                end
            end
            if remaining < minimum then
                reason = "TooFewPlayers"
            elseif finishRoundId == roundId then
                reason = "Objective"
            elseif now >= deadline then
                reason = "Timeout"
            end
            if reason then
                phase, deadline = "Results", now + results
            end
        elseif now >= deadline then
            phase, reason = "Waiting", nil
            table.clear(roster)
        end
        return table.freeze({
            phase = phase,
            changed = previous ~= phase,
            roundId = roundId,
            secondsLeft = if phase == "Waiting" then 0 else math.ceil(deadline - now),
            reason = reason,
        })
    end

    function arena.isPlaying(id: number): boolean
        return phase == "Playing" and roster[id] == true
    end

    return table.freeze(arena)
end

return table.freeze(RoundFlow)
