local Board = require("board")

local game = {}
local fonts = {}
local ui = {
    board = { x = 40, y = 200, w = 860, h = 560, cell = 24 },
    hit = { shopCards = {} }
}
local render = {
    virtualW = 1280,
    virtualH = 800,
    lowW = 960,
    lowH = 600,
    lowFactor = 0.95,
    useLowRes = true,
    presentScaleX = 1,
    presentScaleY = 1,
    presentW = 320,
    presentH = 200,
    offX = 0,
    offY = 0,
    hiCanvas = nil,
    lowCanvas = nil
}

local GEM_META = {
    ruby = {
        base = 45,
        color = { 176, 184, 196 },
        volatility = 0.45,
        min = 0.55,
        max = 2.50
    },
    sapphire = {
        base = 80,
        color = { 201, 132, 84 },
        volatility = 0.20,
        min = 0.80,
        max = 1.55
    },
    emerald = {
        base = 130,
        color = { 210, 220, 236 },
        volatility = 0.33,
        min = 0.70,
        max = 2.05
    },
    diamond = {
        base = 190,
        color = { 250, 220, 126 },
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
    [1] = { width = 6, height = 6, target = 0, reveals = 5, mines = 1 }
}

local BASE_DECK = {
    trap = 0.00,
    empty = 0.84,
    ruby = 0.16,
    sapphire = 0.00,
    emerald = 0.00,
    diamond = 0.00
}

local FEVER_DEFAULT = {
    threshold = 6,
    maxHits = 3,
    multiplier = 1.8
}

local currentLang = "ko"
local tutorialSeenEver = false

local I18N = {
    ko = {
        ["rarity.COMMON"] = "일반",
        ["rarity.UNCOMMON"] = "고급",
        ["rarity.RARE"] = "희귀",
        ["rarity.EPIC"] = "영웅",
        ["duration.RUN"] = "런",
        ["duration.STAGE"] = "스테이지",
        ["duration.INSTANT"] = "즉시"
    }
}

local GEM_KO = {
    ruby = "철",
    sapphire = "구리",
    emerald = "은",
    diamond = "금"
}

local RAW_KO = {
    ["RUN STATUS"] = "런 상태",
    ["TACTICS"] = "전술",
    ["MARKET"] = "시장",
    ["GAMBLE MINE"] = "갬블 마인",
    ["MODIFIERS / RELICS"] = "수정자 / 유물",
    ["No Blind"] = "블라인드 없음",
    ["No special stage blind."] = "이번 스테이지 특수 블라인드가 없습니다.",
    ["No Boss Passive"] = "보스 패시브 없음",
    ["No boss modifier."] = "보스 수정자가 없습니다.",
    ["No relics yet.\nBuy relic items in shop."] = "아직 유물이 없습니다.\n상점에서 유물을 구매하세요.",
    ["BLIND"] = "블라인드",
    ["BOSS"] = "보스",
    ["SHOP / DECK REFINERY"] = "상점 / 덱 정제소",
    ["Press number key to buy. Enter to continue."] = "숫자키로 구매, Enter로 진행",
    ["Hint Left=adj gems | Right=adj traps"] = "힌트 왼쪽=인접 보석 | 오른쪽=인접 폭탄",
    ["Hint number = adjacent gems"] = "힌트 숫자 = 인접 보석 수",
    ["Mining in sequence... wait for bam chain"] = "순차 채굴 중... 잠시 기다리세요",
    ["LMB Reveal | RMB Flag | Space Mine"] = "좌클릭 공개 | 우클릭 깃발 | 스페이스 채굴",
    ["Mouse: buttons + click board | Keyboard: Space/R/Enter"] = "마우스: 버튼+보드 클릭 | 키보드: Space/R/Enter",
    ["Reveal"] = "공개",
    ["Flag"] = "깃발",
    ["Mine"] = "채굴",
    ["Reroll"] = "리롤",
    ["Continue"] = "진행",
    ["COMBO BREAK"] = "콤보 끊김",
    ["COMBO"] = "콤보",
    ["HOT STREAK"] = "핫 스트릭",
    ["Press R to restart"] = "R 키로 재시작",
    ["Restart Run"] = "런 재시작",
    ["STAGE CLEAR"] = "스테이지 클리어",
    ["TRAP HIT"] = "함정 적중",
    ["Press Enter / Space or Left Click to open shop"] = "Enter/Space/좌클릭으로 상점 이동",
    ["Open Shop"] = "상점으로 이동",
    ["Click card to buy. R reroll / Enter continue."] = "카드 클릭 구매 | R 리롤 | Enter 진행",
    ["HOW TO PLAY"] = "게임 방법",
    ["1) Reveal empty tiles to get gem hints."] = "1) 빈칸을 열어 보석 힌트 숫자를 확인하세요.",
    ["2) Flag tiles that look like gems."] = "2) 보석일 것 같은 칸에 깃발을 꽂으세요.",
    ["3) Press Mine to open flagged tiles in order."] = "3) 채굴 버튼을 눌러 깃발 칸을 순서대로 엽니다.",
    ["4) Empty mines reduce score."] = "4) 빈칸을 채굴하면 점수가 감소합니다.",
    ["5) Reach target score before actions run out."] = "5) 행동 횟수 소진 전에 목표 점수를 달성하세요.",
    ["5) Survive all 24 turns by reaching each turn target within 15s."] = "5) 매 턴 15초 안에 목표 점수를 달성하며 총 24턴을 버티세요.",
    ["Start Game"] = "게임 시작",
    ["Skip Tutorial"] = "튜토리얼 건너뛰기",
    ["Enter/Space: Start | S: Skip"] = "Enter/Space: 시작 | S: 건너뛰기",
    ["RUN FAILED"] = "런 실패",
    ["RUN SUCCESS"] = "런 성공",
    ["All stage targets cleared."] = "모든 스테이지 목표를 달성했습니다.",
    ["A trap or action limit ended this run."] = "함정 또는 행동 제한으로 런이 종료되었습니다.",
    ["Time over. Run failed."] = "시간 초과. 런이 종료되었습니다.",
    ["Run collapsed."] = "런이 붕괴했습니다.",
    ["FEVER ended."] = "피버 종료.",
    ["Hint: left number is adjacent gems, right number is adjacent traps."] = "힌트: 왼쪽 숫자는 인접 보석 수, 오른쪽 숫자는 인접 폭탄 수입니다.",
    ["Hint: number means adjacent gems."] = "힌트: 숫자는 인접 보석 수입니다.",
    ["ALL IN collapsed. Total score reset to 0."] = "올인 실패. 총 점수가 0으로 초기화되었습니다.",
    ["Not enough coins."] = "코인이 부족합니다.",
    ["Not enough coins to reroll."] = "리롤할 코인이 부족합니다.",
    ["Shop rerolled."] = "상점을 리롤했습니다.",
    ["Mega chain reward: +1 mining attempt"] = "메가 체인 보상: 채굴 횟수 +1",
    ["Chain Mania drawback: combo reset after mining."] = "체인 매니아 페널티: 채굴 후 콤보가 초기화됩니다.",
    ["No mining attempts left."] = "남은 채굴 횟수가 없습니다.",
    ["Flag cells first, then press Space."] = "먼저 칸에 깃발을 꽂고 스페이스를 누르세요.",
    ["No reveals left."] = "남은 탐색 횟수가 없습니다.",
    ["Flag updated."] = "깃발을 갱신했습니다.",
    ["Low-res mode ON"] = "저해상도 모드 켜짐",
    ["Low-res mode OFF"] = "저해상도 모드 꺼짐",
    ["Language: Korean"] = "언어: 한국어",
    ["Language: English"] = "언어: 영어",
    ["Mouse Tool: Reveal"] = "마우스 도구: 공개",
    ["Mouse Tool: Flag"] = "마우스 도구: 깃발",
    ["Tip: left hint=near gems, right hint=near traps. Flag likely gems, then mine."] = "팁: 왼쪽 힌트=인접 보석, 오른쪽 힌트=인접 폭탄. 보석 후보에 깃발을 찍고 채굴하세요.",
    ["Tip: number = adjacent gems. Flag likely gems, then mine."] = "팁: 숫자 = 인접 보석 수. 보석 후보에 깃발을 찍고 채굴하세요.",
    ["No mining attempts left before target score."] = "목표 점수 전에 채굴 횟수를 모두 소진했습니다.",
    ["Trap mined. Run collapsed."] = "함정을 채굴했습니다. 런이 붕괴했습니다.",
    ["FEVER ON! Next %d gems x%.1f"] = "피버 발동! 다음 %d개 보석 x%.1f",

    ["Market Chaos"] = "시장 혼돈",
    ["Market volatility x2."] = "시장 변동성 x2",
    ["No Safety"] = "안전 장치 없음",
    ["No trap shield this stage."] = "이번 스테이지에서는 실드가 없습니다.",
    ["No bonus reveals this stage."] = "이번 스테이지에서는 추가 리빌이 없습니다.",
    ["High Stakes"] = "하이 스테이크스",
    ["Trap up. Higher risk cap."] = "함정 증가. 리스크 상한 증가.",
    ["Greed Field"] = "탐욕 지대",
    ["Emerald up. Empty penalty up."] = "에메랄드 증가. 빈칸 페널티 증가.",
    ["Tax Auditor"] = "세무 감사관",
    ["Stage clear coin reward -20%."] = "스테이지 클리어 코인 보상 -20%",
    ["Thin Vein"] = "희박 광맥",
    ["All gem score -8%."] = "모든 보석 점수 -8%",
    ["Volatile Core"] = "불안정 코어",
    ["Trap penalties +35%."] = "함정 페널티 +35%",
    ["Abyss Dealer"] = "심연의 딜러",
    ["Crit chance up. Risk cap up."] = "치명타 확률 증가. 리스크 상한 증가.",

    ["Ruby Compass"] = "루비 나침반",
    ["Sapphire Ledger"] = "사파이어 장부",
    ["Emerald Wire"] = "에메랄드 와이어",
    ["Diamond Drill"] = "다이아 드릴",
    ["Combo Metronome"] = "콤보 메트로놈",
    ["Lucky Contract"] = "행운 계약서",
    ["Safety Helmet"] = "안전 헬멧",
    ["Soft Gloves"] = "부드러운 장갑",
    ["Market Radar"] = "시장 레이더",
    ["Ore Permit: Copper Vein"] = "광물 허가증: 구리 광맥",
    ["Ore Permit: Silver Vein"] = "광물 허가증: 은 광맥",
    ["Ore Permit: Gold Vein"] = "광물 허가증: 금 광맥",

    ["Relic: Ruby Compass"] = "유물: 루비 나침반",
    ["Ruby score +35% permanently."] = "루비 점수 +35% (영구)",
    ["Relic: Sapphire Ledger"] = "유물: 사파이어 장부",
    ["Sapphire score +25% permanently."] = "사파이어 점수 +25% (영구)",
    ["Relic: Emerald Wire"] = "유물: 에메랄드 와이어",
    ["Emerald score +30% permanently."] = "에메랄드 점수 +30% (영구)",
    ["Relic: Diamond Drill"] = "유물: 다이아 드릴",
    ["Diamond score +45% permanently."] = "다이아몬드 점수 +45% (영구)",
    ["Relic: Combo Metronome"] = "유물: 콤보 메트로놈",
    ["Combo growth +0.15."] = "콤보 성장 +0.15",
    ["Relic: Lucky Contract"] = "유물: 행운 계약서",
    ["All score x1.12 permanently."] = "모든 점수 x1.12 (영구)",
    ["Relic: Safety Helmet"] = "유물: 안전 헬멧",
    ["Gain +1 trap shield every stage."] = "매 스테이지 함정 실드 +1",
    ["Gain +1 reveal every stage."] = "매 스테이지 리빌 +1",
    ["Relic: Soft Gloves"] = "유물: 부드러운 장갑",
    ["Empty mining penalty -35%."] = "빈칸 채굴 페널티 -35%",
    ["Relic: Market Radar"] = "유물: 시장 레이더",
    ["Market multiplier +12% permanently."] = "시장 배율 +12% (영구)",
    ["Add Copper +8%, Empty -8% permanently."] = "구리 +8%, 빈칸 -8% (영구)",
    ["Add Silver +7%, Empty -7% permanently."] = "은 +7%, 빈칸 -7% (영구)",
    ["Add Gold +5%, Empty -5% permanently."] = "금 +5%, 빈칸 -5% (영구)",
    ["Deck Tune: Safe Digging"] = "덱 조정: 안전 채굴",
    ["Trap -5%, Empty +2%, Sapphire +3%."] = "함정 -5%, 빈칸 +2%, 사파이어 +3%",
    ["Deck Tune: Ruby Focus"] = "덱 조정: 루비 집중",
    ["Ruby +5%, Trap -2%, Empty -3%."] = "루비 +5%, 함정 -2%, 빈칸 -3%",
    ["Deck Tune: Emerald Chain"] = "덱 조정: 에메랄드 체인",
    ["Emerald +5%, Empty -3%, Ruby -2%."] = "에메랄드 +5%, 빈칸 -3%, 루비 -2%",
    ["Deck Tune: High Roller"] = "덱 조정: 하이 롤러",
    ["Diamond +3%, Trap +2%, Empty -5%."] = "다이아 +3%, 함정 +2%, 빈칸 -5%",
    ["Fortune Card: Oracle"] = "운세 카드: 오라클",
    ["Random gem market +0.45 next stage."] = "다음 스테이지 무작위 보석 시장 +0.45",
    ["Fortune Card: Insurance"] = "운세 카드: 보험",
    ["Next stage trap shield +1."] = "다음 스테이지 함정 실드 +1",
    ["Next stage reveals +1."] = "다음 스테이지 리빌 +1",
    ["Contract Card: Adrenaline"] = "계약 카드: 아드레날린",
    ["Next stage risk bonus +0.20."] = "다음 스테이지 리스크 보너스 +0.20",
    ["Contract Card: Double Up"] = "계약 카드: 더블 업",
    ["Next stage score x1.18."] = "다음 스테이지 점수 x1.18",
    ["Ghost Contract: All In"] = "유령 계약: 올인",
    ["Next stage score x1.80. If failed, total score resets to 0."] = "다음 스테이지 점수 x1.80. 실패 시 총 점수 0.",
    ["Ghost Contract: Blood Multiplier"] = "유령 계약: 블러드 멀티플라이어",
    ["Next stage risk +0.30 and trap penalty up."] = "다음 스테이지 리스크 +0.30, 함정 페널티 증가",
    ["Ghost Contract: Chain Mania"] = "유령 계약: 체인 매니아",
    ["Next stage chain bonus x2. Combo breaks after mining."] = "다음 스테이지 체인 보너스 x2. 채굴 후 콤보 초기화",
    ["Ghost Contract: Jackpot Surge"] = "유령 계약: 잭팟 서지",
    ["Next stage gem gain x1.35, trap penalties up."] = "다음 스테이지 보석 점수 x1.35, 함정 페널티 증가",
    ["Ghost Contract: Glass Cannon"] = "유령 계약: 글래스 캐논",
    ["Next stage score x1.45 but no safety shield."] = "다음 스테이지 점수 x1.45, 대신 실드 없음",
    ["Ghost Contract: Shaky Hands"] = "유령 계약: 떨리는 손",
    ["Next stage risk +0.25, empty penalty x1.50."] = "다음 스테이지 리스크 +0.25, 빈칸 페널티 x1.50",
    ["Ghost Contract: Vein Shift"] = "유령 계약: 광맥 전이",
    ["Next stage emerald vein up, trap chance up."] = "다음 스테이지 에메랄드 광맥 증가, 함정 확률 증가",
    ["Ghost Contract: Last Chance"] = "유령 계약: 라스트 찬스",
    ["Next stage +2 shield, but clear reward x0.72."] = "다음 스테이지 실드 +2, 대신 클리어 보상 x0.72",
    ["Ghost Contract: Crit Ritual"] = "유령 계약: 치명 의식",
    ["Next stage crit chance +12%, trap penalties up."] = "다음 스테이지 치명타 +12%, 함정 페널티 증가",
    ["Ghost Contract: Mirror Tax"] = "유령 계약: 미러 세금",
    ["Next stage clear reward x1.90, gem gain x0.82."] = "다음 스테이지 클리어 보상 x1.90, 보석 점수 x0.82",
    ["Instant: Emergency Cashout"] = "즉시: 긴급 환전",
    ["Gain +55 coins instantly."] = "즉시 코인 +55"
}

local function tr(key, fallback)
    if currentLang == "ko" then
        local dict = I18N.ko or {}
        if dict[key] then
            return dict[key]
        end
    end
    return fallback or key
end

local function gemNameKo(name)
    local key = string.lower(name or "")
    return GEM_KO[key] or name
end

local function localizeText(text)
    if currentLang ~= "ko" or type(text) ~= "string" then
        return text
    end
    if RAW_KO[text] then
        return RAW_KO[text]
    end

    local out, n
    out, n = text:gsub("^Stage (%d+) start %- Target (%d+)$", "스테이지 %1 시작 - 목표 %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Turn (%d+) start %- Target (%d+) | ([%d%.]+)s$", "%1턴 시작 - 목표 %2 | %3초")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Turn (%d+) start %- ([%d%.]+)s$", "%1턴 시작 - %2초")
    if n > 0 then
        return out
    end
    if text:match("^Blind: (.+) %- (.+)$") then
        local a, b = text:match("^Blind: (.+) %- (.+)$")
        return string.format("블라인드: %s - %s", localizeText(a), localizeText(b))
    end
    if text:match("^Boss Passive: (.+) %- (.+)$") then
        local a, b = text:match("^Boss Passive: (.+) %- (.+)$")
        return string.format("보스 패시브: %s - %s", localizeText(a), localizeText(b))
    end
    out, n = text:gsub("^Stage clear! %+(%d+) coins$", "스테이지 클리어! +%1 코인")
    if n > 0 then
        return out
    end
    if text:match("^Bought: (.+)$") then
        local name = text:match("^Bought: (.+)$")
        return "구매 완료: " .. localizeText(name)
    end
    out, n = text:gsub("^Hot streak combo (%d+)! %+(%d+) coins$", "핫 스트릭 콤보 %1! +%2 코인")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^FEVER ON! Next (%d+) gems x([%d%.]+)$", "피버 발동! 다음 %1개 보석 x%2")
    if n > 0 then
        return out
    end
    if text:match("^([%a_]+) chain x(%d+) bonus %+(%d+)$") then
        local gem, count, bonus = text:match("^([%a_]+) chain x(%d+) bonus %+(%d+)$")
        return string.format("%s 체인 x%s 보너스 +%s", gemNameKo(gem), count, bonus)
    end
    out, n = text:gsub("^Empty mine x(%d+)%. Score %-(%d+)%.$", "빈칸 채굴 x%1. 점수 -%2.")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Trap blocked by shield! Score %-(%d+)%.$", "실드로 함정 방어! 점수 -%1.")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Mining sequence x(%d+)$", "채굴 시퀀스 x%1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Trap triggered on reveal%. Score %-(%d+)%.$", "리빌 중 함정 발동. 점수 -%1.")
    if n > 0 then
        return out
    end
    if text:match("^([%a_]+) discovered by reveal%.$") then
        local gem = text:match("^([%a_]+) discovered by reveal%.$")
        return string.format("리빌로 %s 발견.", gemNameKo(gem))
    end
    if text:match("^([%a_]+) %+([%d]+) %(C x([%d%.]+) R x([%d%.]+) F x([%d%.]+)%) ?(CRIT!?)?$") then
        local gem, gain, c, r, f, crit = text:match("^([%a_]+) %+([%d]+) %(C x([%d%.]+) R x([%d%.]+) F x([%d%.]+)%) ?(CRIT!?)?$")
        if crit and #crit > 0 then
            return string.format("%s +%s (콤보 x%s 리스크 x%s 피버 x%s) 치명타!", gemNameKo(gem), gain, c, r, f)
        end
        return string.format("%s +%s (콤보 x%s 리스크 x%s 피버 x%s)", gemNameKo(gem), gain, c, r, f)
    end
    out, n = text:gsub("^Revealed (%d+) tile%(s%)%.$", "%1칸 공개.")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Stage (%d+) / (%d+)$", "스테이지 %1 / %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Turn (%d+) / (%d+)$", "턴 %1 / %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Coins: (%-?%d+)$", "코인: %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Coins (%-?%d+)$", "코인 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Score (%-?%d+) / (%-?%d+)$", "점수 %1 / %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Score (%-?%d+)$", "점수 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Reveals (%d+)$", "탐색 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Mines (%d+)$", "채굴 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Combo (%d+) %(max (%d+)%)$", "콤보 %1 (최대 %2)")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Flags (%d+)$", "깃발 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Shield (%d+)$", "실드 %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Global x([%d%.]+)$", "전체 배율 x%1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Risk x([%d%.]+)$", "리스크 x%1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^FEVER x([%d%.]+) %((%d+)%)$", "피버 x%1 (%2)")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Fever (%d+)/(%d+)$", "피버 %1/%2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Time ([%d%.]+)s$", "남은 시간 %1초")
    if n > 0 then
        return out
    end
    if text:match("^Blind: (.+) | Boss: (.+)$") then
        local a, b = text:match("^Blind: (.+) | Boss: (.+)$")
        return string.format("블라인드: %s | 보스: %s", localizeText(a), localizeText(b))
    end
    if text:match("^(%d+)%) (.+)  %[(%d+)%]$") then
        local idx, name, cost = text:match("^(%d+)%) (.+)  %[(%d+)%]$")
        return string.format("%s) %s  [%s]", idx, localizeText(name), cost)
    end
    out, n = text:gsub("^Reroll Cost: (%d+) %(press R%)$", "리롤 비용: %1 (R 키)")
    if n > 0 then
        return out
    end
    if text:match("^%[([A-Z]+) / ([A-Z]+)%]$") then
        local r, d = text:match("^%[([A-Z]+) / ([A-Z]+)%]$")
        return string.format("[%s / %s]", tr("rarity." .. r, r), tr("duration." .. d, d))
    end
    out, n = text:gsub("^Total Score: (%-?%d+) | Coins: (%-?%d+)$", "총 점수: %1 | 코인: %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Reward %+(%d+) coins$", "보상 +%1 코인")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Next Stage: (%d+)$", "다음 스테이지: %1")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Preparing next step%.%.%. ([%d%.]+)s$", "다음 단계 준비 중... %1초")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Mining (%d+) / (%d+)$", "채굴 %1 / %2")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Deck Trap ([%d%.]+)%% | Empty ([%d%.]+)%% | R ([%d%.]+)%% S ([%d%.]+)%% E ([%d%.]+)%% D ([%d%.]+)%%$", "덱 함정 %1%% | 빈칸 %2%% | 철 %3%% 구리 %4%% 은 %5%% 금 %6%%")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^Deck Empty ([%d%.]+)%% | R ([%d%.]+)%% S ([%d%.]+)%% E ([%d%.]+)%% D ([%d%.]+)%%$", "덱 빈칸 %1%% | 철 %2%% 구리 %3%% 은 %4%% 금 %5%%")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^%+(%d+) more$", "+%1개 더")
    if n > 0 then
        return out
    end
    out, n = text:gsub("^x(%d+)$", "x%1")
    if n > 0 then
        return out
    end
    out = out:gsub("^ruby$", "철"):gsub("^sapphire$", "구리"):gsub("^emerald$", "은"):gsub("^diamond$", "금")
    return out
end

local function loadUIFont(size, bold)
    local candidates
    if bold then
        candidates = {
            "assets/fonts/malgunbd.ttf",
            "assets/fonts/malgun.ttf",
            "C:/Windows/Fonts/malgunbd.ttf",
            "C:/Windows/Fonts/malgun.ttf",
            "C:/Windows/Fonts/gulim.ttc"
        }
    else
        candidates = {
            "assets/fonts/malgun.ttf",
            "assets/fonts/malgunbd.ttf",
            "C:/Windows/Fonts/malgun.ttf",
            "C:/Windows/Fonts/gulim.ttc"
        }
    end

    for _, path in ipairs(candidates) do
        local ok, font = pcall(love.graphics.newFont, path, size)
        if ok and font then
            return font
        end
    end
    return love.graphics.newFont(size)
end

local function addDeckDelta(target, delta)
    if not delta then
        return
    end
    target.deckDelta = target.deckDelta or {}
    for key, value in pairs(delta) do
        target.deckDelta[key] = (target.deckDelta[key] or 0) + value
    end
end

local BLIND_POOL = {
    {
        id = "market_chaos",
        name = "Market Chaos",
        desc = "Market volatility x2.",
        apply = function(stageFx)
            stageFx.marketChaos = stageFx.marketChaos * 2.0
        end
    },
    {
        id = "no_safety",
        name = "No Safety",
        desc = "No bonus reveals this stage.",
        apply = function(stageFx)
            stageFx.forceNoSafety = true
        end
    },
    {
        id = "high_stakes",
        name = "High Stakes",
        desc = "Trap up. Higher risk cap.",
        apply = function(stageFx)
            addDeckDelta(stageFx, {
                trap = 0.06,
                empty = -0.06
            })
            stageFx.riskCapBonus = stageFx.riskCapBonus + 0.35
        end
    },
    {
        id = "greed_field",
        name = "Greed Field",
        desc = "Emerald up. Empty penalty up.",
        apply = function(stageFx)
            addDeckDelta(stageFx, {
                emerald = 0.07,
                empty = -0.04,
                trap = -0.03
            })
            stageFx.emptyPenaltyMult = stageFx.emptyPenaltyMult * 1.45
        end
    }
}

local BOSS_PASSIVES_BY_STAGE = {
    [1] = {
        id = "tax_auditor",
        name = "Tax Auditor",
        desc = "Stage clear coin reward -20%.",
        apply = function(stageFx)
            stageFx.stageRewardMult = stageFx.stageRewardMult * 0.80
        end
    },
    [2] = {
        id = "thin_vein",
        name = "Thin Vein",
        desc = "All gem score -8%.",
        apply = function(stageFx)
            stageFx.gemGainMult = stageFx.gemGainMult * 0.92
        end
    },
    [3] = {
        id = "volatile_core",
        name = "Volatile Core",
        desc = "Trap penalties +35%.",
        apply = function(stageFx)
            stageFx.trapPenaltyMult = stageFx.trapPenaltyMult * 1.35
        end
    },
    [4] = {
        id = "abyss_dealer",
        name = "Abyss Dealer",
        desc = "Crit chance up. Risk cap up.",
        apply = function(stageFx)
            stageFx.critChanceBonus = stageFx.critChanceBonus + 0.08
            stageFx.riskCapBonus = stageFx.riskCapBonus + 0.25
        end
    }
}

local function newPendingStageEffects()
    return {
        scoreMult = 1.0,
        riskBonus = 0,
        marketBonusGem = nil,
        extraTrapShield = 0,
        chainBonusMult = 1.0,
        trapPenaltyMult = 1.0,
        allIn = false,
        comboBreakAfterMine = false,
        marketChaos = 1.0,
        riskCapBonus = 0,
        emptyPenaltyMult = 1.0,
        stageRewardMult = 1.0,
        gemGainMult = 1.0,
        forceNoSafety = false,
        critChanceBonus = 0,
        deckDelta = {}
    }
end

local function newActiveStageEffects()
    return {
        scoreMult = 1.0,
        riskBonus = 0,
        marketBonusGem = nil,
        extraTrapShield = 0,
        chainBonusMult = 1.0,
        trapPenaltyMult = 1.0,
        allIn = false,
        comboBreakAfterMine = false,
        marketChaos = 1.0,
        riskCapBonus = 0,
        emptyPenaltyMult = 1.0,
        stageRewardMult = 1.0,
        gemGainMult = 1.0,
        forceNoSafety = false,
        critChanceBonus = 0,
        deckDelta = {}
    }
end

local function patchLoveColorCompatibility()
    local rawSetColor = love.graphics.setColor
    local rawSetBackgroundColor = love.graphics.setBackgroundColor
    local rawPrint = love.graphics.print
    local rawPrintf = love.graphics.printf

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

    love.graphics.print = function(text, ...)
        if type(text) == "string" then
            text = localizeText(text)
        end
        return rawPrint(text, ...)
    end

    love.graphics.printf = function(text, ...)
        if type(text) == "string" then
            text = localizeText(text)
        end
        return rawPrintf(text, ...)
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

local function logicalDimensions()
    return render.virtualW, render.virtualH
end

local function updateRenderPresentation()
    local sw, sh = love.graphics.getDimensions()
    render.presentW = sw
    render.presentH = sh
    render.offX = 0
    render.offY = 0
    render.presentScaleX = sw / math.max(1, render.lowW)
    render.presentScaleY = sh / math.max(1, render.lowH)
end

local function initRenderTargets()
    local sw, sh = love.graphics.getDimensions()
    render.virtualW = sw
    render.virtualH = sh
    render.lowW = math.max(960, math.floor(sw * (render.lowFactor or 0.95) + 0.5))
    render.lowH = math.max(540, math.floor(sh * (render.lowFactor or 0.95) + 0.5))
    render.lowW = math.min(render.lowW, sw)
    render.lowH = math.min(render.lowH, sh)
    render.hiCanvas = love.graphics.newCanvas(render.virtualW, render.virtualH)
    render.lowCanvas = love.graphics.newCanvas(render.lowW, render.lowH)
    render.hiCanvas:setFilter("nearest", "nearest")
    render.lowCanvas:setFilter("nearest", "nearest")
    updateRenderPresentation()
end

local function screenToVirtual(x, y)
    if not render.useLowRes then
        return x, y
    end
    local px = x - render.offX
    local py = y - render.offY
    if px < 0 or py < 0 or px >= render.presentW or py >= render.presentH then
        return nil, nil
    end
    local lowX = px / render.presentScaleX
    local lowY = py / render.presentScaleY
    local vx = lowX * (render.virtualW / render.lowW)
    local vy = lowY * (render.virtualH / render.lowH)
    return vx, vy
end

local function resetUIHitboxes()
    ui.hit.mine = nil
    ui.hit.toolReveal = nil
    ui.hit.toolFlag = nil
    ui.hit.shopCards = {}
    ui.hit.shopReroll = nil
    ui.hit.shopContinue = nil
    ui.hit.stageConfirm = nil
    ui.hit.endRestart = nil
    ui.hit.tutorialStart = nil
    ui.hit.tutorialSkip = nil
end

local function setHitbox(key, x, y, w, h)
    ui.hit[key] = { x = x, y = y, w = w, h = h }
end

local function pointInRect(x, y, rect)
    return rect and x >= rect.x and y >= rect.y and x <= rect.x + rect.w and y <= rect.y + rect.h
end

local function normalizeDeck(deck)
    local total = 0
    for _, key in ipairs({ "trap", "empty", "ruby", "sapphire", "emerald", "diamond" }) do
        if key == "trap" then
            deck[key] = 0
        else
            deck[key] = math.max(0, deck[key] or 0)
        end
        total = total + deck[key]
    end
    if total <= 0 then
        deck.empty = 1
        deck.ruby = 0
        deck.sapphire = 0
        deck.emerald = 0
        deck.diamond = 0
        deck.trap = 0
        return
    end
    for _, key in ipairs({ "trap", "empty", "ruby", "sapphire", "emerald", "diamond" }) do
        if key == "trap" then
            deck[key] = 0
        else
            deck[key] = deck[key] / total
        end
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

local function activeStageValue(key, defaultValue)
    if game.activeStage and game.activeStage[key] ~= nil then
        return game.activeStage[key]
    end
    return defaultValue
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
    local cap = 2.6 + activeStageValue("riskCapBonus", 0)
    return clamp(base + activeStageValue("riskBonus", 0), 1.0, cap)
end

local function criticalChanceFromRisk(riskMult)
    local chance = 0
    if riskMult >= 1.85 then
        chance = clamp((riskMult - 1.85) * 0.55, 0, 0.32)
    end
    chance = chance + activeStageValue("critChanceBonus", 0)
    return clamp(chance, 0, 0.50)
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
    mult = mult * activeStageValue("scoreMult", 1.0)
    return mult
end

local function marketMultiplier(gem)
    local market = game.market[gem] or 1.0
    local bonus = 1 + (game.relicStats.marketBonus or 0)
    return market * bonus
end

local function rollMarket(stage, marketChaos, bonusGem)
    local market = {}
    local stageScale = 1 + (stage - 1) * 0.08
    local chaos = marketChaos or 1.0
    for gem, meta in pairs(GEM_META) do
        local swing = (love.math.random() * 2 - 1) * meta.volatility * stageScale * chaos
        local mult = 1 + swing
        if love.math.random() < meta.volatility * 0.25 * chaos then
            mult = mult + love.math.random() * meta.volatility * 1.7 * chaos
        end
        market[gem] = clamp(mult, meta.min, meta.max)
    end
    if bonusGem then
        local gem = bonusGem
        market[gem] = clamp((market[gem] or 1.0) + 0.45, 0.5, 3.2)
    end
    return market
end

local function updateBoardLayout()
    local winW, winH = logicalDimensions()
    local marginX = 24
    local topHudBottom = 204
    local rightPanelW = 230
    local panelGap = 18
    local areaX = marginX
    local areaY = topHudBottom
    local areaW = math.max(500, winW - marginX * 2 - rightPanelW - panelGap)
    local areaH = math.max(340, winH - areaY - 22)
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

local function computeTurnTarget(stage)
    local base = 90
    local growth = 7
    return base + (math.max(1, stage) - 1) * growth
end

local function pickBlindForStage()
    local available = {}
    game.usedBlinds = game.usedBlinds or {}
    for _, blind in ipairs(BLIND_POOL) do
        if not game.usedBlinds[blind.id] then
            available[#available + 1] = blind
        end
    end
    if #available == 0 then
        game.usedBlinds = {}
        for _, blind in ipairs(BLIND_POOL) do
            available[#available + 1] = blind
        end
    end
    local picked = available[love.math.random(1, #available)]
    game.usedBlinds[picked.id] = true
    return picked
end

local function buildStageDeck(baseDeck, stageFx)
    local out = shallowCopy(baseDeck)
    if stageFx and stageFx.deckDelta then
        for key, value in pairs(stageFx.deckDelta) do
            out[key] = (out[key] or 0) + value
        end
    end
    out.trap = 0
    normalizeDeck(out)
    return out
end

local function prepareActiveStageEffects(stage)
    local stageFx = newActiveStageEffects()
    local pending = game.pendingStage or newPendingStageEffects()
    stageFx.scoreMult = pending.scoreMult or 1.0
    stageFx.riskBonus = pending.riskBonus or 0
    stageFx.marketBonusGem = pending.marketBonusGem
    stageFx.extraTrapShield = pending.extraTrapShield or 0
    stageFx.chainBonusMult = pending.chainBonusMult or 1.0
    stageFx.trapPenaltyMult = pending.trapPenaltyMult or 1.0
    stageFx.allIn = pending.allIn == true
    stageFx.comboBreakAfterMine = pending.comboBreakAfterMine == true
    stageFx.marketChaos = pending.marketChaos or 1.0
    stageFx.riskCapBonus = pending.riskCapBonus or 0
    stageFx.emptyPenaltyMult = pending.emptyPenaltyMult or 1.0
    stageFx.stageRewardMult = pending.stageRewardMult or 1.0
    stageFx.gemGainMult = pending.gemGainMult or 1.0
    stageFx.forceNoSafety = pending.forceNoSafety == true
    stageFx.critChanceBonus = pending.critChanceBonus or 0
    stageFx.deckDelta = shallowCopy(pending.deckDelta or {})

    local blind = pickBlindForStage()
    if blind and blind.apply then
        blind.apply(stageFx)
    end

    local boss = BOSS_PASSIVES_BY_STAGE[stage]
    if boss and boss.apply then
        boss.apply(stageFx)
    end

    return stageFx, blind, boss
end

local function beginStage(stage)
    game.stage = stage
    game.stageScore = 0
    game.combo = 0
    game.maxCombo = 0
    game.mode = "play"
    local stageFx, blind, boss = prepareActiveStageEffects(stage)
    game.activeStage = stageFx
    game.currentBlind = blind
    game.currentBossPassive = boss
    local safetyBonus = 0
    if not stageFx.forceNoSafety then
        safetyBonus = (game.relicStats.trapShieldPerStage or 0) + (stageFx.extraTrapShield or 0)
    end
    game.trapShieldLeft = 0
    game.lastComboReward = 0
    game.fever.charge = 0
    game.fever.activeHits = 0
    game.mineSequence = nil
    if not game.mouseTool then
        game.mouseTool = "reveal"
    end
    game.stageClearData = nil
    game.defeatDelay = nil
    game.defeatReason = nil
    resetComboFx()

    local cfg = getStageConfig(stage)
    game.targetScore = computeTurnTarget(stage)
    game.revealsLeft = cfg.reveals + safetyBonus
    game.minesLeft = cfg.mines
    game.turnTimeLeft = game.turnTimeLimit or 15
    local stageDeck = buildStageDeck(game.deck, stageFx)
    game.stageDeck = stageDeck
    game.board = Board.new(cfg.width, cfg.height, stageDeck)
    game.market = rollMarket(stage, stageFx.marketChaos, stageFx.marketBonusGem)
    game.pendingStage = newPendingStageEffects()
    updateBoardLayout()

    addMessage(string.format("Turn %d start - Target %d | 15s", game.stage, game.targetScore), { 179, 208, 255 })
    if blind then
        addMessage(string.format("Blind: %s - %s", blind.name, blind.desc), { 236, 202, 144 })
    end
    if boss then
        addMessage(string.format("Boss Passive: %s - %s", boss.name, boss.desc), { 255, 166, 166 })
    end
    addMessage("Hint: number means adjacent gems.", { 194, 224, 255 })
    triggerFlash(126, 178, 255, 0.08, 3.6)
    playSfx("reveal_big", 1.08, 0.9)
end

local function startRun()
    game.mode = "play"
    game.stage = 1
    game.maxStage = 24
    game.targetScore = 0
    game.stageScore = 0
    game.totalScore = 0
    game.coins = 120
    game.combo = 0
    game.maxCombo = 0
    game.revealsLeft = 0
    game.minesLeft = 0
    game.turnTimeLimit = 15
    game.turnTimeLeft = 15
    resetFeedbackState()
    game.market = {}
    game.deck = shallowCopy(BASE_DECK)
    game.stageDeck = nil
    game.board = nil
    normalizeDeck(game.deck)
    game.shopInventory = {}
    game.shopRerollCount = 0
    game.shopRerollCost = 30
    game.shopBuyHistory = {}
    game.relicInventory = {}
    game.nextStage = 2
    game.trapShieldLeft = 0
    game.mineSequence = nil
    game.mouseTool = "reveal"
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
    game.pendingStage = newPendingStageEffects()
    game.activeStage = newActiveStageEffects()
    game.currentBlind = nil
    game.currentBossPassive = nil
    game.usedBlinds = {}
    game.fever = {
        threshold = FEVER_DEFAULT.threshold,
        maxHits = FEVER_DEFAULT.maxHits,
        multiplier = FEVER_DEFAULT.multiplier,
        charge = 0,
        activeHits = 0
    }
    game.lastComboReward = 0
    if tutorialSeenEver then
        beginStage(1)
    else
        game.mode = "tutorial"
    end
end

local function completeTutorialAndStart()
    tutorialSeenEver = true
    beginStage(1)
end

local function deckPercentText()
    local deckRef = game.stageDeck or game.deck
    return string.format(
        "Deck Empty %.0f%% | R %.0f%% S %.0f%% E %.0f%% D %.0f%%",
        (deckRef.empty or 0) * 100,
        (deckRef.ruby or 0) * 100,
        (deckRef.sapphire or 0) * 100,
        (deckRef.emerald or 0) * 100,
        (deckRef.diamond or 0) * 100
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
    reward = round(reward * activeStageValue("stageRewardMult", 1.0))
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
    if activeStageValue("allIn", false) then
        game.totalScore = 0
        game.stageScore = 0
        addMessage("ALL IN collapsed. Total score reset to 0.", { 255, 120, 120 })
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
        desc = "Gain +1 reveal every stage.",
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
        id = "ore_unlock_sapphire",
        title = "Ore Permit: Copper Vein",
        desc = "Add Copper +8%, Empty -8% permanently.",
        cost = 48,
        rarity = "common",
        duration = "run",
        weight = 2.6,
        duplicateLimit = 1,
        available = function()
            return (game.deck.sapphire or 0) <= 0.0001
        end,
        apply = function()
            applyDeckDelta({
                sapphire = 0.08,
                empty = -0.08
            })
        end
    })

    push({
        id = "ore_unlock_emerald",
        title = "Ore Permit: Silver Vein",
        desc = "Add Silver +7%, Empty -7% permanently.",
        cost = 74,
        rarity = "uncommon",
        duration = "run",
        weight = 1.9,
        duplicateLimit = 1,
        available = function()
            return (game.deck.sapphire or 0) > 0.0001 and (game.deck.emerald or 0) <= 0.0001
        end,
        apply = function()
            applyDeckDelta({
                emerald = 0.07,
                empty = -0.07
            })
        end
    })

    push({
        id = "ore_unlock_diamond",
        title = "Ore Permit: Gold Vein",
        desc = "Add Gold +5%, Empty -5% permanently.",
        cost = 110,
        rarity = "rare",
        duration = "run",
        weight = 1.25,
        duplicateLimit = 1,
        available = function()
            return (game.deck.emerald or 0) > 0.0001 and (game.deck.diamond or 0) <= 0.0001
        end,
        apply = function()
            applyDeckDelta({
                diamond = 0.05,
                empty = -0.05
            })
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
        desc = "Next stage reveals +1.",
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

    push({
        id = "ghost_allin",
        title = "Ghost Contract: All In",
        desc = "Next stage score x1.80. If failed, total score resets to 0.",
        cost = 112,
        rarity = "epic",
        duration = "stage",
        weight = 0.55,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.scoreMult = (game.pendingStage.scoreMult or 1.0) * 1.80
            game.pendingStage.allIn = true
        end
    })

    push({
        id = "ghost_blood_multiplier",
        title = "Ghost Contract: Blood Multiplier",
        desc = "Next stage risk +0.30 and trap penalty up.",
        cost = 96,
        rarity = "epic",
        duration = "stage",
        weight = 0.65,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.riskBonus = (game.pendingStage.riskBonus or 0) + 0.30
            game.pendingStage.trapPenaltyMult = (game.pendingStage.trapPenaltyMult or 1.0) + 0.45
        end
    })

    push({
        id = "ghost_chain_mania",
        title = "Ghost Contract: Chain Mania",
        desc = "Next stage chain bonus x2. Combo breaks after mining.",
        cost = 92,
        rarity = "epic",
        duration = "stage",
        weight = 0.65,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.chainBonusMult = (game.pendingStage.chainBonusMult or 1.0) * 2.0
            game.pendingStage.comboBreakAfterMine = true
        end
    })

    push({
        id = "ghost_jackpot_surge",
        title = "Ghost Contract: Jackpot Surge",
        desc = "Next stage gem gain x1.35, trap penalties up.",
        cost = 104,
        rarity = "epic",
        duration = "stage",
        weight = 0.58,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.gemGainMult = (game.pendingStage.gemGainMult or 1.0) * 1.35
            game.pendingStage.trapPenaltyMult = (game.pendingStage.trapPenaltyMult or 1.0) * 1.25
        end
    })

    push({
        id = "ghost_glass_cannon",
        title = "Ghost Contract: Glass Cannon",
        desc = "Next stage score x1.45 but no safety shield.",
        cost = 94,
        rarity = "epic",
        duration = "stage",
        weight = 0.55,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.scoreMult = (game.pendingStage.scoreMult or 1.0) * 1.45
            game.pendingStage.forceNoSafety = true
        end
    })

    push({
        id = "ghost_shaky_hands",
        title = "Ghost Contract: Shaky Hands",
        desc = "Next stage risk +0.25, empty penalty x1.50.",
        cost = 82,
        rarity = "epic",
        duration = "stage",
        weight = 0.72,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.riskBonus = (game.pendingStage.riskBonus or 0) + 0.25
            game.pendingStage.emptyPenaltyMult = (game.pendingStage.emptyPenaltyMult or 1.0) * 1.50
        end
    })

    push({
        id = "ghost_vein_shift",
        title = "Ghost Contract: Vein Shift",
        desc = "Next stage emerald vein up, trap chance up.",
        cost = 88,
        rarity = "epic",
        duration = "stage",
        weight = 0.63,
        duplicateLimit = 1,
        apply = function()
            addDeckDelta(game.pendingStage, {
                emerald = 0.09,
                trap = 0.04,
                empty = -0.13
            })
            game.pendingStage.marketChaos = (game.pendingStage.marketChaos or 1.0) * 1.20
        end
    })

    push({
        id = "ghost_last_chance",
        title = "Ghost Contract: Last Chance",
        desc = "Next stage +2 shield, but clear reward x0.72.",
        cost = 78,
        rarity = "epic",
        duration = "stage",
        weight = 0.68,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.extraTrapShield = (game.pendingStage.extraTrapShield or 0) + 2
            game.pendingStage.stageRewardMult = (game.pendingStage.stageRewardMult or 1.0) * 0.72
        end
    })

    push({
        id = "ghost_crit_ritual",
        title = "Ghost Contract: Crit Ritual",
        desc = "Next stage crit chance +12%, trap penalties up.",
        cost = 102,
        rarity = "epic",
        duration = "stage",
        weight = 0.56,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.critChanceBonus = (game.pendingStage.critChanceBonus or 0) + 0.12
            game.pendingStage.trapPenaltyMult = (game.pendingStage.trapPenaltyMult or 1.0) * 1.30
        end
    })

    push({
        id = "ghost_mirror_tax",
        title = "Ghost Contract: Mirror Tax",
        desc = "Next stage clear reward x1.90, gem gain x0.82.",
        cost = 86,
        rarity = "epic",
        duration = "stage",
        weight = 0.60,
        duplicateLimit = 1,
        apply = function()
            game.pendingStage.stageRewardMult = (game.pendingStage.stageRewardMult or 1.0) * 1.90
            game.pendingStage.gemGainMult = (game.pendingStage.gemGainMult or 1.0) * 0.82
        end
    })

    push({
        id = "instant_cash",
        title = "Instant: Emergency Cashout",
        desc = "Gain +55 coins instantly.",
        cost = 38,
        rarity = "common",
        duration = "instant",
        weight = 1.5,
        duplicateLimit = 3,
        apply = function()
            game.coins = game.coins + 55
        end
    })

    return pool
end

local SHOP_RARITY_WEIGHT = {
    common = 1.8,
    uncommon = 1.25,
    rare = 0.95,
    epic = 0.55
}

local SHOP_RARITY_COLORS = {
    common = { 126, 206, 136 },
    uncommon = { 138, 187, 247 },
    rare = { 201, 152, 255 },
    epic = { 255, 158, 104 }
}

local function withShopMeta(item)
    local id = item.id or ""
    if not item.rarity then
        if string.sub(id, 1, 6) == "ghost_" then
            item.rarity = "epic"
        elseif string.sub(id, 1, 6) == "relic_" then
            item.rarity = "rare"
        elseif string.sub(id, 1, 5) == "card_" then
            item.rarity = "uncommon"
        elseif string.sub(id, 1, 8) == "instant_" then
            item.rarity = "common"
        else
            item.rarity = "common"
        end
    end

    if not item.duration then
        if string.sub(id, 1, 6) == "relic_" or string.sub(id, 1, 5) == "deck_" then
            item.duration = "run"
        elseif string.sub(id, 1, 8) == "instant_" then
            item.duration = "instant"
        else
            item.duration = "stage"
        end
    end

    if not item.weight then
        item.weight = SHOP_RARITY_WEIGHT[item.rarity] or 1.0
    end

    if not item.duplicateLimit then
        if string.sub(id, 1, 6) == "relic_" then
            item.duplicateLimit = 2
        elseif string.sub(id, 1, 5) == "deck_" then
            item.duplicateLimit = 3
        elseif string.sub(id, 1, 5) == "card_" then
            item.duplicateLimit = 1
        elseif string.sub(id, 1, 6) == "ghost_" then
            item.duplicateLimit = 1
        elseif string.sub(id, 1, 8) == "instant_" then
            item.duplicateLimit = 1
        else
            item.duplicateLimit = 2
        end
    end

    return item
end

local function pickWeightedIndex(items)
    local total = 0
    for _, item in ipairs(items) do
        total = total + math.max(0.01, item.weight or 1)
    end
    local roll = love.math.random() * total
    local acc = 0
    for i, item in ipairs(items) do
        acc = acc + math.max(0.01, item.weight or 1)
        if roll <= acc then
            return i
        end
    end
    return #items
end

local function refreshShopInventory()
    local rawPool = makeShopPool()
    local pool = {}
    local stageNow = math.max(1, game.stage or 1)
    local maxStage = math.max(stageNow, game.maxStage or 4)
    local stageProgress = clamp((stageNow - 1) / math.max(1, maxStage - 1), 0, 1)

    for _, item in ipairs(rawPool) do
        item = withShopMeta(item)
        local canAppear = true
        if type(item.available) == "function" then
            canAppear = item.available()
        end
        if canAppear then
            local bought = (game.shopBuyHistory and game.shopBuyHistory[item.id]) or 0
            if bought < (item.duplicateLimit or 99) then
                local w = item.weight or 1.0
                if item.duration == "instant" then
                    w = w * (0.20 + stageProgress * 0.25)
                elseif item.duration == "stage" then
                    w = w * (0.52 + stageProgress * 0.36)
                else
                    w = w * (1.15 + stageProgress * 0.25)
                end

                if item.rarity == "rare" then
                    w = w * (0.40 + stageProgress * 0.90)
                elseif item.rarity == "epic" then
                    w = w * (0.08 + stageProgress * 1.25)
                end

                local id = item.id or ""
                if string.sub(id, 1, 6) == "relic_" and (item.rarity == "rare" or item.rarity == "epic") then
                    w = w * (0.45 + stageProgress * 1.10)
                end

                item.weight = math.max(0.01, w)
                pool[#pool + 1] = item
            end
        end
    end

    local picks = {}
    local count = math.min(6, #pool)
    local oneShotLimit = 1 + math.floor(stageProgress * 1.5)
    local oneShotPicked = 0
    for _ = 1, count do
        local candidatePool = pool
        if oneShotPicked >= oneShotLimit then
            candidatePool = {}
            for _, item in ipairs(pool) do
                if item.duration == "run" then
                    candidatePool[#candidatePool + 1] = item
                end
            end
        end

        local pickedItem = nil
        local idx = nil
        if #candidatePool > 0 then
            if candidatePool == pool then
                idx = pickWeightedIndex(pool)
                pickedItem = pool[idx]
            else
                pickedItem = candidatePool[pickWeightedIndex(candidatePool)]
                for i, item in ipairs(pool) do
                    if item == pickedItem then
                        idx = i
                        break
                    end
                end
            end
        end

        if not idx then
            idx = pickWeightedIndex(pool)
            pickedItem = pool[idx]
        end

        if pickedItem and (pickedItem.duration == "stage" or pickedItem.duration == "instant") then
            oneShotPicked = oneShotPicked + 1
        end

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
    game.shopBuyHistory[item.id] = (game.shopBuyHistory[item.id] or 0) + 1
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
    game.pendingStage.scoreMult = clamp(game.pendingStage.scoreMult, 1.0, 3.2)
    game.pendingStage.riskBonus = clamp(game.pendingStage.riskBonus, 0, 1.1)
    game.pendingStage.chainBonusMult = clamp(game.pendingStage.chainBonusMult, 1.0, 2.5)
    game.pendingStage.trapPenaltyMult = clamp(game.pendingStage.trapPenaltyMult, 1.0, 2.4)
    game.pendingStage.marketChaos = clamp(game.pendingStage.marketChaos, 1.0, 2.8)
    game.pendingStage.riskCapBonus = clamp(game.pendingStage.riskCapBonus, 0, 0.8)
    game.pendingStage.emptyPenaltyMult = clamp(game.pendingStage.emptyPenaltyMult, 1.0, 2.2)
    game.pendingStage.stageRewardMult = clamp(game.pendingStage.stageRewardMult, 0.6, 2.2)
    game.pendingStage.gemGainMult = clamp(game.pendingStage.gemGainMult, 0.65, 1.8)
    game.pendingStage.critChanceBonus = clamp(game.pendingStage.critChanceBonus, 0, 0.25)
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

    local gain = round(base * comboMult * riskMult * relicMult * marketMult * feverMult * critMult * activeStageValue("gemGainMult", 1.0))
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
            local chainBonus = round(chainBase * (count - 1) * 1.15 * marketMultiplier(kind) * activeStageValue("chainBonusMult", 1.0))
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
        local penaltyBase = 70 * seq.empties * activeStageValue("emptyPenaltyMult", 1.0)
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

    if activeStageValue("comboBreakAfterMine", false) and seq.minedAnyGem then
        resetComboState()
        addMessage("Chain Mania drawback: combo reset after mining.", { 255, 188, 140 })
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
            local shieldPenalty = round(120 * activeStageValue("trapPenaltyMult", 1.0))
            game.stageScore = math.max(0, game.stageScore - shieldPenalty)
            addMessage(string.format("Trap blocked by shield! Score -%d.", shieldPenalty), { 252, 215, 143 })
            spawnFloatText("-" .. shieldPenalty, fxX, fxY - 10, { 255, 192, 128 }, 1.15)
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
        local revealTrapPenalty = round(220 * activeStageValue("trapPenaltyMult", 1.0))
        game.stageScore = math.max(0, game.stageScore - revealTrapPenalty)
        resetComboState()
        local fxX, fxY = boardCellCenter(cx, cy)
        spawnBurst(fxX, fxY, { 255, 98, 98 }, 14, 172)
        spawnFloatText("-" .. revealTrapPenalty, fxX, fxY - 8, { 255, 171, 141 }, 1.08)
        triggerShake(10, 0.18)
        triggerFlash(255, 88, 88, 0.14, 2.8)
        playSfx("trap", 1.1, 0.9)
        addMessage(string.format("Trap triggered on reveal. Score -%d.", revealTrapPenalty), { 255, 164, 164 })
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

local function drawModifierCard(x, y, w, h, label, name, desc, accent)
    accent = accent or { 156, 178, 214 }
    love.graphics.setColor(24, 30, 44, 0.95)
    love.graphics.rectangle("fill", x, y, w, h, 8, 8)
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.88)
    love.graphics.rectangle("line", x, y, w, h, 8, 8)

    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.98)
    love.graphics.print(label, x + 10, y + 8)

    love.graphics.setFont(fonts.small)
    love.graphics.setColor(234, 242, 255)
    love.graphics.print(name, x + 10, y + 24)

    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(176, 192, 220)
    love.graphics.printf(desc, x + 10, y + 44, w - 54, "left")

    local cx = x + w - 20
    local cy = y + h * 0.5
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.9)
    love.graphics.circle("line", cx, cy, 10)
    love.graphics.circle("line", cx, cy, 6)
    love.graphics.line(cx - 7, cy, cx + 7, cy)
    love.graphics.line(cx, cy - 7, cx, cy + 7)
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
    love.graphics.print("MODIFIERS / RELICS", panelX + 12, panelY + 10)

    local blindName = (game.currentBlind and game.currentBlind.name) or "No Blind"
    local blindDesc = (game.currentBlind and game.currentBlind.desc) or "No special stage blind."
    local bossName = (game.currentBossPassive and game.currentBossPassive.name) or "No Boss Passive"
    local bossDesc = (game.currentBossPassive and game.currentBossPassive.desc) or "No boss modifier."

    local cardX = panelX + 10
    local cardW = panelW - 20
    drawModifierCard(cardX, panelY + 34, cardW, 70, "BLIND", blindName, blindDesc, { 236, 202, 144 })
    drawModifierCard(cardX, panelY + 110, cardW, 70, "BOSS", bossName, bossDesc, { 255, 166, 166 })

    if #owned == 0 then
        love.graphics.setColor(154, 170, 197)
        love.graphics.setFont(fonts.small)
        love.graphics.printf("No relics yet.\nBuy relic items in shop.", panelX + 12, panelY + 192, panelW - 24, "left")
        return
    end

    local slotY = panelY + 188
    local slotH = 56
    local drawn = 0
    local maxSlots = math.max(1, math.floor((panelH - 192) / (slotH + 8)))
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
                    local hintFont = cell >= 24 and fonts.small or fonts.tiny
                    love.graphics.setFont(hintFont)

                    local textY = py + math.max(1, cell * 0.12)
                    love.graphics.setColor(245, 222, 122)
                    love.graphics.printf(tostring(gemAdj), px, textY, cell - 1, "center")

                    local majorGem, majorCount = dominantGemHint(cellData)
                    if majorGem and majorCount > 0 and cell >= 24 then
                        drawGemIcon(majorGem, px + cell * 0.5, py + cell * 0.72, cell * 0.28, 0.96)
                    end

                    if gemAdj == 0 and cell < 24 then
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

    local screenW = love.graphics.getWidth()
    local marginX = 20
    local gap = 14
    local scoreY = 18
    local cardH = 176
    local totalW = screenW - marginX * 2
    local scoreW = math.floor(totalW * 0.28)
    local actionW = math.floor(totalW * 0.24)
    local marketW = totalW - scoreW - actionW - gap * 2
    local scoreX = marginX
    local actionX = scoreX + scoreW + gap
    local marketX = actionX + actionW + gap
    local actionY = scoreY
    local marketY = scoreY

    drawCard(scoreX, scoreY, scoreW, cardH, "RUN STATUS", { 107, 153, 220 })
    drawCard(actionX, actionY, actionW, cardH, "TACTICS", { 136, 176, 116 })
    drawCard(marketX, marketY, marketW, cardH, "MARKET", { 172, 145, 228 })

    local timerRatio = clamp((game.turnTimeLeft or 0) / math.max(0.001, game.turnTimeLimit or 15), 0, 1)
    love.graphics.setColor(208, 220, 248)
    love.graphics.setFont(fonts.title)
    love.graphics.print("GAMBLE MINE", scoreX + 12, scoreY + 28)
    love.graphics.setFont(fonts.ui)
    love.graphics.print(string.format("Turn %d / %d", game.stage, game.maxStage), scoreX + 14, scoreY + 68)
    love.graphics.print(string.format("Coins %d", game.coins), scoreX + 14, scoreY + 96)
    love.graphics.print(string.format("Score %d / %d", game.stageScore, game.targetScore), scoreX + 14, scoreY + 124)
    local scoreBarW = math.max(120, math.floor(scoreW * 0.42))
    local scoreBarX = scoreX + scoreW - scoreBarW - 14
    love.graphics.setColor(36, 46, 64)
    love.graphics.rectangle("fill", scoreBarX, scoreY + 130, scoreBarW, 18, 5, 5)
    if timerRatio > 0.33 then
        love.graphics.setColor(124, 211, 156)
    else
        love.graphics.setColor(255, 136, 118)
    end
    love.graphics.rectangle("fill", scoreBarX, scoreY + 130, scoreBarW * timerRatio, 18, 5, 5)
    love.graphics.setColor(17, 20, 30)
    love.graphics.rectangle("line", scoreBarX, scoreY + 130, scoreBarW, 18, 5, 5)
    love.graphics.setFont(fonts.small)
    love.graphics.setColor(214, 226, 247)
    love.graphics.print(string.format("Time %.1fs", game.turnTimeLeft or 0), scoreBarX, scoreY + 108)

    local risk = riskMultiplier()
    local riskRatio = clamp((risk - 1.0) / 1.6, 0, 1)
    local feverRatio = clamp((game.fever.charge or 0) / game.fever.threshold, 0, 1)
    if game.fever.activeHits > 0 then
        feverRatio = 1
    end
    love.graphics.setFont(fonts.small)
    love.graphics.setColor(202, 214, 234)
    local flaggedCount = 0
    if game.board and game.board.getFlaggedCellsOrdered then
        flaggedCount = #game.board:getFlaggedCellsOrdered()
    end
    love.graphics.print(string.format("Reveals %d", game.revealsLeft), actionX + 12, actionY + 36)
    love.graphics.print(string.format("Mines %d", game.minesLeft), actionX + 12, actionY + 58)
    love.graphics.print(string.format("Combo %d (max %d)", game.combo, game.maxCombo), actionX + 12, actionY + 80)
    love.graphics.print(string.format("Flags %d", flaggedCount), actionX + 12, actionY + 102)
    love.graphics.print(string.format("Global x%.2f", game.relicStats.globalScore), actionX + 12, actionY + 124)

    local barW = math.max(96, math.floor(actionW * 0.44))
    local barX = actionX + actionW - barW - 12
    love.graphics.setColor(38, 46, 64)
    love.graphics.rectangle("fill", barX, actionY + 54, barW, 14, 5, 5)
    love.graphics.setColor(255, 196, 108)
    love.graphics.rectangle("fill", barX, actionY + 54, barW * riskRatio, 14, 5, 5)
    love.graphics.setColor(18, 22, 31)
    love.graphics.rectangle("line", barX, actionY + 54, barW, 14, 5, 5)
    love.graphics.setColor(205, 217, 238)
    love.graphics.print(string.format("Risk x%.2f", risk), barX, actionY + 34)

    love.graphics.setColor(38, 46, 64)
    love.graphics.rectangle("fill", barX, actionY + 104, barW, 14, 5, 5)
    if game.fever.activeHits > 0 then
        love.graphics.setColor(255, 132, 98)
    else
        love.graphics.setColor(255, 214, 116)
    end
    love.graphics.rectangle("fill", barX, actionY + 104, barW * feverRatio, 14, 5, 5)
    love.graphics.setColor(18, 22, 31)
    love.graphics.rectangle("line", barX, actionY + 104, barW, 14, 5, 5)
    love.graphics.setColor(205, 217, 238)
    if game.fever.activeHits > 0 then
        love.graphics.print(string.format("FEVER x%.1f (%d)", game.fever.multiplier, game.fever.activeHits), barX, actionY + 124)
    else
        love.graphics.print(string.format("Fever %d/%d", game.fever.charge, game.fever.threshold), barX, actionY + 124)
    end

    local function drawActionButton(key, x, y, w, h, label, active, disabled)
        setHitbox(key, x, y, w, h)
        if disabled then
            love.graphics.setColor(46, 54, 70, 0.92)
        elseif active then
            love.graphics.setColor(58, 95, 84, 0.95)
        else
            love.graphics.setColor(38, 46, 62, 0.95)
        end
        love.graphics.rectangle("fill", x, y, w, h, 7, 7)
        if disabled then
            love.graphics.setColor(112, 124, 146, 0.82)
        elseif active then
            love.graphics.setColor(164, 224, 176, 0.95)
        else
            love.graphics.setColor(122, 138, 165, 0.90)
        end
        love.graphics.rectangle("line", x, y, w, h, 7, 7)
        love.graphics.setFont(fonts.tiny)
        love.graphics.setColor(disabled and { 142, 154, 176 } or { 224, 236, 255 })
        love.graphics.printf(label, x, y + 6, w, "center")
    end

    local buttonY = actionY + 146
    local buttonGap = 8
    local buttonW = math.floor((actionW - 24 - buttonGap * 2) / 3)
    local revealX = actionX + 12
    local flagX = revealX + buttonW + buttonGap
    local mineX = flagX + buttonW + buttonGap
    local mineDisabled = game.mineSequence and game.mineSequence.active

    drawActionButton("toolReveal", revealX, buttonY, buttonW, 24, "Reveal", game.mouseTool ~= "flag", false)
    drawActionButton("toolFlag", flagX, buttonY, buttonW, 24, "Flag", game.mouseTool == "flag", false)
    drawActionButton("mine", mineX, buttonY, buttonW, 24, "Mine", false, mineDisabled)

    if game.mineSequence and game.mineSequence.active then
        love.graphics.setColor(255, 225, 148)
        love.graphics.setFont(fonts.tiny)
        love.graphics.print(
            string.format("Mining %d / %d", math.min(game.mineSequence.index + 1, #game.mineSequence.picks), #game.mineSequence.picks),
            actionX + 12,
            actionY + 136
        )
    end

    love.graphics.setColor(205, 217, 238)
    love.graphics.setFont(fonts.small)
    local slotW = math.floor((marketW - 40) / 4)
    for i, kind in ipairs(GEM_ORDER) do
        local mx = marketX + 18 + (i - 1) * slotW
        local my = marketY + 44
        drawGemIcon(kind, mx + 10, my + 14, 18, 1)
        love.graphics.print(string.format("x%.2f", game.market[kind] or 1), mx + 24, my + 4)
    end
    love.graphics.print(deckPercentText(), marketX + 16, marketY + 88)
    love.graphics.setColor(162, 178, 205)
    love.graphics.print("Hint number = adjacent gems", marketX + 16, marketY + 112)
    if game.mineSequence and game.mineSequence.active then
        love.graphics.print("Mining in sequence... wait for bam chain", marketX + 16, marketY + 132)
    else
        love.graphics.print("Mouse: buttons + click board | Keyboard: Space/R/Enter", marketX + 16, marketY + 132)
    end
    love.graphics.setColor(230, 195, 152)
    love.graphics.setFont(fonts.tiny)
    local blindName = (game.currentBlind and game.currentBlind.name) or "No Blind"
    local bossName = (game.currentBossPassive and game.currentBossPassive.name) or "No Boss Passive"
    love.graphics.print(string.format("Blind: %s | Boss: %s", blindName, bossName), marketX + 16, marketY + 154)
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
    local screenW, screenH = love.graphics.getWidth(), love.graphics.getHeight()
    love.graphics.setColor(12, 16, 24, 0.97)
    love.graphics.rectangle("fill", 0, 0, screenW, screenH)

    love.graphics.setColor(198, 219, 248)
    love.graphics.setFont(fonts.title)
    love.graphics.print("SHOP / DECK REFINERY", 52, 40)

    love.graphics.setFont(fonts.ui)
    love.graphics.print(string.format("Coins: %d", game.coins), 52, 90)
    love.graphics.print(string.format("Reroll Cost: %d (press R)", game.shopRerollCost), 240, 90)
    love.graphics.print("Click card to buy. R reroll / Enter continue.", 52, 120)

    local buttonY = 84
    local rerollX = screenW - 326
    local continueX = screenW - 176
    local buttonW = 130
    local buttonH = 40

    setHitbox("shopReroll", rerollX, buttonY, buttonW, buttonH)
    setHitbox("shopContinue", continueX, buttonY, buttonW, buttonH)

    local canReroll = game.coins >= game.shopRerollCost
    love.graphics.setColor(canReroll and { 44, 54, 72, 0.96 } or { 48, 42, 50, 0.94 })
    love.graphics.rectangle("fill", rerollX, buttonY, buttonW, buttonH, 8, 8)
    love.graphics.setColor(canReroll and { 132, 162, 212 } or { 150, 102, 108 })
    love.graphics.rectangle("line", rerollX, buttonY, buttonW, buttonH, 8, 8)
    love.graphics.setFont(fonts.small)
    love.graphics.setColor(canReroll and { 214, 228, 250 } or { 206, 168, 172 })
    love.graphics.printf("Reroll", rerollX, buttonY + 12, buttonW, "center")

    love.graphics.setColor(56, 72, 58, 0.96)
    love.graphics.rectangle("fill", continueX, buttonY, buttonW, buttonH, 8, 8)
    love.graphics.setColor(136, 198, 148, 0.94)
    love.graphics.rectangle("line", continueX, buttonY, buttonW, buttonH, 8, 8)
    love.graphics.setColor(220, 244, 224)
    love.graphics.printf("Continue", continueX, buttonY + 12, buttonW, "center")

    local cardX = 52
    local cardW = screenW - 104
    local y = 168
    for idx, item in ipairs(game.shopInventory) do
        local canBuy = game.coins >= item.cost
        local rarity = item.rarity or "common"
        local duration = string.upper(item.duration or "run")
        local rarityColor = SHOP_RARITY_COLORS[rarity] or { 140, 192, 220 }

        ui.hit.shopCards[idx] = { x = cardX, y = y, w = cardW, h = 82 }

        love.graphics.setColor(27, 35, 52)
        love.graphics.rectangle("fill", cardX, y, cardW, 82, 8, 8)
        if canBuy then
            love.graphics.setColor(rarityColor[1], rarityColor[2], rarityColor[3])
        else
            love.graphics.setColor(181, 95, 96)
        end
        love.graphics.rectangle("line", cardX, y, cardW, 82, 8, 8)

        love.graphics.setFont(fonts.ui)
        love.graphics.setColor(236, 242, 255)
        love.graphics.print(string.format("%d) %s  [%d]", idx, item.title, item.cost), 68, y + 12)
        love.graphics.setFont(fonts.small)
        love.graphics.setColor(rarityColor[1], rarityColor[2], rarityColor[3], canBuy and 1 or 0.6)
        love.graphics.print(string.format("[%s / %s]", string.upper(rarity), duration), cardX + cardW - 240, y + 16)
        love.graphics.setFont(fonts.small)
        love.graphics.setColor(186, 199, 221)
        love.graphics.printf(item.desc, 68, y + 42, cardW - 36)
        y = y + 94
    end
end

local function drawTutorial()
    local screenW, screenH = love.graphics.getWidth(), love.graphics.getHeight()
    local panelW, panelH = 880, 520
    local panelX = (screenW - panelW) * 0.5
    local panelY = (screenH - panelH) * 0.5

    love.graphics.setColor(10, 14, 24, 0.98)
    love.graphics.rectangle("fill", 0, 0, screenW, screenH)

    love.graphics.setColor(20, 28, 42, 0.96)
    love.graphics.rectangle("fill", panelX, panelY, panelW, panelH, 16, 16)
    love.graphics.setColor(124, 164, 220, 0.94)
    love.graphics.rectangle("line", panelX, panelY, panelW, panelH, 16, 16)

    love.graphics.setFont(fonts.big)
    love.graphics.setColor(220, 236, 255)
    love.graphics.printf("HOW TO PLAY", panelX, panelY + 32, panelW, "center")

    local lines = {
        "1) Reveal empty tiles to get gem hints.",
        "2) Flag tiles that look like gems.",
        "3) Press Mine to open flagged tiles in order.",
        "4) Empty mines reduce score.",
        "5) Survive all 24 turns by reaching each turn target within 15s."
    }

    love.graphics.setFont(fonts.ui)
    love.graphics.setColor(202, 220, 244)
    local y = panelY + 126
    for _, line in ipairs(lines) do
        love.graphics.printf(line, panelX + 62, y, panelW - 124, "left")
        y = y + 56
    end

    love.graphics.setFont(fonts.small)
    love.graphics.setColor(176, 198, 230)
    love.graphics.printf("Enter/Space: Start | S: Skip", panelX, panelY + panelH - 118, panelW, "center")

    local startW, startH = 250, 48
    local skipW, skipH = 250, 48
    local startX = panelX + panelW * 0.5 - startW - 16
    local skipX = panelX + panelW * 0.5 + 16
    local buttonY = panelY + panelH - 74

    setHitbox("tutorialStart", startX, buttonY, startW, startH)
    setHitbox("tutorialSkip", skipX, buttonY, skipW, skipH)

    love.graphics.setColor(52, 84, 62, 0.96)
    love.graphics.rectangle("fill", startX, buttonY, startW, startH, 10, 10)
    love.graphics.setColor(154, 226, 172, 0.94)
    love.graphics.rectangle("line", startX, buttonY, startW, startH, 10, 10)
    love.graphics.setColor(232, 248, 236)
    love.graphics.printf("Start Game", startX, buttonY + 15, startW, "center")

    love.graphics.setColor(52, 60, 82, 0.96)
    love.graphics.rectangle("fill", skipX, buttonY, skipW, skipH, 10, 10)
    love.graphics.setColor(156, 176, 228, 0.94)
    love.graphics.rectangle("line", skipX, buttonY, skipW, skipH, 10, 10)
    love.graphics.setColor(228, 236, 252)
    love.graphics.printf("Skip Tutorial", skipX, buttonY + 15, skipW, "center")
end

local function drawEndScreen(title, subtitle)
    local screenW = love.graphics.getWidth()
    love.graphics.setColor(12, 16, 24, 0.95)
    love.graphics.rectangle("fill", 0, 0, screenW, love.graphics.getHeight())

    love.graphics.setColor(210, 226, 255)
    love.graphics.setFont(fonts.big)
    love.graphics.printf(title, 0, 220, screenW, "center")
    love.graphics.setFont(fonts.ui)
    love.graphics.printf(subtitle, 0, 290, screenW, "center")
    love.graphics.printf(string.format("Total Score: %d | Coins: %d", game.totalScore + game.stageScore, game.coins), 0, 330, screenW, "center")
    love.graphics.printf("Press R to restart", 0, 366, screenW, "center")

    local buttonW = 260
    local buttonH = 46
    local buttonX = math.floor((screenW - buttonW) * 0.5)
    local buttonY = 406
    setHitbox("endRestart", buttonX, buttonY, buttonW, buttonH)

    love.graphics.setColor(42, 58, 84, 0.97)
    love.graphics.rectangle("fill", buttonX, buttonY, buttonW, buttonH, 10, 10)
    love.graphics.setColor(142, 176, 228, 0.94)
    love.graphics.rectangle("line", buttonX, buttonY, buttonW, buttonH, 10, 10)
    love.graphics.setColor(228, 236, 252)
    love.graphics.setFont(fonts.small)
    love.graphics.printf("Restart Run", buttonX, buttonY + 14, buttonW, "center")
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
        love.graphics.printf("Press Enter / Space or Left Click to open shop", panelX, panelY + 170, panelW, "center")

        local buttonW = 260
        local buttonH = 42
        local buttonX = panelX + (panelW - buttonW) * 0.5
        local buttonY = panelY + 194
        setHitbox("stageConfirm", buttonX, buttonY, buttonW, buttonH)

        love.graphics.setColor(66, 96, 72, 0.96)
        love.graphics.rectangle("fill", buttonX, buttonY, buttonW, buttonH, 8, 8)
        love.graphics.setColor(176, 238, 188, pulse)
        love.graphics.rectangle("line", buttonX, buttonY, buttonW, buttonH, 8, 8)
        love.graphics.setColor(236, 251, 241, 0.98)
        love.graphics.printf("Open Shop", buttonX, buttonY + 12, buttonW, "center")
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

local function drawGameScene()
    resetUIHitboxes()

    if game.mode == "tutorial" then
        drawTutorial()
        drawFlashOverlay()
        return
    end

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

function love.load()
    patchLoveColorCompatibility()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.window.setMode(0, 0, { fullscreen = true, fullscreentype = "desktop", resizable = true, vsync = true })
    love.graphics.setBackgroundColor(8, 10, 16)
    initAudio()
    fonts.big = loadUIFont(42, true)
    fonts.title = loadUIFont(28, true)
    fonts.ui = loadUIFont(20, false)
    fonts.small = loadUIFont(16, false)
    fonts.tiny = loadUIFont(12, false)
    fonts.comboHuge = loadUIFont(74, true)
    fonts.comboLabel = loadUIFont(26, true)
    initRenderTargets()
    startRun()
    refreshShopInventory()
end

function love.resize()
    initRenderTargets()
    if game.board then
        updateBoardLayout()
    end
end

function love.mousepressed(x, y, button)
    local vx, vy = screenToVirtual(x, y)
    if not vx then
        return
    end

    if game.mode == "tutorial" then
        if button == 1 then
            if pointInRect(vx, vy, ui.hit.tutorialStart) then
                completeTutorialAndStart()
                return
            end
            if pointInRect(vx, vy, ui.hit.tutorialSkip) then
                completeTutorialAndStart()
                return
            end
        end
        return
    end

    if game.mode == "stage_clear" then
        if button == 1 then
            local data = game.stageClearData or {}
            if data.canConfirm and (pointInRect(vx, vy, ui.hit.stageConfirm) or not ui.hit.stageConfirm) then
                confirmStageClear()
            end
        end
        return
    end

    if game.mode == "shop" then
        if button ~= 1 then
            return
        end
        if pointInRect(vx, vy, ui.hit.shopReroll) then
            rerollShop()
            return
        end
        if pointInRect(vx, vy, ui.hit.shopContinue) then
            continueAfterShop()
            return
        end
        for idx, rect in ipairs(ui.hit.shopCards or {}) do
            if pointInRect(vx, vy, rect) then
                buyShopItem(idx)
                return
            end
        end
        return
    end

    if game.mode == "gameover" or game.mode == "victory" then
        if button == 1 and pointInRect(vx, vy, ui.hit.endRestart) then
            startRun()
            refreshShopInventory()
        end
        return
    end

    if game.mode ~= "play" then
        return
    end

    if button == 1 then
        if pointInRect(vx, vy, ui.hit.toolReveal) then
            game.mouseTool = "reveal"
            addMessage("Mouse Tool: Reveal", { 188, 210, 240 })
            playSfx("flag", 1.08, 0.55)
            return
        end
        if pointInRect(vx, vy, ui.hit.toolFlag) then
            game.mouseTool = "flag"
            addMessage("Mouse Tool: Flag", { 188, 210, 240 })
            playSfx("flag", 0.92, 0.55)
            return
        end
        if pointInRect(vx, vy, ui.hit.mine) then
            resolveMineAction()
            return
        end
    end

    local cx, cy = boardCellAtScreen(vx, vy)
    if not cx then
        return
    end

    if button == 1 then
        if game.mouseTool == "flag" then
            flagAt(cx, cy)
        else
            revealAt(cx, cy)
        end
    elseif button == 2 then
        flagAt(cx, cy)
    end
end

function love.keypressed(key)
    if key == "f9" then
        if currentLang == "ko" then
            currentLang = "en"
            addMessage("Language: English", { 192, 214, 255 })
        else
            currentLang = "ko"
            addMessage("Language: Korean", { 192, 214, 255 })
        end
        return
    end

    if key == "f10" then
        render.useLowRes = not render.useLowRes
        addMessage(render.useLowRes and "Low-res mode ON" or "Low-res mode OFF", { 192, 214, 255 })
        return
    end

    if key == "f11" then
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        initRenderTargets()
        if game.board then
            updateBoardLayout()
        end
        return
    end

    if key == "escape" then
        love.event.quit()
        return
    end

    if game.mode == "tutorial" then
        if key == "return" or key == "kpenter" or key == "space" then
            completeTutorialAndStart()
            return
        end
        if key == "s" then
            completeTutorialAndStart()
            return
        end
        return
    end

    if game.mode == "play" then
        if key == "space" then
            resolveMineAction()
        elseif key == "tab" then
            addMessage("Tip: number = adjacent gems. Flag likely gems, then mine.", { 190, 201, 223 })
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

    if game.mode == "play" and game.turnTimeLeft then
        game.turnTimeLeft = math.max(0, game.turnTimeLeft - dt)
        if game.turnTimeLeft <= 0 then
            failRun("Time over. Run failed.")
        end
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
    if not render.hiCanvas or not render.lowCanvas then
        initRenderTargets()
    end

    if not render.useLowRes then
        love.graphics.setCanvas()
        love.graphics.clear(8 / 255, 10 / 255, 16 / 255, 1)
        drawGameScene()
        return
    end

    love.graphics.setCanvas(render.hiCanvas)
    love.graphics.clear(8 / 255, 10 / 255, 16 / 255, 1)
    drawGameScene()

    love.graphics.setCanvas(render.lowCanvas)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        render.hiCanvas,
        0,
        0,
        0,
        render.lowW / render.virtualW,
        render.lowH / render.virtualH
    )

    love.graphics.setCanvas()
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(render.lowCanvas, render.offX, render.offY, 0, render.presentScaleX, render.presentScaleY)
end
