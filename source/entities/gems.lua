-- Gemas de experiencia: los enemigos las sueltan al morir. Se gestionan con un Object Pool
-- (mismo patron que enemy.lua y projectile.lua), para no crear basura en memoria.
local gfx = playdate.graphics

Gems = {
    HALF_SIZE = 7, -- radio para recoger la gema al tocarla (el dibujo mide unos 16 px)
    VALUE = 1,     -- experiencia que da cada gema
    POOL_SIZE = 60,
    BOUNCE_TIME = 0.35,    -- cuanto dura el saltito al aparecer (segundos)
    BOUNCE_HEIGHT = 10,    -- cuanto sube en ese salto (pixeles); es solo visual
    SPARKLE_PERIOD = 1.8,  -- cada cuantos segundos brilla cada gema
    SPARKLE_TIME = 0.24,   -- cuanto dura el brillo
    HEART_CHANCE = 0.05,   -- probabilidad de que un enemigo normal suelte un corazon (el jefe siempre lo suelta)
    HEART_HEAL = 1,        -- vida que cura un corazon
}

-- Dibujo de la gema: geometrica y simetrica (arte/herramientas/generar_gema.py). (El diamante negro,
-- gem_diamante_negro.png, y otros disenos quedaron guardados en arte/gemas/.)
local gemImage = gfx.image.new("images/gems/diamante")
local heartImage = gfx.image.new("images/gems/corazon") -- el corazon que cura: usa el mismo pool que las gemas

local function newGemObject()
    return { active = false, kind = "gem", x = 0, y = 0, value = 0, age = 0, sparkleOffset = 0 }
end

Gems.pool = Pool.new(Gems.POOL_SIZE, newGemObject)
local spawnCount = 0 -- cuantas gemas han aparecido; sirve para que no brillen todas a la vez

-- Devuelve la gema activa mas lejos del jugador (se usa cuando el pool esta lleno)
local function farthestGem()
    local farthest = nil
    local farthestDist2 = -1
    local items = Gems.pool.items
    for i = 1, #items do
        local g = items[i]
        local dx = g.x - Player.x
        local dy = g.y - Player.y
        local dist2 = dx * dx + dy * dy
        if dist2 > farthestDist2 then
            farthest = g
            farthestDist2 = dist2
        end
    end
    return farthest
end

-- Activa una gema en (x, y), el lugar donde murio el enemigo.
-- Si el pool esta lleno, reutiliza la gema mas lejana del jugador (las que quedaron olvidadas atras),
-- para que las gemas nuevas siempre aparezcan.
function Gems.spawn(x, y)
    local g = Gems.pool:acquire() or farthestGem()
    g.x = x
    g.y = y
    g.kind = "gem"
    g.value = Gems.VALUE
    g.age = 0 -- tiempo desde que aparecio: maneja el saltito y el brillo
    -- cada gema brilla en un momento distinto (0,618 reparte los turnos sin que se repitan pronto)
    spawnCount = spawnCount + 1
    g.sparkleOffset = (spawnCount * 0.618) % 1 * Gems.SPARKLE_PERIOD
end

-- Activa un corazon (cura al recogerlo) en (x, y); comparte pool con las gemas
function Gems.spawnHeart(x, y)
    local g = Gems.pool:acquire() or farthestGem()
    g.x = x
    g.y = y
    g.kind = "heart"
    g.value = Gems.HEART_HEAL
    g.age = 0
    g.sparkleOffset = 0
end

function Gems.reset()
    Gems.pool:releaseAll()
end

-- Cada gema que toca al jugador se recoge: da experiencia y desaparece. La mejora "Iman"
-- (Stats.pickupBonus) agranda el area donde se recogen.
function Gems.update(dt)
    local items = Gems.pool.items
    local pickupRadius = Player.RADIUS + Stats.pickupBonus
    for i = 1, #items do
        local g = items[i]
        if g.active then g.age = g.age + dt end
        if g.active and Collision.circles(Player.x, Player.y, pickupRadius, g.x, g.y, Gems.HALF_SIZE) then
            if g.kind == "heart" then
                Player.hp = math.min(Player.hp + g.value, Stats.maxHp())
                Sound.play("heal")
            else
                Xp.add(g.value)
                Sound.play("gem")
            end
            Gems.pool:release(g)
        end
    end
end

-- Dibuja un brillo de cuatro puntas (una cruz con borde blanco) centrado en (x, y); "size" es el
-- largo de cada punta.
local function drawSparkle(x, y, size)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(3)
    gfx.drawLine(x - size, y, x + size, y)
    gfx.drawLine(x, y - size, x, y + size)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    gfx.drawLine(x - size, y, x + size, y)
    gfx.drawLine(x, y - size, x, y + size)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x - 1, y - 1, 3, 3) -- centro blanco
end

-- Dibuja cada gema con su imagen, centrada en su posicion. El dibujo trae un borde blanco
-- para que se distinga del fondo (el pasto tiene muchos puntos negros chiquitos).
-- Al aparecer da un saltito, y cada cierto tiempo le sale un brillo en la esquina. Las dos cosas son
-- solo visuales: la gema se recoge en (g.x, g.y) desde el primer momento.
function Gems.draw()
    local w, h = gemImage:getSize()
    local items = Gems.pool.items
    for i = 1, #items do
        local g = items[i]
        if g.active then
            local screenX, screenY = Camera.toScreen(g.x, g.y)
            if g.age < Gems.BOUNCE_TIME then
                screenY = screenY - Gems.BOUNCE_HEIGHT * math.sin(math.pi * g.age / Gems.BOUNCE_TIME)
            end
            if g.kind == "heart" then
                -- el corazon late: sube y baja un par de pixeles
                local beat = math.floor(math.sin(g.age * 6) * 1.5 + 0.5)
                local heartW, heartH = heartImage:getSize()
                heartImage:draw(screenX - heartW / 2, screenY - heartH / 2 + beat)
            else
                gemImage:draw(screenX - w / 2, screenY - h / 2)
            end
            local sparkle = (g.age + g.sparkleOffset) % Gems.SPARKLE_PERIOD
            if g.kind == "gem" and sparkle < Gems.SPARKLE_TIME then
                -- el brillo crece y se achica: 0 -> 4 -> 0 pixeles
                local size = math.floor(4 * math.sin(math.pi * sparkle / Gems.SPARKLE_TIME) + 0.5)
                if size > 0 then drawSparkle(screenX + 5, screenY - 5, size) end
            end
        end
    end
    gfx.setLineWidth(1)
end
