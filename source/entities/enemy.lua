-- Enemigos: persiguen al jugador. Cada uno tiene un tipo (EnemyTypes) con su tamano, velocidad,
-- vida y dano. Se gestionan con un Object Pool.
local gfx = playdate.graphics

Enemy = {
    POOL_SIZE = 70, -- mas que antes: en las rondas altas aparecen muchos mas enemigos a la vez
    -- Elites: de vez en cuando un enemigo normal sale mas fuerte, con un anillo alrededor
    ELITE_MIN_LEVEL = 3,     -- desde que ronda pueden aparecer
    ELITE_CHANCE_STEP = 0.012, -- cuanto sube su probabilidad en cada ronda
    ELITE_MAX_CHANCE = 0.1,  -- y hasta donde llega (uno de cada 10 como mucho)
    ELITE_HP_EXTRA = 3,      -- su vida es la base x (escala de la ronda + 3): se SUMA, no se multiplica, para que no crezca sin control
    ELITE_SPEED_MULT = 1.0,  -- misma velocidad que uno normal (con mas, un elite rapido se pega al jugador y no se puede matar)
    ELITE_GEMS = 3,          -- sueltan 3 gemas en vez de 1
    -- Hordas: de golpe aparecen muchos enemigos juntos, en fila, desde un lado de la pantalla
    HORDE_BASE = 8,          -- cuantos en la primera horda
    HORDE_PER_LEVEL = 2,     -- cuantos mas por cada ronda
    HORDE_MAX = 22,          -- tope de enemigos por horda
}

local function newEnemyObject()
    local hitTimers = {} -- cuanto falta para que cada arma que gira pueda volver a golpearlo (ver Weapon.MAX)
    for i = 1, Weapon.MAX do hitTimers[i] = 0 end
    return { active = false, x = 0, y = 0, hp = 0, maxHp = 1, prevHp = 0, flash = 0, elite = false, attackTimer = 0, attackCount = 0, charge = "walk", chargeTimer = 0, chargeDX = 0, chargeDY = 0, hitTimers = hitTimers, lastWhipSwing = 0, animTimer = 0, def = EnemyTypes.LIST[1] }
end

-- Los dos cuadros de animacion de cada tipo, cargados una sola vez: frames[tipo][1] y frames[tipo][2]
local frames = {}
local function loadFrames(t)
    local one, two = gfx.image.new(t.SPRITE .. "_1"), gfx.image.new(t.SPRITE .. "_2")
    if t.SCALE then
        -- los jefes que reusan el dibujo de otro enemigo lo usan ampliado
        one, two = one:scaledImage(t.SCALE), two:scaledImage(t.SCALE)
    end
    frames[t] = { one, two }
end
for i = 1, #EnemyTypes.LIST do
    loadFrames(EnemyTypes.LIST[i])
end
for i = 1, #EnemyTypes.BOSSES do
    loadFrames(EnemyTypes.BOSSES[i]) -- los jefes no estan en LIST, pero tambien tienen sus dibujos
end

Enemy.pool = Pool.new(Enemy.POOL_SIZE, newEnemyObject)

-- Elige un tipo de enemigo al azar entre los que ya pueden aparecer en este nivel de dificultad
-- (MIN_ROUND), con mas probabilidad para los de mayor WEIGHT.
local function pickType()
    local level = Difficulty.level()
    local total = 0
    for i = 1, #EnemyTypes.LIST do
        local t = EnemyTypes.LIST[i]
        if level >= t.MIN_ROUND then total = total + t.WEIGHT end
    end
    local roll = math.random(total)
    local accumulated = 0
    for i = 1, #EnemyTypes.LIST do
        local t = EnemyTypes.LIST[i]
        if level >= t.MIN_ROUND then
            accumulated = accumulated + t.WEIGHT
            if roll <= accumulated then return t end
        end
    end
end

-- Deja un enemigo recien tomado del pool listo para empezar: su tipo, su vida (mayor en las rondas
-- altas) y todos sus campos reiniciados (el pool reutiliza los objetos).
local function activate(e, def)
    e.def = def
    e.hp = def.HP * Difficulty.hpMult()
    e.maxHp = e.hp -- para dibujar la barra de vida del jefe
    for i = 1, Weapon.MAX do e.hitTimers[i] = 0 end
    e.lastWhipSwing = 0 -- ningun golpe de latigo lo ha tocado todavia
    e.prevHp = e.hp
    e.flash = 0
    e.elite = false
    e.attackCount = 0
    e.charge = "walk" -- estado de la embestida: walk, windup, dash o rest
    e.chargeTimer = 0
    e.attackTimer = (def.ATTACK_COOLDOWN or 0) * (0.5 + math.random()) -- el primer ataque tarda un poco, distinto en cada uno
    e.animTimer = math.random() * def.ANIM_TIME * 2 -- empieza en un punto al azar, asi no aletean todos igual
end

-- Activa un enemigo del tipo "def" en un borde aleatorio de lo que se ve en pantalla,
-- calculado alrededor de la camara (no de un borde fijo, el mundo es infinito).
local function spawnOfType(def)
    local e = Enemy.pool:acquire()
    if not e then return end -- pool lleno: no aparece mas por ahora

    local r = def.RADIUS
    -- math.random(m, n) necesita enteros; Camera.x/y son decimales, por eso el floor
    local left = math.floor(Camera.x - Config.SCREEN_W / 2)
    local right = math.floor(Camera.x + Config.SCREEN_W / 2)
    local top = math.floor(Camera.y - Config.SCREEN_H / 2)
    local bottom = math.floor(Camera.y + Config.SCREEN_H / 2)

    local side = math.random(4)
    if side == 1 then
        e.x = math.random(left, right); e.y = top - r
    elseif side == 2 then
        e.x = math.random(left, right); e.y = bottom + r
    elseif side == 3 then
        e.x = left - r; e.y = math.random(top, bottom)
    else
        e.x = right + r; e.y = math.random(top, bottom)
    end
    activate(e, def)
    -- de vez en cuando, un enemigo normal sale elite
    local level = Difficulty.level()
    if not def.BOSS and not def.NO_ELITE and level >= Enemy.ELITE_MIN_LEVEL then
        local chance = math.min(Enemy.ELITE_MAX_CHANCE, Enemy.ELITE_CHANCE_STEP * (level - 1))
        if math.random() < chance then
            e.elite = true
            e.hp = def.HP * (Difficulty.hpMult() + Enemy.ELITE_HP_EXTRA)
            e.maxHp = e.hp
            e.prevHp = e.hp
        end
    end
end

-- Hace aparecer un enemigo normal, de un tipo elegido segun la ronda
function Enemy.spawn()
    spawnOfType(pickType())
end

-- Hace aparecer una horda: muchos enemigos rapidos (murcielagos) en fila, justo afuera de un lado
-- de la pantalla. Cuantos hay depende de la ronda.
function Enemy.spawnHorde()
    local def = Difficulty.level() >= EnemyTypes.MURCIELAGO.MIN_ROUND and EnemyTypes.MURCIELAGO or EnemyTypes.FANTASMA
    local count = math.min(Enemy.HORDE_MAX, Enemy.HORDE_BASE + Enemy.HORDE_PER_LEVEL * Difficulty.level())
    local left = Camera.x - Config.SCREEN_W / 2
    local right = Camera.x + Config.SCREEN_W / 2
    local top = Camera.y - Config.SCREEN_H / 2
    local bottom = Camera.y + Config.SCREEN_H / 2
    local side = math.random(4)
    for i = 1, count do
        local e = Enemy.pool:acquire()
        if not e then return end
        local along = (i - 0.5) / count
        local stagger = (i % 2) * 12 -- alternados en dos filas, para que no sea una linea perfecta
        if side == 1 then
            e.x = left + along * (right - left); e.y = top - def.RADIUS - stagger
        elseif side == 2 then
            e.x = left + along * (right - left); e.y = bottom + def.RADIUS + stagger
        elseif side == 3 then
            e.x = left - def.RADIUS - stagger; e.y = top + along * (bottom - top)
        else
            e.x = right + def.RADIUS + stagger; e.y = top + along * (bottom - top)
        end
        activate(e, def)
    end
end

-- Tipo de jefe que toca en el nivel actual
function Enemy.bossDef()
    -- cada jefe (cada Difficulty.BOSS_EVERY rondas) es distinto: se turnan en el orden de EnemyTypes.BOSSES
    local number = math.floor(Difficulty.level() / Difficulty.BOSS_EVERY)
    local index = (math.max(number, 1) - 1) % #EnemyTypes.BOSSES + 1
    return EnemyTypes.BOSSES[index]
end

-- Hace aparecer al jefe (se llama al empezar una ronda de jefe)
function Enemy.spawnBoss()
    spawnOfType(Enemy.bossDef())
end

function Enemy.reset()
    Enemy.pool:releaseAll()
end

-- Quita a los enemigos normales pero deja al jefe: asi, si no lo matas dentro de la ronda,
-- sigue persiguiendote en la siguiente.
function Enemy.clearNormals()
    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active and not e.def.BOSS then
            Enemy.pool:release(e)
        end
    end
end

-- true si hay un jefe vivo (para no hacer aparecer otro mientras el anterior sigue)
function Enemy.bossAlive()
    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active and e.def.BOSS then return true end
    end
    return false
end

-- Devuelve el enemigo activo mas cercano al punto (x, y), o nil si no hay ninguno.
-- Compara distancias al cuadrado para evitar raices cuadradas innecesarias.
function Enemy.closest(x, y)
    local items = Enemy.pool.items
    local best = nil
    local bestDist = nil
    for i = 1, #items do
        local e = items[i]
        if e.active then
            local dx = e.x - x
            local dy = e.y - y
            local dist = dx * dx + dy * dy
            if not bestDist or dist < bestDist then
                bestDist = dist
                best = e
            end
        end
    end
    return best
end

function Enemy.update(dt)
    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active then
            local dx = Player.x - e.x
            local dy = Player.y - e.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 0 then
                local dirX = dx / dist
                local dirY = dy / dist
                local keep = e.def.KEEP_DISTANCE
                if keep then
                    -- enemigo a distancia: se acerca hasta KEEP_DISTANCE, y si el jugador se le acerca mucho, retrocede
                    if dist < keep * 0.7 then dirX, dirY = -dirX, -dirY
                    elseif dist < keep then dirX, dirY = 0, 0 end
                end
                if e.def.WOBBLE then
                    -- zigzag: se suma un empuje hacia un lado (perpendicular a la direccion al jugador)
                    -- que cambia de lado con el tiempo; animTimer parte distinto en cada enemigo
                    local sway = math.sin(e.animTimer * e.def.WOBBLE_SPEED) * e.def.WOBBLE
                    dirX, dirY = dirX - dirY * sway, dirY + dirX * sway
                end
                local speed = e.def.SPEED * (e.elite and Enemy.ELITE_SPEED_MULT or 1)
                local c = e.def.CHARGE
                if c then
                    -- embestida: caminar -> frenar y marcar la direccion (windup) -> lanzarse (dash) -> descansar (rest)
                    if e.charge == "walk" then
                        local screenX, screenY = Camera.toScreen(e.x, e.y)
                        local visible = screenX > 0 and screenX < Config.SCREEN_W and screenY > 0 and screenY < Config.SCREEN_H
                        if dist < c.TRIGGER and visible then
                            e.charge, e.chargeTimer = "windup", c.WINDUP
                        end
                    elseif e.charge == "windup" then
                        speed = 0
                        e.chargeDX, e.chargeDY = dirX, dirY -- sigue al jugador hasta el ultimo momento
                        e.chargeTimer = e.chargeTimer - dt
                        if e.chargeTimer <= 0 then e.charge, e.chargeTimer = "dash", c.DASH_TIME end
                    elseif e.charge == "dash" then
                        speed = c.DASH_SPEED
                        dirX, dirY = e.chargeDX, e.chargeDY
                        e.chargeTimer = e.chargeTimer - dt
                        if e.chargeTimer <= 0 then e.charge, e.chargeTimer = "rest", c.REST end
                    else
                        speed = 0
                        e.chargeTimer = e.chargeTimer - dt
                        if e.chargeTimer <= 0 then e.charge = "walk" end
                    end
                end
                e.x = e.x + dirX * speed * dt
                e.y = e.y + dirY * speed * dt
            end
            if e.def.ATTACK then
                -- ataca cada ATTACK_COOLDOWN segundos, pero solo si ya se ve en pantalla
                e.attackTimer = e.attackTimer - dt
                if e.attackTimer <= 0 then
                    local screenX, screenY = Camera.toScreen(e.x, e.y)
                    if screenX > 0 and screenX < Config.SCREEN_W and screenY > 0 and screenY < Config.SCREEN_H then
                        e.attackTimer = e.def.ATTACK_COOLDOWN / Difficulty.attackSpeedMult() -- mas seguido en rondas altas
                        e.attackCount = e.attackCount + 1
                        local kind = e.def.ATTACK
                        if kind == "mixed" then kind = (e.attackCount % 2 == 1) and "fan" or "bolt" end
                        if kind == "shoot" then EnemyAttacks.fan(e.x, e.y, Difficulty.shotCount(), 0.3)
                        elseif kind == "beam" then
                            local count = Difficulty.beamCount()
                            for k = 1, count do
                                EnemyAttacks.beam(e.x, e.y, (k - (count + 1) / 2) * 0.5)
                            end
                        elseif kind == "fan" then EnemyAttacks.fan(e.x, e.y, e.def.FAN_COUNT, e.def.FAN_SPREAD)
                        else
                            EnemyAttacks.bolt()
                            if e.def.BOSS then EnemyAttacks.bolt(60) end -- los jefes sueltan un segundo rayo cerca
                        end
                    end
                end
            end
            for i = 1, Weapon.MAX do
                if e.hitTimers[i] > 0 then e.hitTimers[i] = e.hitTimers[i] - dt end
            end
            -- si perdio vida desde el cuadro anterior, destella un momento (efecto opcional, ver Effects)
            if e.hp < e.prevHp then e.flash = Effects.HIT_FLASH_TIME end
            e.prevHp = e.hp
            if e.flash > 0 then e.flash = e.flash - dt end
            e.animTimer = e.animTimer + dt
        end
    end
end

-- Dibuja cada enemigo con su dibujo, centrado en su posicion. Alterna entre los dos cuadros de
-- su tipo cada ANIM_TIME segundos (por eso los fantasmas "flotan" y los murcielagos aletean).
-- Los dibujos traen un borde blanco para distinguirse del fondo. La colision sigue siendo un
-- circulo de tamano RADIUS, aunque el dibujo sea mas grande o de otra forma.
local function drawEnemy(e)
    local screenX, screenY = Camera.toScreen(e.x, e.y)
    local frameNumber = math.floor(e.animTimer / e.def.ANIM_TIME) % 2 + 1
    local image = frames[e.def][frameNumber]
    local w, h = image:getSize()
    local flashing = Effects.enabled and e.flash > 0
    if flashing then gfx.setImageDrawMode(gfx.kDrawModeFillBlack) end -- silueta negra mientras destella
    image:draw(screenX - w / 2, screenY - h / 2)
    if flashing then gfx.setImageDrawMode(gfx.kDrawModeCopy) end
    if e.elite then
        -- anillo que late alrededor del elite
        local ring = math.max(w, h) / 2 + 2 + math.floor(math.sin(e.animTimer * 8) + 1)
        gfx.setColor(gfx.kColorWhite)
        gfx.setLineWidth(4)
        gfx.drawCircleAtPoint(screenX, screenY, ring)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(screenX, screenY, ring)
        gfx.setLineWidth(1)
    end
    if e.charge == "windup" then
        -- aviso de embestida: linea de puntos hacia donde se va a lanzar (parpadea) y un signo de exclamacion
        local c = e.def.CHARGE
        local length = c.DASH_SPEED * c.DASH_TIME
        gfx.setColor(gfx.kColorBlack)
        if math.floor(e.chargeTimer * 10) % 2 == 0 then
            for d = 20, length, 12 do
                gfx.fillCircleAtPoint(screenX + e.chargeDX * d, screenY + e.chargeDY * d, 2)
            end
        end
        gfx.drawText("!", screenX - 2, screenY - h / 2 - 16)
    end
    if e.def.BOSS then
        -- barra de vida del jefe, encima de su dibujo: se vacia a medida que le pegas
        local barW, barH = 40, 5
        local barX = screenX - barW / 2
        local barY = screenY - h / 2 - barH - 3
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(barX - 1, barY - 1, barW + 2, barH + 2)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawRect(barX, barY, barW, barH)
        gfx.fillRect(barX, barY, barW * math.max(0, e.hp) / e.maxHp, barH)
    end
end

-- El jefe se dibuja en una segunda pasada, para que quede siempre encima de los demas enemigos
-- (si no, segun su lugar en el pool, otros enemigos lo taparian y se perderia entre ellos).
function Enemy.draw()
    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active and not e.def.BOSS then drawEnemy(e) end
    end
    for i = 1, #items do
        local e = items[i]
        if e.active and e.def.BOSS then drawEnemy(e) end
    end
end
