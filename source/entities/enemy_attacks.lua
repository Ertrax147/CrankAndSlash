-- Ataques a distancia de los enemigos: las bolas del mago (EnemyAttacks.shoot) y los rayos del ojo
-- (EnemyAttacks.bolt). Las bolas viajan en linea recta; el rayo marca primero la zona donde va a caer
-- (un circulo que parpadea) y unos instantes despues golpea: asi se puede esquivar. Los dos usan pool.
local gfx = playdate.graphics

EnemyAttacks = {
    SHOT_POOL = 30,
    SHOT_SPEED = 85,      -- pixeles por segundo (mas lentas que la pistola del jugador, se pueden esquivar)
    SHOT_RADIUS = 4,
    SHOT_DAMAGE = 1,
    SHOT_LIFE = 4,        -- segundos antes de desaparecer
    BOLT_POOL = 6,
    BOLT_RADIUS = 20,     -- tamano de la zona del rayo
    BOLT_WARN = 1.0,      -- segundos de aviso antes de que caiga
    BOLT_STRIKE = 0.25,   -- segundos que se ve el rayo ya caido
    BOLT_DAMAGE = 2,
}

EnemyAttacks.shots = Pool.new(EnemyAttacks.SHOT_POOL, function()
    return { active = false, x = 0, y = 0, dx = 0, dy = 0, age = 0 }
end)
EnemyAttacks.bolts = Pool.new(EnemyAttacks.BOLT_POOL, function()
    return { active = false, x = 0, y = 0, age = 0, hit = false }
end)

function EnemyAttacks.reset()
    EnemyAttacks.shots:releaseAll()
    EnemyAttacks.bolts:releaseAll()
end

-- Lanza una bola desde (x, y) hacia el jugador
function EnemyAttacks.shoot(x, y)
    local s = EnemyAttacks.shots:acquire()
    if not s then return end
    local dx, dy = Player.x - x, Player.y - y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist == 0 then dist = 1 end
    s.x, s.y, s.dx, s.dy, s.age = x, y, dx / dist, dy / dist, 0
    Sound.play("shoot")
end

-- Lanza varias bolas a la vez desde (x, y), repartidas en abanico alrededor de la direccion al jugador
function EnemyAttacks.fan(x, y, count, spread)
    local dx, dy = Player.x - x, Player.y - y
    local base = math.atan(dy, dx)
    for i = 1, count do
        local s = EnemyAttacks.shots:acquire()
        if not s then return end
        local angle = base + (i - (count + 1) / 2) * spread
        s.x, s.y, s.dx, s.dy, s.age = x, y, math.cos(angle), math.sin(angle), 0
    end
    Sound.play("shoot")
end

-- Marca una zona de rayo donde esta el jugador AHORA; el rayo cae mas tarde, asi que si te mueves lo esquivas
function EnemyAttacks.bolt(offset)
    local b = EnemyAttacks.bolts:acquire()
    if not b then return end
    -- con "offset" cae desplazado al azar (los jefes lanzan un segundo rayo cerca del primero)
    local ox = offset and math.random(-offset, offset) or 0
    local oy = offset and math.random(-offset, offset) or 0
    b.x, b.y, b.age, b.hit = Player.x + ox, Player.y + oy, 0, false
end

function EnemyAttacks.update(dt)
    local shots = EnemyAttacks.shots.items
    for i = 1, #shots do
        local s = shots[i]
        if s.active then
            s.x = s.x + s.dx * EnemyAttacks.SHOT_SPEED * dt
            s.y = s.y + s.dy * EnemyAttacks.SHOT_SPEED * dt
            s.age = s.age + dt
            if Collision.circles(s.x, s.y, EnemyAttacks.SHOT_RADIUS, Player.x, Player.y, Player.RADIUS) then
                Player.hurt(EnemyAttacks.SHOT_DAMAGE)
                EnemyAttacks.shots:release(s)
            elseif s.age > EnemyAttacks.SHOT_LIFE then
                EnemyAttacks.shots:release(s)
            end
        end
    end
    local bolts = EnemyAttacks.bolts.items
    for i = 1, #bolts do
        local b = bolts[i]
        if b.active then
            local before = b.age
            b.age = b.age + dt
            if before < EnemyAttacks.BOLT_WARN and b.age >= EnemyAttacks.BOLT_WARN then
                Sound.play("lightning")
                Effects.shake()
            end
            -- mientras el rayo esta caido, si el jugador esta dentro de la zona, recibe dano (una vez)
            if b.age >= EnemyAttacks.BOLT_WARN and not b.hit
                and Collision.circles(b.x, b.y, EnemyAttacks.BOLT_RADIUS, Player.x, Player.y, Player.RADIUS) then
                b.hit = true
                Player.hurt(EnemyAttacks.BOLT_DAMAGE)
            end
            if b.age >= EnemyAttacks.BOLT_WARN + EnemyAttacks.BOLT_STRIKE then
                EnemyAttacks.bolts:release(b)
            end
        end
    end
end

function EnemyAttacks.draw()
    local shots = EnemyAttacks.shots.items
    for i = 1, #shots do
        local s = shots[i]
        if s.active then
            local sx, sy = Camera.toScreen(s.x, s.y)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(sx, sy, EnemyAttacks.SHOT_RADIUS + 2)
            gfx.setColor(gfx.kColorBlack)
            gfx.fillCircleAtPoint(sx, sy, EnemyAttacks.SHOT_RADIUS)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(sx - 1, sy - 1, 1) -- brillo: se distingue de las balas del jugador
        end
    end
    local bolts = EnemyAttacks.bolts.items
    for i = 1, #bolts do
        local b = bolts[i]
        if b.active then
            local bx, by = Camera.toScreen(b.x, b.y)
            gfx.setColor(gfx.kColorBlack)
            if b.age < EnemyAttacks.BOLT_WARN then
                -- aviso: el circulo parpadea cada vez mas rapido y se va cerrando
                local blinkSpeed = 4 + 10 * (b.age / EnemyAttacks.BOLT_WARN)
                if math.floor(b.age * blinkSpeed) % 2 == 0 then
                    gfx.setLineWidth(2)
                    gfx.drawCircleAtPoint(bx, by, EnemyAttacks.BOLT_RADIUS)
                    gfx.setLineWidth(1)
                    gfx.drawCircleAtPoint(bx, by, EnemyAttacks.BOLT_RADIUS * (1 - b.age / EnemyAttacks.BOLT_WARN))
                end
            else
                -- el rayo cae: columna en zigzag desde arriba de la pantalla hasta la zona, con relleno blanco
                gfx.setColor(gfx.kColorWhite)
                gfx.fillCircleAtPoint(bx, by, EnemyAttacks.BOLT_RADIUS)
                gfx.setColor(gfx.kColorBlack)
                gfx.drawCircleAtPoint(bx, by, EnemyAttacks.BOLT_RADIUS)
                local px, py = bx, by
                local seed = math.floor(b.age * 30)
                gfx.setLineWidth(3)
                for step = 1, 8 do
                    local nx = bx + ((seed * 7 + step * 13) % 17) - 8
                    local ny = by - step * 30
                    gfx.drawLine(px, py, nx, ny)
                    px, py = nx, ny
                end
                gfx.setLineWidth(1)
            end
        end
    end
end
