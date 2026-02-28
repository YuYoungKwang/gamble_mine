local Board = {}
Board.__index = Board

local GEM_KINDS = {
    ruby = true,
    sapphire = true,
    emerald = true,
    diamond = true
}

local function newGemCountMap()
    return {
        ruby = 0,
        sapphire = 0,
        emerald = 0,
        diamond = 0
    }
end

local function cloneDeck(deck)
    return {
        trap = deck.trap or 0,
        empty = deck.empty or 0,
        ruby = deck.ruby or 0,
        sapphire = deck.sapphire or 0,
        emerald = deck.emerald or 0,
        diamond = deck.diamond or 0
    }
end

local function normalizeWeights(weights)
    local total = 0
    for _, weight in pairs(weights) do
        total = total + math.max(0, weight)
    end
    if total <= 0 then
        local fallback = {
            trap = 0.24,
            empty = 0.46,
            ruby = 0.13,
            sapphire = 0.09,
            emerald = 0.06,
            diamond = 0.02
        }
        return fallback
    end
    local out = {}
    for key, weight in pairs(weights) do
        out[key] = math.max(0, weight) / total
    end
    return out
end

local function weightedRoll(weights)
    local roll = love.math.random()
    local acc = 0
    for _, key in ipairs({ "trap", "empty", "ruby", "sapphire", "emerald", "diamond" }) do
        acc = acc + (weights[key] or 0)
        if roll <= acc then
            return key
        end
    end
    return "empty"
end

function Board.new(width, height, deck)
    local self = setmetatable({}, Board)
    self.width = width
    self.height = height
    self.deck = cloneDeck(deck)
    self.initialized = false
    self.flagCounter = 0
    self.cells = {}
    for y = 1, self.height do
        self.cells[y] = {}
        for x = 1, self.width do
            self.cells[y][x] = {
                state = "hidden", -- hidden, flagged, revealed, mined
                kind = "empty",
                trapAdj = 0,
                gemAdj = 0,
                gemCounts = newGemCountMap(),
                flagOrder = 0
            }
        end
    end
    return self
end

function Board:inBounds(x, y)
    return x >= 1 and x <= self.width and y >= 1 and y <= self.height
end

function Board:getCell(x, y)
    if not self:inBounds(x, y) then
        return nil
    end
    return self.cells[y][x]
end

function Board:neighbors(x, y)
    local out = {}
    for dy = -1, 1 do
        for dx = -1, 1 do
            if not (dx == 0 and dy == 0) then
                local nx = x + dx
                local ny = y + dy
                if self:inBounds(nx, ny) then
                    table.insert(out, { nx, ny })
                end
            end
        end
    end
    return out
end

function Board:rollKind(allowTrap)
    local weights = cloneDeck(self.deck)
    if not allowTrap then
        weights.trap = 0
    end
    weights = normalizeWeights(weights)
    return weightedRoll(weights)
end

function Board:populate(firstX, firstY)
    local safeMap = {}
    safeMap[firstY .. ":" .. firstX] = true
    for _, pos in ipairs(self:neighbors(firstX, firstY)) do
        safeMap[pos[2] .. ":" .. pos[1]] = true
    end

    for y = 1, self.height do
        for x = 1, self.width do
            local cell = self.cells[y][x]
            local isSafe = safeMap[y .. ":" .. x] == true
            cell.kind = self:rollKind(not isSafe)
            cell.state = "hidden"
            cell.trapAdj = 0
            cell.gemAdj = 0
            cell.gemCounts = newGemCountMap()
            cell.flagOrder = 0
        end
    end

    for y = 1, self.height do
        for x = 1, self.width do
            local cell = self.cells[y][x]
            local traps = 0
            local gems = 0
            local gemCounts = newGemCountMap()
            for _, pos in ipairs(self:neighbors(x, y)) do
                local other = self.cells[pos[2]][pos[1]]
                if other.kind == "trap" then
                    traps = traps + 1
                elseif GEM_KINDS[other.kind] then
                    gems = gems + 1
                    gemCounts[other.kind] = gemCounts[other.kind] + 1
                end
            end
            cell.trapAdj = traps
            cell.gemAdj = gems
            cell.gemCounts = gemCounts
        end
    end

    self.initialized = true
end

function Board:floodReveal(x, y)
    local revealed = 0
    local queue = { { x, y } }
    local head = 1

    while head <= #queue do
        local node = queue[head]
        head = head + 1
        local cx = node[1]
        local cy = node[2]
        local cell = self:getCell(cx, cy)
        if cell and cell.state == "hidden" and cell.kind == "empty" then
            cell.state = "revealed"
            revealed = revealed + 1
            if cell.trapAdj == 0 then
                for _, pos in ipairs(self:neighbors(cx, cy)) do
                    local nx = pos[1]
                    local ny = pos[2]
                    local nextCell = self:getCell(nx, ny)
                    if nextCell and nextCell.state == "hidden" and nextCell.kind == "empty" then
                        table.insert(queue, { nx, ny })
                    end
                end
            end
        end
    end

    return revealed
end

function Board:reveal(x, y)
    if not self:inBounds(x, y) then
        return { ok = false, reason = "out_of_bounds" }
    end
    if not self.initialized then
        self:populate(x, y)
    end

    local cell = self.cells[y][x]
    if cell.state == "flagged" then
        return { ok = false, reason = "flagged" }
    end
    if cell.state ~= "hidden" then
        return { ok = false, reason = "already_open" }
    end

    if cell.kind == "trap" then
        cell.state = "revealed"
        return { ok = true, trap = true, revealed = 1 }
    end

    if GEM_KINDS[cell.kind] then
        -- Direct click reveals gem tile, but chain-reveal never opens gems.
        cell.state = "revealed"
        return { ok = true, trap = false, revealed = 1, gem = cell.kind }
    end

    local count = self:floodReveal(x, y)
    return { ok = true, trap = false, revealed = count }
end

function Board:toggleFlag(x, y)
    if not self:inBounds(x, y) then
        return false
    end
    local cell = self.cells[y][x]
    if cell.state == "revealed" or cell.state == "mined" then
        return false
    end
    if cell.state == "hidden" then
        self.flagCounter = self.flagCounter + 1
        cell.state = "flagged"
        cell.flagOrder = self.flagCounter
        return true
    end
    if cell.state == "flagged" then
        cell.state = "hidden"
        cell.flagOrder = 0
        return true
    end
    return false
end

function Board:getFlaggedCellsOrdered()
    local flagged = {}
    for y = 1, self.height do
        for x = 1, self.width do
            local cell = self.cells[y][x]
            if cell.state == "flagged" then
                table.insert(flagged, {
                    x = x,
                    y = y,
                    order = cell.flagOrder
                })
            end
        end
    end
    table.sort(flagged, function(a, b)
        return a.order < b.order
    end)
    return flagged
end

function Board:resolveMining()
    local picks = self:getFlaggedCellsOrdered()
    if #picks == 0 then
        return { ok = false, reason = "no_flags" }
    end

    local result = {
        ok = true,
        trap = false,
        gems = {},
        empties = 0,
        flaggedCount = #picks
    }

    for _, pick in ipairs(picks) do
        local cell = self.cells[pick.y][pick.x]
        if cell.kind == "trap" then
            -- Keep board visually hidden; trap result is handled by game state.
            cell.state = "hidden"
            cell.flagOrder = 0
            result.trap = true
            result.trapCell = { x = pick.x, y = pick.y }
            return result
        elseif cell.kind == "empty" then
            cell.state = "revealed"
            cell.flagOrder = 0
            result.empties = result.empties + 1
        elseif GEM_KINDS[cell.kind] then
            cell.state = "mined"
            cell.flagOrder = 0
            result.gems[#result.gems + 1] = {
                kind = cell.kind,
                x = pick.x,
                y = pick.y
            }
        else
            cell.state = "revealed"
            cell.flagOrder = 0
        end
    end

    return result
end

function Board:countState(state)
    local count = 0
    for y = 1, self.height do
        for x = 1, self.width do
            if self.cells[y][x].state == state then
                count = count + 1
            end
        end
    end
    return count
end

function Board:countRevealedLike()
    local count = 0
    for y = 1, self.height do
        for x = 1, self.width do
            local state = self.cells[y][x].state
            if state == "revealed" or state == "mined" then
                count = count + 1
            end
        end
    end
    return count
end

function Board:totalCells()
    return self.width * self.height
end

return Board
