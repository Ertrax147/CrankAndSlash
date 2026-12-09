-- Pistola: dispara sola cada cierto tiempo hacia el enemigo mas cercano. Se dibuja junto al
-- personaje, apuntando al enemigo; al disparar retrocede un poco y suelta un fogonazo.
local gfx = playdate.graphics

Ranged = {
    BASE_COOLDOWN = 1.2, -- segundos entre disparos sin energia
    MIN_COOLDOWN = 0.4,  -- segundos entre disparos con energia llena (antes 0.2, era demasiado fuerte)
    GUN_DISTANCE = 23,   -- a cuantos pixeles del centro del personaje se dibuja la pistola (fuera de su cuerpo, para no taparlo)
    MUZZLE_LENGTH = 8,   -- del centro de la pistola a la punta del canon (de ahi salen las balas)
    TURN_SPEED = 14,     -- que tan rapido gira el dibujo hacia el enemigo (radianes por segundo)
    FLASH_TIME = 0.07,   -- cuanto dura el fogonazo
    RECOIL = 3,          -- cuantos pixeles retrocede la pistola al disparar
    MAX_LEVEL = 3,       -- nivel maximo (las mejoras "Pistola +" lo suben)
    SPREAD = 0.2,        -- separacion entre balas del mismo disparo (radianes, unos 11 grados)
}

-- La pistola ya viene dibujada en 32 angulos (arte/herramientas/generar_pistola.py): girar un dibujo
-- chico de 1-bit mientras se juega lo deja con pixeles rotos. El cuadro 1 apunta a la derecha y los
-- siguientes giran en el sentido del reloj; los que apuntan a la izquierda ya vienen volteados.
local gunFrames = gfx.imagetable.new("images/weapons/pistola")
local GUN_FRAME_COUNT = 32
local TAU = 2 * math.pi

-- La pistola empieza apagada: el jugador la consigue como una mejora al subir de nivel
-- (Upgrades), que enciende Ranged.unlocked.
Ranged.startUnlocked = false -- true: la partida empieza con la pistola (la pantalla de pruebas lo puede cambiar)

function Ranged.reset()
    Ranged.cooldown = 0
    Ranged.unlocked = Ranged.startUnlocked
    Ranged.level = 1     -- sube con la mejora "Pistola +": una bala mas por disparo en cada nivel
    Ranged.aimX = 1  -- hacia donde apunta la pistola (vector de largo 1)
    Ranged.aimY = 0
    Ranged.drawAngle = 0 -- angulo con que se dibuja la pistola (radianes); persigue a la punteria
    Ranged.flash = 0 -- tiempo que le queda al fogonazo (0 = no se ve)
end

function Ranged.update(dt)
    if not Ranged.unlocked then return end

    if Ranged.flash > 0 then Ranged.flash = math.max(0, Ranged.flash - dt) end
    Ranged.cooldown = Ranged.cooldown - dt

    -- la pistola sigue al enemigo mas cercano todo el tiempo, no solo al disparar
    local target = Enemy.closest(Player.x, Player.y)
    if not target then return end
    local dx = target.x - Player.x
    local dy = target.y - Player.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > 0 then
        Ranged.aimX = dx / dist
        Ranged.aimY = dy / dist
    end
    -- el dibujo gira hacia la punteria por el camino mas corto, sin saltar de golpe al cambiar de
    -- enemigo. Es solo visual: las balas salen siempre hacia el enemigo.
    local diff = (math.atan(Ranged.aimY, Ranged.aimX) - Ranged.drawAngle + math.pi) % TAU - math.pi
    local maxTurn = Ranged.TURN_SPEED * dt
    if diff > maxTurn then diff = maxTurn elseif diff < -maxTurn then diff = -maxTurn end
    Ranged.drawAngle = (Ranged.drawAngle + diff) % TAU

    if Ranged.cooldown > 0 then return end
    -- la bala sale de la punta del canon y sigue la direccion en que apunta la pistola. El destino
    -- se calcula desde la punta (no es el enemigo): asi, si el enemigo esta pegado al jugador, la
    -- bala igual sale hacia adelante.
    -- Si el enemigo esta mas cerca que la punta del canon, la bala nace sobre el: si naciera en la
    -- punta quedaria detras del enemigo y nunca le pegaria.
    local reach = math.min(Ranged.GUN_DISTANCE + Ranged.MUZZLE_LENGTH, dist)
    local muzzleX = Player.x + Ranged.aimX * reach
    local muzzleY = Player.y + Ranged.aimY * reach
    -- una bala por nivel, repartidas en abanico alrededor de la punteria (la del medio va derecho)
    for shot = 1, Ranged.level do
        local turn = (shot - (Ranged.level + 1) / 2) * Ranged.SPREAD
        local cosT, sinT = math.cos(turn), math.sin(turn)
        local dirX = Ranged.aimX * cosT - Ranged.aimY * sinT
        local dirY = Ranged.aimX * sinT + Ranged.aimY * cosT
        Projectile.spawn(muzzleX, muzzleY, muzzleX + dirX, muzzleY + dirY)
    end
    Ranged.flash = Ranged.FLASH_TIME
    Sound.play("shoot")
    -- igual que Weapon.update: mas energia, menos espera entre disparos
    Ranged.cooldown = (Ranged.BASE_COOLDOWN - (Ranged.BASE_COOLDOWN - Ranged.MIN_COOLDOWN) * Energy.ratio()) / Stats.fireRateMult
end

-- Dibuja la pistola junto al personaje, girada hacia donde apunta, y el fogonazo en la punta del
-- canon mientras dura (unas lineas en abanico con un centro blanco).
function Ranged.draw()
    if not Ranged.unlocked then return end

    local recoil = Ranged.flash > 0 and Ranged.RECOIL or 0
    local distance = Ranged.GUN_DISTANCE - recoil
    local dirX, dirY = math.cos(Ranged.drawAngle), math.sin(Ranged.drawAngle)
    local screenX, screenY = Camera.toScreen(Player.x + dirX * distance, Player.y + dirY * distance)
    -- el cuadro de la tabla mas cercano al angulo actual
    local frame = math.floor(Ranged.drawAngle / TAU * GUN_FRAME_COUNT + 0.5) % GUN_FRAME_COUNT + 1
    local image = gunFrames:getImage(frame)
    local w, h = image:getSize()
    image:draw(math.floor(screenX - w / 2 + 0.5), math.floor(screenY - h / 2 + 0.5))

    if Ranged.flash > 0 then
        local reach = Ranged.GUN_DISTANCE + Ranged.MUZZLE_LENGTH
        local tipX, tipY = Camera.toScreen(Player.x + Ranged.aimX * reach, Player.y + Ranged.aimY * reach)
        local aimAngle = math.atan(Ranged.aimY, Ranged.aimX)
        gfx.setLineWidth(1)
        for i = -2, 2 do
            local a = aimAngle + i * 0.45
            local length = i == 0 and 9 or (math.abs(i) == 1 and 7 or 4) -- mas largo al centro
            local endX, endY = tipX + math.cos(a) * length, tipY + math.sin(a) * length
            gfx.setColor(gfx.kColorWhite)
            gfx.setLineWidth(3)
            gfx.drawLine(tipX, tipY, endX, endY)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(1)
            gfx.drawLine(tipX, tipY, endX, endY)
        end
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(tipX, tipY, 3)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(tipX, tipY, 3)
    end
end
