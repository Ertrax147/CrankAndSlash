-- Descarga de la manivela: cuando la energia esta casi llena, el boton B la suelta toda de golpe en
-- una onda electrica que golpea a todos los enemigos cercanos y los empuja hacia afuera. La barra
-- vuelve a cero, asi que hay que decidir: gastarla ahora o mantenerla para que las armas vayan mas rapido.
local gfx = playdate.graphics

Discharge = {
    COOLDOWN = 12,      -- segundos de espera entre una descarga y la siguiente
    startUnlocked = false, -- si la partida empieza con la descarga (normalmente es una mejora que se elige)
    MIN_RATIO = 0.95,   -- energia minima (0 a 1) para poder soltarla
    RADIUS = 100,       -- hasta donde llega la onda (pixeles)
    DAMAGE = 6,         -- vida que le quita a cada enemigo (se multiplica por Stats.damageMult)
    KNOCKBACK = 40,     -- cuanto empuja a los enemigos hacia afuera (no empuja al jefe)
    SHIELD_TIME = 0.6,  -- segundos que el jugador no recibe dano despues de soltarla
    TIME = 0.4,         -- cuanto dura el dibujo de la onda
    SPOKES = 8,         -- rayos en zigzag que salen del jugador
    SEGMENTS = 4,       -- tramos de cada rayo
    JITTER = 7,         -- cuanto se desvia cada quiebre (pixeles)
}

function Discharge.reset()
    Discharge.unlocked = Discharge.startUnlocked -- true cuando el jugador ya tiene la mejora "Descarga"
    Discharge.cooldown = 0 -- segundos que faltan para poder usarla otra vez
    Discharge.timer = 0    -- tiempo que le queda al dibujo de la onda (0 = no se ve)
    Discharge.count = 0    -- cuantas descargas van; da forma distinta a los rayos de cada una
end

-- true si hay energia suficiente para soltarla (el HUD lo usa para avisar)
function Discharge.ready()
    return Discharge.unlocked and Discharge.cooldown <= 0 and Energy.ratio() >= Discharge.MIN_RATIO
end

-- Suelta la descarga: golpea y empuja a los enemigos dentro del radio, vacia la energia y da un
-- instante de proteccion.
local function release()
    Energy.value = 0
    Discharge.cooldown = Discharge.COOLDOWN
    Discharge.timer = Discharge.TIME
    Discharge.count = Discharge.count + 1
    Sound.play("discharge")
    Player.invuln = math.max(Player.invuln, Discharge.SHIELD_TIME)
    Effects.shake()

    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active then
            local dx = e.x - Player.x
            local dy = e.y - Player.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist <= Discharge.RADIUS + e.def.RADIUS then
                -- la direccion se calcula antes del golpe: si el enemigo muere, vuelve al pool
                local dirX, dirY = 1, 0
                if dist > 0 then dirX, dirY = dx / dist, dy / dist end
                local boss = e.def.BOSS
                Combat.hurtEnemy(e, Discharge.DAMAGE * Stats.damageMult)
                if e.active and not boss then
                    e.x = e.x + dirX * Discharge.KNOCKBACK
                    e.y = e.y + dirY * Discharge.KNOCKBACK
                end
            end
        end
    end
end

function Discharge.update(dt)
    if Discharge.timer > 0 then Discharge.timer = math.max(0, Discharge.timer - dt) end
    if Discharge.cooldown > 0 then Discharge.cooldown = math.max(0, Discharge.cooldown - dt) end
    if Discharge.ready() and playdate.buttonJustPressed(playdate.kButtonB) then
        release()
    end
end

-- Numero entre 0 y 1 que depende solo de a, b y c (igual que en player.lua: no se usa math.random
-- para no alterar el azar del resto del juego)
local function noise(a, b, c)
    local v = math.sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453
    return v - math.floor(v)
end

-- Dibuja una linea negra con borde blanco
local function drawOutlined(x0, y0, x1, y1, width)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(width + 2)
    gfx.drawLine(x0, y0, x1, y1)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(width)
    gfx.drawLine(x0, y0, x1, y1)
end

-- Dibuja la onda: un destello en el centro, un anillo que se abre hasta el radio y rayos en zigzag
-- que salen del jugador. Los rayos desaparecen antes que el anillo.
function Discharge.draw()
    if Discharge.timer <= 0 then return end
    local progress = 1 - Discharge.timer / Discharge.TIME -- 0 al soltarla, 1 al apagarse
    local centerX, centerY = Camera.toScreen(Player.x, Player.y)
    local radius = Discharge.RADIUS * progress ^ 0.6

    -- anillo
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(4)
    gfx.drawCircleAtPoint(centerX, centerY, radius)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(centerX, centerY, radius)

    -- rayos
    if progress < 0.7 then
        for i = 1, Discharge.SPOKES do
            local angle = (i / Discharge.SPOKES) * 2 * math.pi + noise(i, 1, Discharge.count) * 0.4
            local perpX, perpY = -math.sin(angle), math.cos(angle)
            local startRadius = radius * 0.25
            local x, y = centerX + math.cos(angle) * startRadius, centerY + math.sin(angle) * startRadius
            for k = 1, Discharge.SEGMENTS do
                local along = startRadius + (radius - startRadius) * k / Discharge.SEGMENTS
                local offset = (noise(i, k + 1, Discharge.count) - 0.5) * 2 * Discharge.JITTER
                if k == Discharge.SEGMENTS then offset = 0 end
                local nextX = centerX + math.cos(angle) * along + perpX * offset
                local nextY = centerY + math.sin(angle) * along + perpY * offset
                drawOutlined(x, y, nextX, nextY, 2)
                x, y = nextX, nextY
            end
        end
    end

    -- destello del centro
    gfx.setLineWidth(1)
    local flash = 14 * (1 - progress)
    if flash > 1 then
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(centerX, centerY, flash)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(centerX, centerY, flash)
    end
end
