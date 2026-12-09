-- Proyectil de la pistola: viaja en linea recta. Se gestiona con un Object Pool
-- (mismo patron que enemy.lua), para no crear basura en memoria.
local gfx = playdate.graphics

Projectile = {
    RADIUS = 3,
    SPEED = 220, -- pixeles por segundo
    DAMAGE = 1,
    POOL_SIZE = 20,
    BULLET_FRONT = 3,  -- cuanto sobresale la bala hacia adelante de su centro (pixeles)
    BULLET_BACK = 4,   -- y hacia atras
    TRAIL_LENGTH = 9,  -- largo de la estela que deja detras
}

local function newProjectileObject()
    return { active = false, x = 0, y = 0, dx = 0, dy = 0 }
end

Projectile.pool = Pool.new(Projectile.POOL_SIZE, newProjectileObject)

-- Activa un proyectil en (x, y) viajando en linea recta hacia (targetX, targetY).
-- Guarda la direccion como un vector normalizado (dx, dy), no el punto de destino,
-- para que el proyectil siga de largo aunque el objetivo se mueva o desaparezca.
function Projectile.spawn(x, y, targetX, targetY)
    local p = Projectile.pool:acquire()
    if not p then return end -- pool lleno: no se dispara

    local dx = targetX - x
    local dy = targetY - y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist == 0 then dist = 1 end

    p.x = x
    p.y = y
    p.dx = dx / dist
    p.dy = dy / dist
end

function Projectile.reset()
    Projectile.pool:releaseAll()
end

-- Mueve cada proyectil activo en linea recta; se libera al salir de lo que se ve en pantalla
-- (comparando contra la camara, no contra el mundo, que ahora es infinito)
function Projectile.update(dt)
    local items = Projectile.pool.items
    for i = 1, #items do
        local p = items[i]
        if p.active then
            p.x = p.x + p.dx * Projectile.SPEED * dt
            p.y = p.y + p.dy * Projectile.SPEED * dt
            local screenX, screenY = Camera.toScreen(p.x, p.y)
            if screenX < 0 or screenX > Config.SCREEN_W or screenY < 0 or screenY > Config.SCREEN_H then
                Projectile.pool:release(p)
            end
        end
    end
end

-- Dibuja cada bala como un trazo corto y grueso que apunta hacia donde viaja (con borde blanco, para
-- que se vea sobre cualquier fondo) y, detras, una estela fina. La colision sigue siendo un circulo
-- de radio RADIUS en (p.x, p.y), que queda en el cuerpo de la bala.
function Projectile.draw()
    local items = Projectile.pool.items
    for i = 1, #items do
        local p = items[i]
        if p.active then
            local screenX, screenY = Camera.toScreen(p.x, p.y)
            local headX = screenX + p.dx * Projectile.BULLET_FRONT
            local headY = screenY + p.dy * Projectile.BULLET_FRONT
            local tailX = screenX - p.dx * Projectile.BULLET_BACK
            local tailY = screenY - p.dy * Projectile.BULLET_BACK
            local trailX = tailX - p.dx * Projectile.TRAIL_LENGTH
            local trailY = tailY - p.dy * Projectile.TRAIL_LENGTH
            -- borde blanco de todo (bala y estela), y encima lo negro
            gfx.setColor(gfx.kColorWhite)
            gfx.setLineWidth(5)
            gfx.drawLine(tailX, tailY, headX, headY)
            gfx.setLineWidth(3)
            gfx.drawLine(trailX, trailY, tailX, tailY)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(3)
            gfx.drawLine(tailX, tailY, headX, headY)
            gfx.setLineWidth(1)
            gfx.drawLine(trailX, trailY, tailX, tailY)
        end
    end
    gfx.setLineWidth(1)
end
