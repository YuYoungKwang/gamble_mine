local Board = require("board")

local game = {}
local fonts = {}
local ui = {
    board = { x = 40, y = 200, w = 860, h = 560, cell = 24 }
}

local GEM_META = {
    ruby = {
        base = 120,
        color = { 228, 89, 96 },
        volatility = 0.45,
        min = 0.55,
        max = 2.50
    },
    sapphire = {
        base = 100,
        color = { 105, 165, 244 },
        volatility = 0.20,
        min = 0.80,
        max = 1.55
    },
    emerald = {
        base = 115,
        color = { 80, 201, 136 },
        volatility = 0.33,
        min = 0.70,
        max = 2.05
    },
    diamond = {
        base = 190,
        color = { 232, 239, 255 },
        volatility = 0.50,
        min = 0.55,
        max = 2.90
    }
}

local GEM_ORDER = { "ruby", "sapphire", "emerald", "diamond" }

local RELIC_VISUALS = {
    relic_combo = { name = "Combo Metronome", color = { 245, 194, 120 }, glyph = "combo" },
    relic_diamond = { name = "Diamond Drill", color = { 224, 234, 255 }, glyph = "diamond" },
    relic_emerald = { name = "Emerald Wire", color = { 126, 224, 168 }, glyph = "emerald" },
    relic_global = { name = "Lucky Contract", color = { 184, 156, 255 }, glyph = "contract" },
    relic_market = { name = "Market Radar", color = { 147, 205, 255 }, glyph = "radar" },
    relic_penalty = { name = "Soft Gloves", color = { 255, 196, 150 }, glyph = "glove" },
    relic_ruby = { name = "Ruby Compass", color = { 236, 120, 132 }, glyph = "compass" },
    relic_sapphire = { name = "Sapphire Ledger", color = { 136, 184, 255 }, glyph = "ledger" },
    relic_trapshield = { name = "Safety Helmet", color = { 255, 226, 142 }, glyph = "helmet" }
}

local STAGE_CONFIGS = {
    [1] = { width = 8, height = 8, target = 1900, reveals = 30, mines = 8 },
    [2] = { width = 9, height = 9, target = 5600, reveals = 38, mines = 9 },
    [3] = { width = 10, height = 10, target = 11200, reveals = 44, mines = 10 },
    [4] = { width = 11, height = 11, target = 21000, reveals = 50, mines = 11 }
}

local BASE_DECK = {
    trap = 0.24,
    empty = 0.46,
    ruby = 0.13,
    sapphire = 0.09,
    emerald = 0.06,
    diamond = 0.02
}

local FEVER_DEFAULT = {
    threshold = 6,
    maxHits = 3,
    multiplier = 1.8
}

local function patchLoveColorCompatibility()
    local rawSetColor = love.graphics.setColor
    local rawSetBackgroundColor = love.graphics.setBackgroundColor

    local function normalizeRGBA(r, g, b, a)
        if type(r) ~= "number" then
            return r, g, b, a
        end

        local needsRGBNormalize = (r > 1) or ((g or 0) > 1) or ((b or 0) > 1)
        local alpha = a
        if alpha == nil then
            alpha = 1
        end
        if needsRGBNormalize then
            r = r / 255
            g = (g or 0) / 255
            b = (b or 0) / 255
            if alpha > 1 then
                alpha = alpha / 255
            end
        elseif alpha > 1 then
            alpha = alpha / 255
        end
        return r, g, b, alpha
    end

    love.graphics.setColor = function(r, g, b, a)
        if type(r) == "table" then
            local t = r
            r, g, b, a = t[1], t[2], t[3], t[4]
        end
        r, g, b, a = normalizeRGBA(r, g, b, a)
        return rawSetColor(r, g, b, a)
    end

    love.graphics.setBackgroundColor = function(r, g, b, a)
        r, g, b, a = normalizeRGBA(r, g, b, a)
        return rawSetBackgroundColor(r, g, b, a)
    end
end

local function clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function round(value)
    return math.floor(value + 0.5)
end

local function shallowCopy(source)
    local out = {}
    for key, value in pairs(source) do
        out[key] = value
    end
    return out
end

local function normalizeDeck(deck)
    local total = 0
    for _, key in ipairs({ "trap", "empty", "ruby", "sapphire", "emerald", "diamond" }) do
        deck[key] = math.max(0.01, deck[key] or 0.01)
        total = total + deck[key]
    end
    for _, key in ipairs({ "trap", "empty", "ruby", "sapphire", "emerald", "diamond" }) do
        deck[key] = deck[key] / total
    end
end

local function buildSynthSfx(opts)
    local duration = opts.duration or 0.12
    local sampleRate = 44100
    local samples = math.max(1, math.floor(duration * sampleRate))
    local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
    local freqA = opts.freqA or 440
    local freqB = opts.freqB or freqA
    local gain = opts.gain or 0.5
    local waveform = opts.wave or "sine"
    local noise = opts.noise or 0
    local click = opts.click or 0

    for i = 0, samples - 1 do
        local t = i / sampleRate
        local p = t / duration
        local freq = freqA + (freqB - freqA) * p
        local phase = 2 * math.pi * freq * t
        local wave = 0
        if waveform == "square" then
            wave = math.sin(phase) >= 0 and 1 or -1
        elseif waveform == "triangle" then
            wave = (2 / math.pi) * math.asin(math.sin(phase))
        elseif waveform == "saw" then
            local cycle = (t * freq) % 1
            wave = 2 * cycle - 1
        else
            wave = math.sin(phase)
        end

        local env = (1 - p) ^ 2.4
        local s = wave * gain * env
        if noise > 0 then
            local n = (love.math.random() * 2 - 1) * noise * env
            s = s + n
        end
        if click > 0 then
            s = s + math.exp(-t * 60) * click
        end
        s = clamp(s, -1, 1)
        data:setSample(i, s)
    end
    return data
end

local function initAudio()
    game.audio = {
        master = 0.44,
        sfx = {},
        active = {}
    }

    local function add(name, opts)
        game.audio.sfx[name] = {
            data = buildSynthSfx(opts),
            volume = opts.volume or 1
        }
    end

    add("reveal", { wave = "triangle", freqA = 360, freqB = 280, duration = 0.06, gain = 0.22, volume = 0.65 })
    add("reveal_big", { wave = "triangle", freqA = 440, freqB = 300, duration = 0.08, gain = 0.24, volume = 0.7 })
    add("flag", { wave = "square", freqA = 820, freqB = 620, duration = 0.04, gain = 0.18, volume = 0.5 })
    add("step", { wave = "square", freqA = 520, freqB = 360, duration = 0.05, gain = 0.21, volume = 0.78, click = 0.03 })
    add("gem_ping", { wave = "sine", freqA = 640, freqB = 1080, duration = 0.10, gain = 0.22, volume = 0.78 })
    add("mine_hit", { wave = "triangle", freqA = 520, freqB = 760, duration = 0.11, gain = 0.28, volume = 0.85, click = 0.04 })
    add("crit", { wave = "saw", freqA = 900, freqB = 1460, duration = 0.09, gain = 0.25, volume = 0.95, click = 0.05 })
    add("chain", { wave = "triangle", freqA = 480, freqB = 960, duration = 0.14, gain = 0.26, volume = 0.9 })
    add("combo_tick", { wave = "sine", freqA = 640, freqB = 980, duration = 0.08, gain = 0.20, volume = 0.72 })
    add("combo_break", { wave = "saw", freqA = 380, freqB = 180, duration = 0.19, gain = 0.25, volume = 0.85, noise = 0.03 })
    add("trap", { wave = "square", freqA = 180, freqB = 74, duration = 0.20, gain = 0.32, volume = 1.0, noise = 0.06 })
    add("shield", { wave = "triangle", freqA = 300, freqB = 560, duration = 0.12, gain = 0.24, volume = 0.9 })
    add("fever_on", { wave = "sine", freqA = 560, freqB = 1220, duration = 0.24, gain = 0.26, volume = 0.9 })
    add("fever_off", { wave = "triangle", freqA = 620, freqB = 380, duration = 0.14, gain = 0.22, volume = 0.72 })
    add("stage_clear", { wave = "triangle", freqA = 480, freqB = 1040, duration = 0.28, gain = 0.25, volume = 0.92 })
    add("shop_buy", { wave = "sine", freqA = 700, freqB = 980, duration = 0.07, gain = 0.20, volume = 0.68 })
    add("shop_reroll", { wave = "triangle", freqA = 300, freqB = 820, duration = 0.11, gain = 0.22, volume = 0.7 })
end

local function playSfx(name, pitch, volumeMult)
    if not game.audio or not game.audio.sfx then
        return
    end
    local item = game.audio.sfx[name]
    if not item then
        return
    end
    local src = love.audio.newSource(item.data, "static")
    src:setPitch(pitch or 1)
    src:setVolume((item.volume or 1) * (game.audio.master or 1) * (volumeMult or 1))
    src:play()
    game.audio.active[#game.audio.active + 1] = src
end

local function resetComboFx()
    game.comboFx = {
        display = 0,
        target = 0,
        pop = 0,
        hold = 0,
        breakTime = 0,
        breakValue = 0,
        critBlink = 0,
        scorePulse = 0
    }
end

local function pushComboFx(combo, wasCrit)
    local fx = game.comboFx
    if not fx then
        return
    end
    fx.target = combo
    if fx.display < combo - 0.4 then
        fx.display = combo - 0.4
    end
    fx.pop = 0.34
    fx.hold = 0.95
    if wasCrit then
        fx.critBlink = 0.22
    end
    playSfx("combo_tick", 1 + combo * 0.015 + (wasCrit and 0.05 or 0), wasCrit and 1.0 or 0.82)
end

local function breakComboFx(previousCombo)
    local fx = game.comboFx
    if not fx or previousCombo < 3 then
        return
    end
    fx.target = 0
    fx.display = 0
    fx.pop = 0
    fx.hold = 0
    fx.breakTime = 0.56
    fx.breakValue = previousCombo
    playSfx("combo_break", 1 + math.min(previousCombo, 10) * 0.01)
end

local function resetComboState()
    local prev = game.combo or 0
    game.combo = 0
    breakComboFx(prev)
end

local function resetFeedbackState()
    game.toasts = {}
    game.particles = {}
    game.floatTexts = {}
    game.shake = { time = 0, maxTime = 0, power = 0, x = 0, y = 0 }
    game.flash = { r = 255, g = 255, b = 255, a = 0, fade = 2.6 }
    resetComboFx()
end

local function addMessage(text, color, ttl)
    color = color or { 220, 226, 240 }
    ttl = ttl or 2.8
    game.toasts[#game.toasts + 1] = {
        text = text,
        color = color,
        life = ttl,
        maxLife = ttl,
        drift = 0
    }
    if #game.toasts > 6 then
        table.remove(game.toasts, 1)
    end
end

local function triggerShake(power, duration)
    if not game.shake then
        return
    end
    duration = duration or 0.22
    power = power or 6
    if duration > game.shake.maxTime then
        game.shake.maxTime = duration
    end
    game.shake.time = math.max(game.shake.time, duration)
    game.shake.power = math.max(game.shake.power, power)
end

local function triggerFlash(r, g, b, alpha, fade)
    if not game.flash then
        return
    end
    game.flash.r = r or 255
    game.flash.g = g or 255
    game.flash.b = b or 255
    game.flash.a = math.max(game.flash.a, alpha or 0.18)
    game.flash.fade = fade or 2.8
end

local function boardCellCenter(cellX, cellY)
    local cell = ui.board.cell
    local px = ui.board.x + (cellX - 0.5) * cell
    local py = ui.board.y + (cellY - 0.5) * cell
    return px, py
end

local function spawnBurst(x, y, color, amount, speed)
    amount = amount or 9
    speed = speed or 120
    color = color or { 240, 240, 255 }
    for _ = 1, amount do
        local angle = love.math.random() * math.pi * 2
        local vel = speed * (0.45 + love.math.random() * 0.9)
        game.particles[#game.particles + 1] = {
            x = x,
            y = y,
            vx = math.cos(angle) * vel,
            vy = math.sin(angle) * vel - 20,
            size = 2 + love.math.random() * 3,
            life = 0.22 + love.math.random() * 0.38,
            maxLife = 0.22 + love.math.random() * 0.38,
            color = { color[1], color[2], color[3] }
        }
    end
end

local function spawnFloatText(text, x, y, color, scale)
    game.floatTexts[#game.floatTexts + 1] = {
        text = text,
        x = x,
        y = y,
        vy = -32,
        life = 0.72,
        maxLife = 0.72,
        color = color or { 240, 244, 255 },
        scale = scale or 1.0
    }
end

local function comboMultiplier(combo)
    local growth = 0.45 + (game.relicStats.comboGrowth or 0)
    return clamp(1 + (combo - 1) * growth, 1.0, 4.5)
end

local function riskMultiplier()
    local ratio = 0
    if game.board then
        ratio = game.board:countRevealedLike() / game.board:totalCells()
    end
    local base = 1 + (1 - clamp(ratio, 0, 1)) * 1.30
    return clamp(base + (game.pendingStage.riskBonus or 0), 1.0, 2.6)
end

local function criticalChanceFromRisk(riskMult)
    if riskMult < 1.85 then
        return 0
    end
    return clamp((riskMult - 1.85) * 0.55, 0, 0.32)
end

local function currentFeverMultiplier()
    if game.fever and game.fever.activeHits > 0 then
        return game.fever.multiplier
    end
    return 1.0
end

local function registerGemForFever(gemKind)
    if not game.fever then
        return
    end

    if game.fever.activeHits > 0 then
        game.fever.activeHits = game.fever.activeHits - 1
        if game.fever.activeHits <= 0 then
            game.fever.activeHits = 0
            addMessage("FEVER ended.", { 245, 209, 132 })
            triggerFlash(255, 173, 97, 0.06, 3.0)
            playSfx("fever_off")
        end
        return
    end

    local chargeGain = gemKind == "diamond" and 2 or 1
    game.fever.charge = game.fever.charge + chargeGain
    if game.fever.charge >= game.fever.threshold then
        game.fever.charge = 0
        game.fever.activeHits = game.fever.maxHits
        addMessage(
            string.format("FEVER ON! Next %d gems x%.1f", game.fever.maxHits, game.fever.multiplier),
            { 255, 221, 122 }
        )
        triggerShake(8, 0.18)
        triggerFlash(255, 203, 105, 0.16, 2.8)
        spawnFloatText("FEVER!", ui.board.x + ui.board.w * 0.5, ui.board.y + 34, { 255, 229, 138 }, 1.3)
        playSfx("fever_on")
    end
end

local function relicMultiplier(gem)
    local mult = game.relicStats.globalScore
    mult = mult * (1 + (game.relicStats.gemBonus[gem] or 0))
    mult = mult * (game.pendingStage.scoreMult or 1.0)
    return mult
end

local function marketMultiplier(gem)
    local market = game.market[gem] or 1.0
    local bonus = 1 + (game.relicStats.marketBonus or 0)
    return market * bonus
end

local function rollMarket(stage)
    local market = {}
    local stageScale = 1 + (stage - 1) * 0.08
    for gem, meta in pairs(GEM_META) do
        local swing = (love.math.random() * 2 - 1) * meta.volatility * stageScale
        local mult = 1 + swing
        if love.math.random() < meta.volatility * 0.25 then
            mult = mult + love.math.random() * meta.volatility * 1.7
        end
        market[gem] = clamp(mult, meta.min, meta.max)
    end
    if game.pendingStage.marketBonusGem then
        local gem = game.pendingStage.marketBonusGem
        market[gem] = clamp((market[gem] or 1.0) + 0.45, 0.5, 3.2)
        game.pendingStage.marketBonusGem = nil
    end
    return market
end

local function updateBoardLayout()
    local areaX, areaY, areaW, areaH = 46, 206, 980, 548
    local cell = math.floor(math.min(areaW / game.board.width, areaH / game.board.height))
    cell = clamp(cell, 18, 50)
    local boardW = cell * game.board.width
    local boardH = cell * game.board.height
    ui.board.x = areaX + math.floor((areaW - boardW) / 2)
    ui.board.y = areaY + math.floor((areaH - boardH) / 2)
    ui.board.w = boardW
    ui.board.h = boardH
    ui.board.cell = cell
end

local function getStageConfig(stage)
    return STAGE_CONFIGS[stage] or STAGE_CONFIGS[#STAGE_CONFIGS]
end

local function beginStage(stage)
    game.stage = stage
    game.stageScore = 0
    game.combo = 0
    game.maxCombo = 0
    game.mode = "play"
    game.pendingStage.scoreMult = game.pendingStage.scoreMult or 1.0
    game.pendingStage.riskBonus = game.pendingStage.riskBonus or 0
    game.trapShieldLeft = (game.relicStats.trapShieldPerStage or 0) + (game.pendingStage.extraTrapShield or 0)
    game.pendingStage.extraTrapShield = 0
    game.lastComboReward = 0
    game.fever.charge = 0
    game.fever.activeHits = 0
    game.mineSequence = nil
    game.stageClearData = nil
    game.defeatDelay = nil
    game.defeatReason = nil
    resetComboFx()

    local cfg = getStageConfig(stage)
    game.targetScore = cfg.target
    game.revealsLeft = cfg.reveals
    game.minesLeft = cfg.mines
    game.board = Board.new(cfg.width, cfg.height, game.deck)
    game.market = rollMarket(stage)
    updateBoardLayout()

    addMessage(string.format("Stage %d start - Target %d", game.stage, game.targetScore), { 179, 208, 255 })
    addMessage("Hint: left number is adjacent gems, right number is adjacent traps.", { 194, 224, 255 })
    triggerFlash(126, 178, 255, 0.08, 3.6)
    playSfx("reveal_big", 1.08, 0.9)
end

local function startRun()
    game.mode = "play"
    game.stage = 1
    game.maxStage = 4
    game.targetScore = 0
    game.stageScore = 0
    game.totalScore = 0
    game.coins = 120
    game.combo = 0
    game.maxCombo = 0
    game.revealsLeft = 0
    game.minesLeft = 0
    resetFeedbackState()
    game.market = {}
    game.deck = shallowCopy(BASE_DECK)
    normalizeDeck(game.deck)
    game.shopInventory = {}
    game.shopRerollCount = 0
    game.shopRerollCost = 30
    game.relicInventory = {}
    game.nextStage = 2
    game.trapShieldLeft = 0
    game.mineSequence = nil
    game.stageClearData = nil
    game.defeatDelay = nil
    game.defeatReason = nil
    game.relicStats = {
        globalScore = 1.0,
        gemBonus = {
            ruby = 0,
            sapphire = 0,
            emerald = 0,
            diamond = 0
        },
        comboGrowth = 0,
        emptyPenaltyReduction = 0,
        trapShieldPerStage = 0,
        marketBonus = 0
    }
    game.pendingStage = {
        scoreMult = 1.0,
        riskBonus = 0,
        marketBonusGem = nil,
        extraTrapShield = 0
    }
    game.fever = {
        threshold = FEVER_DEFAULT.threshold,
        maxHits = FEVER_DEFAULT.maxHits,
        multiplier = FEVER_DEFAULT.multiplier,
        charge = 0,
        activeHits = 0
    }
    game.lastComboReward = 0
    beginStage(1)
end

local function deckPercentText()
    return string.format(
        "Deck Trap %.0f%% | Empty %.0f%% | R %.0f%% S %.0f%% E %.0f%% D %.0f%%",
        game.deck.trap * 100,
        game.deck.empty * 100,
        game.deck.ruby * 100,
        game.deck.sapphire * 100,
        game.deck.emerald * 100,
        game.deck.diamond * 100
    )
end

local function marketLineText()
    return string.format(
        "Market R x%.2f  S x%.2f  E x%.2f  D x%.2f",
        game.market.ruby or 1,
        game.market.sapphire or 1,
        game.market.emerald or 1,
        game.market.diamond or 1
    )
end

local function resolveStageClear()
    local over = math.max(0, game.stageScore - game.targetScore)
    local reward = 70 + game.stage * 30 + math.floor(over / 280) + game.maxCombo * 4
    game.coins = game.coins + reward
    game.totalScore = game.totalScore + game.stageScore

    addMessage(string.format("Stage clear! +%d coins", reward), { 166, 239, 173 })
    triggerShake(8, 0.2)
    triggerFlash(110, 238, 154, 0.14, 3.4)
    spawnFloatText("STAGE CLEAR!", ui.board.x + ui.board.w * 0.5, ui.board.y + 16, { 178, 244, 190 }, 1.2)
    playSfx("stage_clear")

    if game.stage >= game.maxStage then
        game.mode = "victory"
        return
    end

    game.mode = "stage_clear"
    game.nextStage = game.stage + 1
    game.shopRerollCount = 0
    game.shopRerollCost = 30
    game.stageClearData = {
        wait = 0.75,
        canConfirm = false,
        reward = reward
    }
end

local function confirmStageClear()
    if game.mode ~= "stage_clear" then
        return
    end
    local data = game.stageClearData
    if not data or not data.canConfirm then
        return
    end
    game.mode = "shop"
    game.stageClearData = nil
    playSfx("shop_buy", 1.08, 0.72)
end

local function failRun(reason)
    if game.mode == "gameover" or game.mode == "victory" then
        return
    end
    game.mode = "defeat_delay"
    game.defeatDelay = 0.85
    game.defeatReason = reason
    addMessage(reason, { 255, 130, 130 })
    triggerShake(16, 0.45)
    triggerFlash(255, 86, 86, 0.22, 2.5)
    playSfx("trap", 0.85)
end

local function applyDeckDelta(delta)
    for key, value in pairs(delta) do
        game.deck[key] = (game.deck[key] or 0) + value
    end
    normalizeDeck(game.deck)
end

local function randomGemKey()
    local arr = { "ruby", "sapphire", "emerald", "diamond" }
    return arr[love.math.random(1, #arr)]
end

local function makeShopPool()
    local pool = {}
    local function push(item)
        pool[#pool + 1] = item
    end

    push({
        id = "relic_ruby",
        title = "Relic: Ruby Compass",
        desc = "Ruby score +35% permanently.",
        cost = 95,
        apply = function()
            game.relicStats.gemBonus.ruby = game.relicStats.gemBonus.ruby + 0.35
        end
    })

    push({
        id = "relic_sapphire",
        title = "Relic: Sapphire Ledger",
        desc = "Sapphire score +25% permanently.",
        cost = 85,
        apply = function()
            game.relicStats.gemBonus.sapphire = game.relicStats.gemBonus.sapphire + 0.25
        end
    })

    push({
        id = "relic_emerald",
        title = "Relic: Emerald Wire",
        desc = "Emerald score +30% permanently.",
        cost = 90,
        apply = function()
            game.relicStats.gemBonus.emerald = game.relicStats.gemBonus.emerald + 0.30
        end
    })

    push({
        id = "relic_diamond",
        title = "Relic: Diamond Drill",
        desc = "Diamond score +45% permanently.",
        cost = 120,
        apply = function()
            game.relicStats.gemBonus.diamond = game.relicStats.gemBonus.diamond + 0.45
        end
    })

    push({
        id = "relic_combo",
        title = "Relic: Combo Metronome",
        desc = "Combo growth +0.15.",
        cost = 110,
        apply = function()
            game.relicStats.comboGrowth = game.relicStats.comboGrowth + 0.15
        end
    })

    push({
        id = "relic_global",
        title = "Relic: Lucky Contract",
        desc = "All score x1.12 permanently.",
        cost = 130,
        apply = function()
            game.relicStats.globalScore = game.relicStats.globalScore * 1.12
        end
    })

    push({
        id = "relic_trapshield",
        title = "Relic: Safety Helmet",
        desc = "Gain +1 trap shield every stage.",
        cost = 105,
        apply = function()
            game.relicStats.trapShieldPerStage = game.relicStats.trapShieldPerStage + 1
        end
    })

    push({
        id = "relic_penalty",
        title = "Relic: Soft Gloves",
        desc = "Empty mining penalty -35%.",
        cost = 78,
        apply = function()
            game.relicStats.emptyPenaltyReduction = clamp(game.relicStats.emptyPenaltyReduction + 0.35, 0, 0.9)
        end
    })

    push({
        id = "relic_market",
        title = "Relic: Market Radar",
        desc = "Market multiplier +12% permanently.",
        cost = 108,
        apply = function()
            game.relicStats.marketBonus = game.relicStats.marketBonus + 0.12
        end
    })

    push({
        id = "deck_safe",
        title = "Deck Tune: Safe Digging",
        desc = "Trap -5%, Empty +2%, Sapphire +3%.",
        cost = 85,
        apply = function()
            applyDeckDelta({
                trap = -0.05,
                empty = 0.02,
                sapphire = 0.03
            })
        end
    })

    push({
        id = "deck_ruby",
        title = "Deck Tune: Ruby Focus",
        desc = "Ruby +5%, Trap -2%, Empty -3%.",
        cost = 90,
        apply = function()
            applyDeckDelta({
                ruby = 0.05,
                trap = -0.02,
                empty = -0.03
            })
        end
    })

    push({
        id = "deck_emerald",
        title = "Deck Tune: Emerald Chain",
        desc = "Emerald +5%, Empty -3%, Ruby -2%.",
        cost = 86,
        apply = function()
            applyDeckDelta({
                emerald = 0.05,
                empty = -0.03,
                ruby = -0.02
            })
        end
    })

    push({
        id = "deck_highroller",
        title = "Deck Tune: High Roller",
        desc = "Diamond +3%, Trap +2%, Empty -5%.",
        cost = 70,
        apply = function()
            applyDeckDelta({
                diamond = 0.03,
                trap = 0.02,
                empty = -0.05
            })
        end
    })

    push({
        id = "card_oracle",
        title = "Fortune Card: Oracle",
        desc = "Random gem market +0.45 next stage.",
        cost = 72,
        apply = function()
            game.pendingStage.marketBonusGem = randomGemKey()
        end
    })

    push({
        id = "card_insurance",
        title = "Fortune Card: Insurance",
        desc = "Next stage trap shield +1.",
        cost = 66,
        apply = function()
            game.pendingStage.extraTrapShield = (game.pendingStage.extraTrapShield or 0) + 1
        end
    })

    push({
        id = "card_adrenaline",
        title = "Contract Card: Adrenaline",
        desc = "Next stage risk bonus +0.20.",
        cost = 76,
        apply = function()
            game.pendingStage.riskBonus = (game.pendingStage.riskBonus or 0) + 0.20
        end
    })

    push({
        id = "card_doubleup",
        title = "Contract Card: Double Up",
        desc = "Next stage score x1.18.",
        cost = 98,
        apply = function()
            game.pendingStage.scoreMult = (game.pendingStage.scoreMult or 1.0) * 1.18
        end
    })

    return pool
end

local function refreshShopInventory()
    local pool = makeShopPool()
    local picks = {}
    local count = math.min(6, #pool)
    for _ = 1, count do
        local idx = love.math.random(1, #pool)
        picks[#picks + 1] = pool[idx]
        table.remove(pool, idx)
    end
    game.shopInventory = picks
    game.shopRerollCost = 30 + game.shopRerollCount * 20
end

local function buyShopItem(index)
    local item = game.shopInventory[index]
    if not item then
        return
    end
    if game.coins < item.cost then
        addMessage("Not enough coins.", { 255, 144, 144 })
        return
    end
    game.coins = game.coins - item.cost
    item.apply()
    if type(item.id) == "string" and string.sub(item.id, 1, 6) == "relic_" then
        game.relicInventory[item.id] = (game.relicInventory[item.id] or 0) + 1
    end
    addMessage("Bought: " .. item.title, { 170, 236, 171 })
    playSfx("shop_buy", 1 + love.math.random() * 0.06)
    table.remove(game.shopInventory, index)
end

local function rerollShop()
    if game.coins < game.shopRerollCost then
        addMessage("Not enough coins to reroll.", { 255, 144, 144 })
        return
    end
    game.coins = game.coins - game.shopRerollCost
    game.shopRerollCount = game.shopRerollCount + 1
    refreshShopInventory()
    addMessage("Shop rerolled.", { 201, 211, 255 })
    playSfx("shop_reroll")
end

local function continueAfterShop()
    game.pendingStage.scoreMult = clamp(game.pendingStage.scoreMult, 1.0, 2.5)
    game.pendingStage.riskBonus = clamp(game.pendingStage.riskBonus, 0, 0.8)
    beginStage(game.nextStage)
    refreshShopInventory()
end

local function stageFailureByLimit()
    if game.stageScore >= game.targetScore then
        return false
    end
    if game.minesLeft <= 0 then
        failRun("No mining attempts left before target score.")
        return true
    end
    return false
end

local function processMinedGemStep(seq, kind, x, y)
    seq.minedAnyGem = true
    seq.kindCounts[kind] = (seq.kindCounts[kind] or 0) + 1
    game.combo = game.combo + 1
    game.maxCombo = math.max(game.maxCombo, game.combo)

    local base = GEM_META[kind].base
    local comboMult = comboMultiplier(game.combo)
    local riskMult = riskMultiplier()
    local relicMult = relicMultiplier(kind)
    local marketMult = marketMultiplier(kind)
    local feverMult = currentFeverMultiplier()
    local critChance = criticalChanceFromRisk(riskMult)
    local critMult = 1.0
    local wasCrit = false
    if critChance > 0 and love.math.random() < critChance then
        critMult = 2.0
        wasCrit = true
    end

    local gain = round(base * comboMult * riskMult * relicMult * marketMult * feverMult * critMult)
    game.stageScore = game.stageScore + gain

    local fxX, fxY = boardCellCenter(x, y)
    local gemColor = GEM_META[kind].color
    spawnBurst(fxX, fxY, gemColor, wasCrit and 16 or 11, wasCrit and 195 or 145)
    spawnFloatText("+" .. gain, fxX, fxY - 8, wasCrit and { 255, 224, 124 } or { 205, 236, 255 }, wasCrit and 1.18 or 1.0)
    triggerShake(wasCrit and 9 or 5, wasCrit and 0.17 or 0.12)
    pushComboFx(game.combo, wasCrit)
    playSfx("mine_hit", 1 + game.combo * 0.02 + (wasCrit and 0.08 or 0), wasCrit and 1.06 or 0.95)
    if wasCrit then
        triggerFlash(255, 216, 120, 0.12, 3.2)
        playSfx("crit", 1 + game.combo * 0.01, 1.0)
    end

    addMessage(
        string.format(
            "%s +%d (C x%.2f R x%.2f F x%.2f)%s",
            kind,
            gain,
            comboMult,
            riskMult,
            feverMult,
            wasCrit and " CRIT!" or ""
        ),
        { 184, 240, 196 }
    )

    registerGemForFever(kind)

    if game.combo >= 4 and game.combo % 4 == 0 and game.combo ~= game.lastComboReward then
        local coinReward = 6 + game.stage * 2
        game.coins = game.coins + coinReward
        game.lastComboReward = game.combo
        addMessage(string.format("Hot streak combo %d! +%d coins", game.combo, coinReward), { 255, 223, 151 })
    end
end

local function applyMineSequenceSummary(seq)
    for _, kind in ipairs(GEM_ORDER) do
        local count = seq.kindCounts[kind] or 0
        if count >= 2 then
            local chainBase = GEM_META[kind].base
            local chainBonus = round(chainBase * (count - 1) * 1.15 * marketMultiplier(kind))
            if currentFeverMultiplier() > 1 then
                chainBonus = round(chainBonus * 1.2)
            end
            game.stageScore = game.stageScore + chainBonus
            local centerX = ui.board.x + ui.board.w * 0.5
            local centerY = ui.board.y + ui.board.h * 0.34
            spawnFloatText(string.format("%s CHAIN +%d", string.upper(string.sub(kind, 1, 1)), chainBonus), centerX, centerY, { 255, 221, 140 }, 1.1)
            triggerShake(10, 0.2)
            triggerFlash(255, 219, 128, 0.12, 3.0)
            playSfx("chain", 1 + count * 0.03)
            addMessage(string.format("%s chain x%d bonus +%d", kind, count, chainBonus), { 255, 221, 140 })

            if count >= 3 then
                game.minesLeft = game.minesLeft + 1
                addMessage("Mega chain reward: +1 mining attempt", { 244, 236, 164 })
            end
        end
    end

    if seq.empties > 0 then
        local penaltyBase = 70 * seq.empties
        local penalty = round(penaltyBase * (1 - game.relicStats.emptyPenaltyReduction))
        game.stageScore = math.max(0, game.stageScore - penalty)
        resetComboState()
        game.fever.charge = math.max(0, game.fever.charge - seq.empties)
        local centerX = ui.board.x + ui.board.w * 0.5
        local centerY = ui.board.y + ui.board.h * 0.52
        spawnFloatText("-" .. penalty, centerX, centerY, { 255, 178, 132 }, 1.06)
        triggerShake(6, 0.12)
        addMessage(string.format("Empty mine x%d. Score -%d.", seq.empties, penalty), { 255, 196, 153 })
    end

    if not seq.minedAnyGem and seq.empties == 0 then
        resetComboState()
    end

    if game.stageScore >= game.targetScore then
        resolveStageClear()
        return
    end

    stageFailureByLimit()
end

local function processMineSequenceStep(seq, pick)
    local cell = game.board:getCell(pick.x, pick.y)
    if not cell or cell.state ~= "flagged" then
        return true
    end

    seq.focusX = pick.x
    seq.focusY = pick.y
    seq.pulse = 1

    local fxX, fxY = boardCellCenter(pick.x, pick.y)
    playSfx("step", 1 + math.min(seq.index, 12) * 0.02, 0.92)

    if cell.kind == "trap" then
        cell.state = "hidden"
        cell.flagOrder = 0
        spawnBurst(fxX, fxY, { 255, 96, 96 }, 18, 185)
        if game.trapShieldLeft > 0 then
            game.trapShieldLeft = game.trapShieldLeft - 1
            resetComboState()
            game.stageScore = math.max(0, game.stageScore - 120)
            addMessage("Trap blocked by shield! Score -120.", { 252, 215, 143 })
            spawnFloatText("-120", fxX, fxY - 10, { 255, 192, 128 }, 1.15)
            triggerShake(12, 0.28)
            triggerFlash(255, 158, 72, 0.18, 3.0)
            playSfx("shield")
            return false
        end

        triggerShake(20, 0.48)
        triggerFlash(255, 76, 76, 0.26, 2.2)
        playSfx("trap")
        seq.failed = true
        failRun("Trap mined. Run collapsed.")
        return false
    end

    if cell.kind == "empty" then
        cell.state = "revealed"
        cell.flagOrder = 0
        seq.empties = seq.empties + 1
        spawnBurst(fxX, fxY, { 190, 202, 232 }, 6, 88)
        return true
    end

    if GEM_META[cell.kind] then
        cell.state = "mined"
        cell.flagOrder = 0
        processMinedGemStep(seq, cell.kind, pick.x, pick.y)
        return true
    end

    cell.state = "revealed"
    cell.flagOrder = 0
    return true
end

local function updateMineSequence(dt)
    local seq = game.mineSequence
    if not seq or not seq.active then
        return
    end

    seq.timer = seq.timer - dt
    seq.pulse = math.max(0, (seq.pulse or 0) - dt * 4.4)

    while seq.active and seq.timer <= 0 do
        seq.timer = seq.timer + seq.interval
        seq.index = seq.index + 1
        local pick = seq.picks[seq.index]
        if not pick then
            seq.active = false
            game.mineSequence = nil
            applyMineSequenceSummary(seq)
            return
        end

        if not processMineSequenceStep(seq, pick) then
            seq.active = false
            game.mineSequence = nil
            if not seq.failed then
                applyMineSequenceSummary(seq)
            end
            return
        end
    end
end

local function resolveMineAction()
    if game.mode ~= "play" then
        return
    end
    if game.mineSequence and game.mineSequence.active then
        return
    end
    if game.minesLeft <= 0 then
        addMessage("No mining attempts left.", { 255, 138, 138 })
        playSfx("trap", 0.95, 0.45)
        return
    end

    local picks = game.board:getFlaggedCellsOrdered()
    if #picks == 0 then
        addMessage("Flag cells first, then press Space.", { 188, 195, 213 })
        playSfx("flag", 0.9, 0.6)
        return
    end

    game.minesLeft = game.minesLeft - 1
    game.mineSequence = {
        active = true,
        picks = picks,
        index = 0,
        timer = 0,
        interval = 0.09,
        pulse = 0,
        focusX = nil,
        focusY = nil,
        kindCounts = {},
        empties = 0,
        minedAnyGem = false,
        failed = false
    }
    addMessage(string.format("Mining sequence x%d", #picks), { 238, 222, 166 }, 1.4)
end

local function boardCellAtScreen(x, y)
    local bx, by, cell = ui.board.x, ui.board.y, ui.board.cell
    if x < bx or y < by or x >= bx + ui.board.w or y >= by + ui.board.h then
        return nil, nil
    end
    local cx = math.floor((x - bx) / cell) + 1
    local cy = math.floor((y - by) / cell) + 1
    return cx, cy
end

local function revealAt(cx, cy)
    if game.mode ~= "play" then
        return
    end
    if game.mineSequence and game.mineSequence.active then
        return
    end
    if game.revealsLeft <= 0 then
        addMessage("No reveals left.", { 255, 138, 138 })
        playSfx("trap", 1.0, 0.42)
        return
    end
    local result = game.board:reveal(cx, cy)
    if not result.ok then
        return
    end
    game.revealsLeft = game.revealsLeft - 1
    if result.trap then
        game.stageScore = math.max(0, game.stageScore - 220)
        resetComboState()
        local fxX, fxY = boardCellCenter(cx, cy)
        spawnBurst(fxX, fxY, { 255, 98, 98 }, 14, 172)
        spawnFloatText("-220", fxX, fxY - 8, { 255, 171, 141 }, 1.08)
        triggerShake(10, 0.18)
        triggerFlash(255, 88, 88, 0.14, 2.8)
        playSfx("trap", 1.1, 0.9)
        addMessage("Trap triggered on reveal. Score -220.", { 255, 164, 164 })
    elseif result.gem then
        local fxX, fxY = boardCellCenter(cx, cy)
        spawnBurst(fxX, fxY, GEM_META[result.gem].color, 8, 126)
        triggerShake(4, 0.10)
        playSfx("gem_ping", 1 + love.math.random() * 0.08, 0.95)
        addMessage(string.format("%s discovered by reveal.", result.gem), { 188, 224, 255 })
    else
        if result.revealed >= 5 then
            local fxX, fxY = boardCellCenter(cx, cy)
            triggerShake(4, 0.08)
            spawnFloatText("Open +" .. result.revealed, fxX, fxY - 8, { 190, 215, 255 }, 0.95)
            playSfx("reveal_big", 1 + math.min(result.revealed, 12) * 0.01)
        else
            playSfx("reveal", 1 + love.math.random() * 0.06)
        end
        addMessage(string.format("Revealed %d tile(s).", result.revealed), { 185, 199, 228 })
    end
    stageFailureByLimit()
end

local function flagAt(cx, cy)
    if game.mode ~= "play" then
        return
    end
    if game.mineSequence and game.mineSequence.active then
        return
    end
    if game.board:toggleFlag(cx, cy) then
        addMessage("Flag updated.", { 177, 188, 214 })
        playSfx("flag", 1 + love.math.random() * 0.05, 0.8)
    end
end

local function drawGemIcon(kind, x, y, size, alpha)
    local meta = GEM_META[kind]
    if not meta then
        return
    end
    local c = meta.color
    local half = size * 0.5
    local a = alpha or 1
    local outline = { 25, 28, 36, a }
    local bright = { math.min(c[1] + 36, 255), math.min(c[2] + 36, 255), math.min(c[3] + 36, 255), a }
    local dark = { math.max(c[1] - 46, 0), math.max(c[2] - 46, 0), math.max(c[3] - 46, 0), a }

    if kind == "ruby" then
        love.graphics.setColor(c[1], c[2], c[3], a)
        love.graphics.polygon("fill", x, y - half, x + half, y, x, y + half, x - half, y)
        love.graphics.setColor(bright)
        love.graphics.polygon("fill", x, y - half, x + half * 0.4, y - half * 0.1, x, y)
        love.graphics.setColor(outline)
        love.graphics.polygon("line", x, y - half, x + half, y, x, y + half, x - half, y)
    elseif kind == "sapphire" then
        love.graphics.setColor(c[1], c[2], c[3], a)
        love.graphics.rectangle("fill", x - half, y - half, size, size, 2, 2)
        love.graphics.setColor(bright)
        love.graphics.rectangle("fill", x - half + 1, y - half + 1, size * 0.55, size * 0.28)
        love.graphics.setColor(dark)
        love.graphics.rectangle("fill", x - half + size * 0.42, y - half + size * 0.52, size * 0.55, size * 0.30)
        love.graphics.setColor(outline)
        love.graphics.rectangle("line", x - half, y - half, size, size, 2, 2)
    elseif kind == "emerald" then
        love.graphics.setColor(c[1], c[2], c[3], a)
        love.graphics.polygon(
            "fill",
            x - half * 0.9,
            y,
            x - half * 0.35,
            y - half,
            x + half * 0.35,
            y - half,
            x + half * 0.9,
            y,
            x + half * 0.35,
            y + half,
            x - half * 0.35,
            y + half
        )
        love.graphics.setColor(bright)
        love.graphics.polygon("fill", x - half * 0.35, y - half * 0.2, x + half * 0.1, y - half * 0.5, x, y)
        love.graphics.setColor(outline)
        love.graphics.polygon(
            "line",
            x - half * 0.9,
            y,
            x - half * 0.35,
            y - half,
            x + half * 0.35,
            y - half,
            x + half * 0.9,
            y,
            x + half * 0.35,
            y + half,
            x - half * 0.35,
            y + half
        )
    else
        love.graphics.setColor(c[1], c[2], c[3], a)
        love.graphics.polygon("fill", x, y - half, x + half * 0.55, y - half * 0.2, x + half, y, x + half * 0.55, y + half * 0.2, x, y + half, x - half * 0.55, y + half * 0.2, x - half, y, x - half * 0.55, y - half * 0.2)
        love.graphics.setColor(bright)
        love.graphics.polygon("fill", x, y - half * 0.65, x + half * 0.25, y, x, y + half * 0.65, x - half * 0.25, y)
        love.graphics.setColor(outline)
        love.graphics.polygon("line", x, y - half, x + half * 0.55, y - half * 0.2, x + half, y, x + half * 0.55, y + half * 0.2, x, y + half, x - half * 0.55, y + half * 0.2, x - half, y, x - half * 0.55, y - half * 0.2)
    end

    if size >= 14 then
        local label = string.sub(kind, 1, 1):upper()
        love.graphics.setFont(fonts.tiny or fonts.small)
        love.graphics.setColor(11, 13, 19, a)
        love.graphics.print(label, x - 3, y - 5)
    end
end

local function drawTrapIcon(x, y, size, alpha)
    local a = alpha or 1
    local radius = size * 0.26
    love.graphics.setColor(243, 102, 98, a)
    love.graphics.circle("fill", x, y, radius)
    love.graphics.setColor(45, 18, 18, a)
    love.graphics.line(x - radius * 0.58, y - radius * 0.58, x + radius * 0.58, y + radius * 0.58)
    love.graphics.line(x + radius * 0.58, y - radius * 0.58, x - radius * 0.58, y + radius * 0.58)
end

local function dominantGemHint(cellData)
    if not cellData.gemCounts then
        return nil, 0
    end
    local bestKind = nil
    local bestCount = 0
    for _, kind in ipairs(GEM_ORDER) do
        local count = cellData.gemCounts[kind] or 0
        if count > bestCount then
            bestKind = kind
            bestCount = count
        end
    end
    return bestKind, bestCount
end

local function drawRelicGlyph(id, x, y, size)
    local visual = RELIC_VISUALS[id] or { color = { 170, 186, 210 }, glyph = "unknown" }
    local c = visual.color
    local cx = x + size * 0.5
    local cy = y + size * 0.5

    love.graphics.setColor(20, 26, 38, 0.95)
    love.graphics.rectangle("fill", x, y, size, size, 8, 8)
    love.graphics.setColor(c[1], c[2], c[3], 0.95)
    love.graphics.rectangle("line", x, y, size, size, 8, 8)

    if visual.glyph == "compass" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.circle("line", cx, cy, size * 0.26)
        love.graphics.line(cx, cy - size * 0.22, cx, cy + size * 0.22)
        love.graphics.line(cx - size * 0.22, cy, cx + size * 0.22, cy)
    elseif visual.glyph == "ledger" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.rectangle("line", x + size * 0.24, y + size * 0.18, size * 0.52, size * 0.64, 4, 4)
        love.graphics.line(x + size * 0.31, y + size * 0.34, x + size * 0.69, y + size * 0.34)
        love.graphics.line(x + size * 0.31, y + size * 0.49, x + size * 0.69, y + size * 0.49)
        love.graphics.line(x + size * 0.31, y + size * 0.64, x + size * 0.62, y + size * 0.64)
    elseif visual.glyph == "emerald" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.polygon(
            "line",
            cx - size * 0.26,
            cy,
            cx - size * 0.10,
            cy - size * 0.24,
            cx + size * 0.10,
            cy - size * 0.24,
            cx + size * 0.26,
            cy,
            cx + size * 0.10,
            cy + size * 0.24,
            cx - size * 0.10,
            cy + size * 0.24
        )
    elseif visual.glyph == "diamond" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.polygon("line", cx, cy - size * 0.30, cx + size * 0.26, cy, cx, cy + size * 0.30, cx - size * 0.26, cy)
    elseif visual.glyph == "combo" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.polygon("line", cx - size * 0.25, cy + size * 0.20, cx + size * 0.25, cy + size * 0.20, cx, cy - size * 0.28)
        love.graphics.line(cx, cy - size * 0.28, cx, cy + size * 0.02)
        love.graphics.circle("line", cx + size * 0.11, cy + size * 0.05, size * 0.08)
    elseif visual.glyph == "contract" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.rectangle("line", x + size * 0.24, y + size * 0.14, size * 0.52, size * 0.72, 3, 3)
        love.graphics.line(x + size * 0.58, y + size * 0.14, x + size * 0.76, y + size * 0.32)
        love.graphics.line(x + size * 0.58, y + size * 0.14, x + size * 0.58, y + size * 0.32)
        love.graphics.line(x + size * 0.58, y + size * 0.32, x + size * 0.76, y + size * 0.32)
    elseif visual.glyph == "helmet" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.arc("line", "open", cx, cy + size * 0.02, size * 0.28, math.pi, math.pi * 2)
        love.graphics.line(cx - size * 0.32, cy + size * 0.02, cx + size * 0.32, cy + size * 0.02)
        love.graphics.line(cx - size * 0.12, cy + size * 0.02, cx - size * 0.12, cy - size * 0.18)
    elseif visual.glyph == "glove" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.circle("line", cx - size * 0.08, cy, size * 0.16)
        love.graphics.circle("line", cx + size * 0.16, cy + size * 0.06, size * 0.13)
    elseif visual.glyph == "radar" then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.circle("line", cx, cy, size * 0.28)
        love.graphics.circle("line", cx, cy, size * 0.16)
        love.graphics.line(cx, cy, cx + size * 0.21, cy - size * 0.15)
    else
        love.graphics.setFont(fonts.tiny or fonts.small)
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.printf("R", x, y + size * 0.32, size, "center")
    end
end

local function collectOwnedRelics()
    local list = {}
    for id, count in pairs(game.relicInventory or {}) do
        if count and count > 0 then
            local visual = RELIC_VISUALS[id] or { name = id, color = { 170, 186, 210 }, glyph = "unknown" }
            list[#list + 1] = {
                id = id,
                count = count,
                visual = visual
            }
        end
    end
    table.sort(list, function(a, b)
        return (a.visual.name or a.id) < (b.visual.name or b.id)
    end)
    return list
end

local function drawRelicPanel()
    if not game.board then
        return
    end

    local panelX = ui.board.x + ui.board.w + 18
    local panelY = ui.board.y
    local panelW = love.graphics.getWidth() - panelX - 20
    local panelH = ui.board.h
    if panelW < 220 then
        return
    end

    local owned = collectOwnedRelics()

    love.graphics.setColor(16, 20, 30, 0.95)
    love.graphics.rectangle("fill", panelX, panelY, panelW, panelH, 10, 10)
    love.graphics.setColor(118, 136, 168, 0.9)
    love.graphics.rectangle("line", panelX, panelY, panelW, panelH, 10, 10)

    love.graphics.setColor(225, 235, 252)
    love.graphics.setFont(fonts.small)
    love.graphics.print("OWNED RELICS", panelX + 12, panelY + 10)

    if #owned == 0 then
        love.graphics.setColor(154, 170, 197)
        love.graphics.setFont(fonts.small)
        love.graphics.printf("No relics yet.\nBuy relic items in shop.", panelX + 12, panelY + 52, panelW - 24, "left")
        return
    end

    local slotY = panelY + 44
    local slotH = 56
    local drawn = 0
    local maxSlots = math.max(1, math.floor((panelH - 54) / (slotH + 8)))
    for i = 1, math.min(#owned, maxSlots) do
        local item = owned[i]
        local c = item.visual.color
        local y = slotY + (i - 1) * (slotH + 8)

        love.graphics.setColor(25, 31, 45, 0.95)
        love.graphics.rectangle("fill", panelX + 10, y, panelW - 20, slotH, 8, 8)
        love.graphics.setColor(c[1], c[2], c[3], 0.8)
        love.graphics.rectangle("line", panelX + 10, y, panelW - 20, slotH, 8, 8)

        drawRelicGlyph(item.id, panelX + 16, y + 6, slotH - 12)

        love.graphics.setColor(228, 236, 252)
        love.graphics.setFont(fonts.small)
        love.graphics.print(item.visual.name or item.id, panelX + 78, y + 10)
        love.graphics.setColor(255, 226, 150)
        love.graphics.print("x" .. tostring(item.count), panelX + panelW - 52, y + 10)

        drawn = drawn + 1
    end

    if #owned > drawn then
        love.graphics.setColor(166, 182, 210)
        love.graphics.setFont(fonts.small)
        love.graphics.print("+" .. tostring(#owned - drawn) .. " more", panelX + 12, panelY + panelH - 28)
    end
end

local function drawBoard()
    local bx, by, cell = ui.board.x, ui.board.y, ui.board.cell
    local seq = game.mineSequence
    love.graphics.setColor(20, 23, 32)
    love.graphics.rectangle("fill", bx - 6, by - 6, ui.board.w + 12, ui.board.h + 12, 8, 8)

    for y = 1, game.board.height do
        for x = 1, game.board.width do
            local cellData = game.board.cells[y][x]
            local px = bx + (x - 1) * cell
            local py = by + (y - 1) * cell

            if cellData.state == "hidden" then
                love.graphics.setColor(47, 57, 74)
                love.graphics.rectangle("fill", px, py, cell - 1, cell - 1)
                love.graphics.setColor(71, 84, 106)
                love.graphics.rectangle("line", px + 0.5, py + 0.5, cell - 2, cell - 2)
            elseif cellData.state == "flagged" then
                love.graphics.setColor(56, 66, 86)
                love.graphics.rectangle("fill", px, py, cell - 1, cell - 1)
                love.graphics.setColor(247, 210, 102)
                love.graphics.polygon(
                    "fill",
                    px + cell * 0.30,
                    py + cell * 0.74,
                    px + cell * 0.30,
                    py + cell * 0.25,
                    px + cell * 0.75,
                    py + cell * 0.40
                )
                love.graphics.setColor(213, 226, 249)
                love.graphics.rectangle("fill", px + cell * 0.27, py + cell * 0.20, cell * 0.05, cell * 0.60)
            else
                if cellData.state == "mined" then
                    love.graphics.setColor(64, 84, 72)
                else
                    love.graphics.setColor(77, 86, 102)
                end
                love.graphics.rectangle("fill", px, py, cell - 1, cell - 1)
                love.graphics.setColor(120, 133, 154)
                love.graphics.rectangle("line", px + 0.5, py + 0.5, cell - 2, cell - 2)

                if cellData.state == "revealed" and cellData.kind == "trap" then
                    love.graphics.setColor(243, 102, 98)
                    love.graphics.circle("fill", px + cell * 0.5, py + cell * 0.5, cell * 0.24)
                    love.graphics.setColor(35, 16, 16)
                    love.graphics.line(px + cell * 0.35, py + cell * 0.35, px + cell * 0.65, py + cell * 0.65)
                    love.graphics.line(px + cell * 0.65, py + cell * 0.35, px + cell * 0.35, py + cell * 0.65)
                elseif GEM_META[cellData.kind] and (cellData.state == "revealed" or cellData.state == "mined") then
                    local alpha = cellData.state == "mined" and 1 or 0.92
                    drawGemIcon(cellData.kind, px + cell * 0.5, py + cell * 0.5, cell * 0.45, alpha)
                    if cellData.state == "mined" then
                        love.graphics.setColor(246, 242, 186)
                        love.graphics.rectangle("line", px + 2, py + 2, cell - 5, cell - 5)
                    end
                end

                if cellData.state == "revealed" and cellData.kind == "empty" then
                    local gemAdj = cellData.gemAdj or 0
                    local trapAdj = cellData.trapAdj or 0
                    local hintFont = cell >= 24 and fonts.small or fonts.tiny
                    love.graphics.setFont(hintFont)

                    local textY = py + math.max(1, cell * 0.08)
                    love.graphics.setColor(245, 222, 122)
                    love.graphics.print(tostring(gemAdj), px + math.max(3, cell * 0.12), textY)

                    love.graphics.setColor(245, 136, 136)
                    love.graphics.print(tostring(trapAdj), px + cell * 0.58, textY)

                    love.graphics.setColor(120, 134, 160, 0.9)
                    love.graphics.line(px + cell * 0.5, py + 3, px + cell * 0.5, py + cell - 4)

                    local majorGem, majorCount = dominantGemHint(cellData)
                    if majorGem and majorCount > 0 and cell >= 24 then
                        drawGemIcon(majorGem, px + cell * 0.25, py + cell * 0.72, cell * 0.26, 0.96)
                    end
                    if trapAdj > 0 and cell >= 24 then
                        drawTrapIcon(px + cell * 0.76, py + cell * 0.72, cell * 0.34, 0.96)
                    end

                    if gemAdj == 0 and trapAdj == 0 and cell < 24 then
                        love.graphics.setColor(129, 146, 172)
                        love.graphics.circle("fill", px + cell * 0.5, py + cell * 0.72, math.max(1, cell * 0.08))
                    end
                end
            end

            if seq and seq.active and seq.focusX == x and seq.focusY == y then
                local pulse = seq.pulse or 0
                local alpha = 0.45 + pulse * 0.35
                local inset = 1 + (1 - pulse) * 1.2
                love.graphics.setColor(255, 221, 142, alpha)
                love.graphics.rectangle("line", px + inset, py + inset, cell - inset * 2 - 1, cell - inset * 2 - 1, 4, 4)
                love.graphics.setColor(255, 188, 108, alpha * 0.32)
                love.graphics.rectangle("fill", px + inset + 1, py + inset + 1, cell - inset * 2 - 3, cell - inset * 2 - 3, 4, 4)
            end
        end
    end
end

local function drawTopHud()
    local function drawCard(x, y, w, h, title, accent)
        accent = accent or { 112, 138, 176 }
        love.graphics.setColor(14, 18, 28, 0.95)
        love.graphics.rectangle("fill", x, y, w, h, 12, 12)
        love.graphics.setColor(accent[1], accent[2], accent[3], 0.8)
        love.graphics.rectangle("line", x, y, w, h, 12, 12)
        love.graphics.setColor(224, 233, 252)
        love.graphics.setFont(fonts.small)
        love.graphics.print(title, x + 12, y + 8)
    end

    local scoreX, scoreY, scoreW, scoreH = 20, 18, 360, 168
    local actionX, actionY, actionW, actionH = 394, 18, 300, 168
    local marketX, marketY, marketW, marketH = 708, 18, 552, 168

    drawCard(scoreX, scoreY, scoreW, scoreH, "RUN STATUS", { 107, 153, 220 })
    drawCard(actionX, actionY, actionW, actionH, "TACTICS", { 136, 176, 116 })
    drawCard(marketX, marketY, marketW, marketH, "MARKET", { 172, 145, 228 })

    local scoreRatio = clamp(game.stageScore / math.max(1, game.targetScore), 0, 1)
    love.graphics.setColor(208, 220, 248)
    love.graphics.setFont(fonts.title)
    love.graphics.print("GAMBLE MINE", scoreX + 12, scoreY + 28)
    love.graphics.setFont(fonts.ui)
    love.graphics.print(string.format("Stage %d / %d", game.stage, game.maxStage), scoreX + 14, scoreY + 68)
    love.graphics.print(string.format("Coins %d", game.coins), scoreX + 14, scoreY + 96)
    love.graphics.print(string.format("Score %d / %d", game.stageScore, game.targetScore), scoreX + 14, scoreY + 124)
    love.graphics.setColor(36, 46, 64)
    love.graphics.rectangle("fill", scoreX + 178, scoreY + 130, 166, 18, 5, 5)
    love.graphics.setColor(124, 211, 156)
    love.graphics.rectangle("fill", scoreX + 178, scoreY + 130, 166 * scoreRatio, 18, 5, 5)
    love.graphics.setColor(17, 20, 30)
    love.graphics.rectangle("line", scoreX + 178, scoreY + 130, 166, 18, 5, 5)

    local risk = riskMultiplier()
    local riskRatio = clamp((risk - 1.0) / 1.6, 0, 1)
    local feverRatio = clamp((game.fever.charge or 0) / game.fever.threshold, 0, 1)
    if game.fever.activeHits > 0 then
        feverRatio = 1
    end
    love.graphics.setFont(fonts.small)
    love.graphics.setColor(202, 214, 234)
    love.graphics.print(string.format("Reveals %d", game.revealsLeft), actionX + 12, actionY + 36)
    love.graphics.print(string.format("Mines %d", game.minesLeft), actionX + 12, actionY + 58)
    love.graphics.print(string.format("Combo %d (max %d)", game.combo, game.maxCombo), actionX + 12, actionY + 80)
    love.graphics.print(string.format("Shield %d", game.trapShieldLeft), actionX + 12, actionY + 102)
    love.graphics.print(string.format("Global x%.2f", game.relicStats.globalScore), actionX + 12, actionY + 124)

    love.graphics.setColor(38, 46, 64)
    love.graphics.rectangle("fill", actionX + 130, actionY + 54, 154, 14, 5, 5)
    love.graphics.setColor(255, 196, 108)
    love.graphics.rectangle("fill", actionX + 130, actionY + 54, 154 * riskRatio, 14, 5, 5)
    love.graphics.setColor(18, 22, 31)
    love.graphics.rectangle("line", actionX + 130, actionY + 54, 154, 14, 5, 5)
    love.graphics.setColor(205, 217, 238)
    love.graphics.print(string.format("Risk x%.2f", risk), actionX + 130, actionY + 34)

    love.graphics.setColor(38, 46, 64)
    love.graphics.rectangle("fill", actionX + 130, actionY + 104, 154, 14, 5, 5)
    if game.fever.activeHits > 0 then
        love.graphics.setColor(255, 132, 98)
    else
        love.graphics.setColor(255, 214, 116)
    end
    love.graphics.rectangle("fill", actionX + 130, actionY + 104, 154 * feverRatio, 14, 5, 5)
    love.graphics.setColor(18, 22, 31)
    love.graphics.rectangle("line", actionX + 130, actionY + 104, 154, 14, 5, 5)
    love.graphics.setColor(205, 217, 238)
    if game.fever.activeHits > 0 then
        love.graphics.print(string.format("FEVER x%.1f (%d)", game.fever.multiplier, game.fever.activeHits), actionX + 130, actionY + 124)
    else
        love.graphics.print(string.format("Fever %d/%d", game.fever.charge, game.fever.threshold), actionX + 130, actionY + 124)
    end

    if game.mineSequence and game.mineSequence.active then
        love.graphics.setColor(255, 225, 148)
        love.graphics.print(
            string.format("Mining %d / %d", math.min(game.mineSequence.index + 1, #game.mineSequence.picks), #game.mineSequence.picks),
            actionX + 12,
            actionY + 146
        )
    end

    love.graphics.setColor(205, 217, 238)
    love.graphics.setFont(fonts.small)
    for i, kind in ipairs(GEM_ORDER) do
        local mx = marketX + 18 + (i - 1) * 132
        local my = marketY + 44
        drawGemIcon(kind, mx + 10, my + 14, 18, 1)
        love.graphics.print(string.format("x%.2f", game.market[kind] or 1), mx + 24, my + 4)
    end
    love.graphics.print(deckPercentText(), marketX + 16, marketY + 88)
    love.graphics.setColor(162, 178, 205)
    love.graphics.print("Hint Left=adj gems | Right=adj traps", marketX + 16, marketY + 112)
    if game.mineSequence and game.mineSequence.active then
        love.graphics.print("Mining in sequence... wait for bam chain", marketX + 16, marketY + 134)
    else
        love.graphics.print("LMB Reveal | RMB Flag | Space Mine", marketX + 16, marketY + 134)
    end
end

local function drawComboFx()
    local fx = game.comboFx
    if not fx then
        return
    end

    local centerX = ui.board.x + ui.board.w * 0.5
    local baseY = ui.board.y + 14

    if fx.breakTime > 0 then
        local t = clamp(fx.breakTime / 0.56, 0, 1)
        local alpha = t
        local scale = 1 + (1 - t) * 0.38
        love.graphics.setFont(fonts.comboLabel)
        love.graphics.setColor(255, 108, 98, alpha)
        love.graphics.printf("COMBO BREAK", centerX - 260, baseY + 20, 520, "center", 0, scale, scale)
        love.graphics.setFont(fonts.comboHuge)
        love.graphics.setColor(255, 188, 178, alpha)
        love.graphics.printf("x" .. tostring(fx.breakValue), centerX - 220, baseY + 52, 440, "center", 0, scale, scale)
        return
    end

    if fx.target <= 1 and fx.hold <= 0 and fx.pop <= 0 then
        return
    end

    local shown = math.max(1, math.floor(fx.display + 0.5))
    local pulse = math.sin(love.timer.getTime() * 14) * 0.03
    local scale = 1.0 + fx.pop * 1.1 + pulse
    local alpha = clamp(0.45 + fx.hold * 0.8, 0, 1)

    love.graphics.setFont(fonts.comboLabel)
    love.graphics.setColor(206, 214, 238, alpha)
    love.graphics.printf("COMBO", centerX - 280, baseY + 14, 560, "center")

    local mainColor = { 255, 226, 136 }
    if fx.critBlink > 0 then
        mainColor = { 255, 168, 108 }
    elseif shown >= 10 then
        mainColor = { 255, 188, 118 }
    elseif shown >= 6 then
        mainColor = { 255, 214, 126 }
    end

    love.graphics.setFont(fonts.comboHuge)
    love.graphics.setColor(18, 22, 30, alpha * 0.8)
    love.graphics.printf("x" .. tostring(shown), centerX - 220 + 3, baseY + 42 + 3, 440, "center", 0, scale, scale)
    love.graphics.setColor(mainColor[1], mainColor[2], mainColor[3], alpha)
    love.graphics.printf("x" .. tostring(shown), centerX - 220, baseY + 42, 440, "center", 0, scale, scale)

    if shown >= 8 then
        love.graphics.setFont(fonts.small)
        love.graphics.setColor(255, 227, 160, alpha)
        love.graphics.printf("HOT STREAK", centerX - 180, baseY + 116, 360, "center")
    end
end

local function drawFloatingTexts()
    for _, float in ipairs(game.floatTexts) do
        local alpha = clamp(float.life / float.maxLife, 0, 1)
        local c = float.color
        love.graphics.setFont(fonts.ui)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.printf(float.text, float.x - 90, float.y, 180, "center", 0, float.scale, float.scale)
    end
end

local function drawParticles()
    for _, p in ipairs(game.particles) do
        local alpha = clamp((p.life / p.maxLife) ^ 1.25, 0, 1)
        local c = p.color
        local size = p.size * (0.7 + alpha * 0.9)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.rectangle("fill", p.x - size * 0.5, p.y - size * 0.5, size, size, 2, 2)
    end
end

local function drawToasts()
    local w = 440
    local h = 34
    local x = love.graphics.getWidth() - w - 22
    local y = 198
    for i = #game.toasts, 1, -1 do
        local toast = game.toasts[i]
        local alpha = clamp(toast.life / toast.maxLife, 0, 1)
        local drift = toast.drift or 0
        local bgAlpha = 0.70 * alpha
        love.graphics.setColor(14, 18, 28, bgAlpha)
        love.graphics.rectangle("fill", x, y + drift, w, h, 8, 8)
        love.graphics.setColor(86, 98, 124, 0.66 * alpha)
        love.graphics.rectangle("line", x, y + drift, w, h, 8, 8)
        love.graphics.setFont(fonts.small)
        local c = toast.color
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.printf(toast.text, x + 12, y + 8 + drift, w - 24)
        y = y + h + 8
    end
end

local function drawFlashOverlay()
    if not game.flash or game.flash.a <= 0.001 then
        return
    end
    love.graphics.setColor(game.flash.r, game.flash.g, game.flash.b, game.flash.a)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())
end

local function drawShop()
    love.graphics.setColor(12, 16, 24, 0.97)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())

    love.graphics.setColor(198, 219, 248)
    love.graphics.setFont(fonts.title)
    love.graphics.print("SHOP / DECK REFINERY", 52, 40)

    love.graphics.setFont(fonts.ui)
    love.graphics.print(string.format("Coins: %d", game.coins), 52, 90)
    love.graphics.print(string.format("Reroll Cost: %d (press R)", game.shopRerollCost), 240, 90)
    love.graphics.print("Press number key to buy. Enter to continue.", 52, 120)

    local y = 168
    for idx, item in ipairs(game.shopInventory) do
        local canBuy = game.coins >= item.cost
        love.graphics.setColor(27, 35, 52)
        love.graphics.rectangle("fill", 52, y, 1176, 82, 8, 8)
        if canBuy then
            love.graphics.setColor(123, 206, 136)
        else
            love.graphics.setColor(181, 95, 96)
        end
        love.graphics.rectangle("line", 52, y, 1176, 82, 8, 8)

        love.graphics.setFont(fonts.ui)
        love.graphics.setColor(236, 242, 255)
        love.graphics.print(string.format("%d) %s  [%d]", idx, item.title, item.cost), 68, y + 12)
        love.graphics.setFont(fonts.small)
        love.graphics.setColor(186, 199, 221)
        love.graphics.printf(item.desc, 68, y + 42, 1140)
        y = y + 94
    end
end

local function drawEndScreen(title, subtitle)
    love.graphics.setColor(12, 16, 24, 0.95)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())

    love.graphics.setColor(210, 226, 255)
    love.graphics.setFont(fonts.big)
    love.graphics.printf(title, 0, 220, love.graphics.getWidth(), "center")
    love.graphics.setFont(fonts.ui)
    love.graphics.printf(subtitle, 0, 290, love.graphics.getWidth(), "center")
    love.graphics.printf(string.format("Total Score: %d | Coins: %d", game.totalScore + game.stageScore, game.coins), 0, 330, love.graphics.getWidth(), "center")
    love.graphics.printf("Press R to restart", 0, 370, love.graphics.getWidth(), "center")
end

local function drawStageClearOverlay()
    local data = game.stageClearData or {}
    local screenW, screenH = love.graphics.getWidth(), love.graphics.getHeight()
    local panelW, panelH = 640, 250
    local panelX = (screenW - panelW) * 0.5
    local panelY = (screenH - panelH) * 0.5
    local pulse = 0.88 + math.sin(love.timer.getTime() * 4.2) * 0.12

    love.graphics.setColor(10, 14, 24, 0.72)
    love.graphics.rectangle("fill", 0, 0, screenW, screenH)

    love.graphics.setColor(18, 28, 36, 0.94)
    love.graphics.rectangle("fill", panelX, panelY, panelW, panelH, 14, 14)
    love.graphics.setColor(132, 214, 168, 0.95)
    love.graphics.rectangle("line", panelX, panelY, panelW, panelH, 14, 14)

    love.graphics.setColor(199, 255, 219, 1)
    love.graphics.setFont(fonts.big)
    love.graphics.printf("STAGE CLEAR", panelX, panelY + 30, panelW, "center")

    love.graphics.setFont(fonts.ui)
    love.graphics.setColor(226, 237, 252, 1)
    love.graphics.printf(string.format("Reward +%d coins", data.reward or 0), panelX, panelY + 96, panelW, "center")
    love.graphics.printf(string.format("Next Stage: %d", game.nextStage or (game.stage + 1)), panelX, panelY + 128, panelW, "center")

    love.graphics.setFont(fonts.small)
    if data.canConfirm then
        love.graphics.setColor(255, 232, 164, pulse)
        love.graphics.printf("Press Enter / Space or Left Click to open shop", panelX, panelY + 186, panelW, "center")
    else
        local remain = math.max(0, data.wait or 0)
        love.graphics.setColor(188, 205, 232, 0.95)
        love.graphics.printf(string.format("Preparing next step... %.1fs", remain), panelX, panelY + 186, panelW, "center")
    end
end

local function drawDefeatDelayOverlay()
    local screenW, screenH = love.graphics.getWidth(), love.graphics.getHeight()
    local panelW, panelH = 700, 180
    local panelX = (screenW - panelW) * 0.5
    local panelY = (screenH - panelH) * 0.5
    local t = clamp((game.defeatDelay or 0) / 0.85, 0, 1)
    local pulse = 0.66 + math.sin(love.timer.getTime() * 16.0) * 0.17

    love.graphics.setColor(26, 8, 10, 0.48 + (1 - t) * 0.18)
    love.graphics.rectangle("fill", 0, 0, screenW, screenH)

    love.graphics.setColor(44, 16, 20, 0.9)
    love.graphics.rectangle("fill", panelX, panelY, panelW, panelH, 14, 14)
    love.graphics.setColor(255, 116, 116, 0.95)
    love.graphics.rectangle("line", panelX, panelY, panelW, panelH, 14, 14)

    love.graphics.setColor(255, 168, 160, pulse)
    love.graphics.setFont(fonts.big)
    love.graphics.printf("TRAP HIT", panelX, panelY + 26, panelW, "center")

    love.graphics.setFont(fonts.ui)
    love.graphics.setColor(255, 214, 208, 0.95)
    love.graphics.printf(game.defeatReason or "Run collapsed.", panelX + 16, panelY + 92, panelW - 32, "center")
end

function love.load()
    patchLoveColorCompatibility()
    love.window.setMode(1280, 800, { resizable = false, vsync = true })
    love.graphics.setBackgroundColor(8, 10, 16)
    initAudio()
    fonts.big = love.graphics.newFont(42)
    fonts.title = love.graphics.newFont(28)
    fonts.ui = love.graphics.newFont(20)
    fonts.small = love.graphics.newFont(16)
    fonts.tiny = love.graphics.newFont(12)
    fonts.comboHuge = love.graphics.newFont(74)
    fonts.comboLabel = love.graphics.newFont(26)
    startRun()
    refreshShopInventory()
end

function love.mousepressed(x, y, button)
    if game.mode == "stage_clear" then
        if button == 1 then
            confirmStageClear()
        end
        return
    end

    if game.mode ~= "play" then
        return
    end
    local cx, cy = boardCellAtScreen(x, y)
    if not cx then
        return
    end

    if button == 1 then
        revealAt(cx, cy)
    elseif button == 2 then
        flagAt(cx, cy)
    end
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
        return
    end

    if game.mode == "play" then
        if key == "space" then
            resolveMineAction()
        elseif key == "tab" then
            addMessage("Tip: left hint=near gems, right hint=near traps. Flag likely gems, then mine.", { 190, 201, 223 })
        end
        return
    end

    if game.mode == "stage_clear" then
        if key == "return" or key == "kpenter" or key == "space" then
            confirmStageClear()
        end
        return
    end

    if game.mode == "defeat_delay" then
        return
    end

    if game.mode == "shop" then
        local num = tonumber(key)
        if num and num >= 1 and num <= 9 then
            buyShopItem(num)
            return
        end
        if key == "r" then
            rerollShop()
            return
        end
        if key == "return" or key == "kpenter" or key == "space" then
            continueAfterShop()
            return
        end
        return
    end

    if game.mode == "gameover" or game.mode == "victory" then
        if key == "r" then
            startRun()
            refreshShopInventory()
        end
    end
end

function love.update(dt)
    if game.shake and game.shake.time > 0 then
        game.shake.time = math.max(0, game.shake.time - dt)
        local ratio = 0
        if game.shake.maxTime > 0 then
            ratio = game.shake.time / game.shake.maxTime
        end
        local amp = game.shake.power * ratio
        game.shake.x = (love.math.random() * 2 - 1) * amp
        game.shake.y = (love.math.random() * 2 - 1) * amp
        if game.shake.time <= 0 then
            game.shake.x = 0
            game.shake.y = 0
            game.shake.power = 0
            game.shake.maxTime = 0
        end
    end

    if game.flash and game.flash.a > 0 then
        game.flash.a = math.max(0, game.flash.a - dt * game.flash.fade)
    end

    if game.comboFx then
        local fx = game.comboFx
        local blend = clamp(dt * 13, 0, 1)
        fx.display = fx.display + (fx.target - fx.display) * blend
        if math.abs(fx.display - fx.target) < 0.015 then
            fx.display = fx.target
        end
        fx.pop = math.max(0, fx.pop - dt * 2.6)
        fx.hold = math.max(0, fx.hold - dt)
        fx.breakTime = math.max(0, fx.breakTime - dt)
        fx.critBlink = math.max(0, fx.critBlink - dt * 2.4)
    end

    updateMineSequence(dt)

    for i = #game.particles, 1, -1 do
        local p = game.particles[i]
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(game.particles, i)
        else
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.vx = p.vx * (1 - dt * 2.2)
            p.vy = p.vy + 220 * dt
        end
    end

    for i = #game.floatTexts, 1, -1 do
        local f = game.floatTexts[i]
        f.life = f.life - dt
        if f.life <= 0 then
            table.remove(game.floatTexts, i)
        else
            f.y = f.y + f.vy * dt
            f.vy = f.vy * (1 - dt * 2.4)
        end
    end

    for i = #game.toasts, 1, -1 do
        local toast = game.toasts[i]
        toast.life = toast.life - dt
        toast.drift = (toast.drift or 0) - dt * 8
        if toast.life <= 0 then
            table.remove(game.toasts, i)
        end
    end

    if game.audio and game.audio.active then
        for i = #game.audio.active, 1, -1 do
            local src = game.audio.active[i]
            if not src:isPlaying() then
                table.remove(game.audio.active, i)
            end
        end
    end

    if game.mode == "stage_clear" then
        local data = game.stageClearData
        if data and not data.canConfirm then
            data.wait = math.max(0, (data.wait or 0) - dt)
            if data.wait <= 0 then
                data.canConfirm = true
            end
        end
    elseif game.mode == "defeat_delay" then
        game.defeatDelay = (game.defeatDelay or 0) - dt
        if game.defeatDelay <= 0 then
            game.mode = "gameover"
            game.defeatDelay = nil
        end
    end
end

function love.draw()
    if game.mode == "shop" then
        drawShop()
        drawFlashOverlay()
        return
    end

    local shakeX = (game.shake and game.shake.x) or 0
    local shakeY = (game.shake and game.shake.y) or 0
    love.graphics.push()
    love.graphics.translate(shakeX, shakeY)
    drawTopHud()
    drawBoard()
    drawRelicPanel()
    drawComboFx()
    drawParticles()
    drawFloatingTexts()
    drawToasts()

    if game.mode == "stage_clear" then
        drawStageClearOverlay()
    elseif game.mode == "defeat_delay" then
        drawDefeatDelayOverlay()
    elseif game.mode == "gameover" then
        drawEndScreen("RUN FAILED", game.defeatReason or "A trap or action limit ended this run.")
    elseif game.mode == "victory" then
        drawEndScreen("RUN SUCCESS", "All stage targets cleared.")
    end
    love.graphics.pop()
    drawFlashOverlay()
end
