-- Combate: revisa las colisiones y aplica el dano
-- El tamano (RADIUS) y el dano por contacto (DAMAGE) de cada enemigo vienen de su tipo: e.def
Combat = {}

-- Se llama cuando un enemigo se queda sin vida: suelta gemas donde murio y vuelve al pool.
-- Los enemigos normales sueltan 1; el jefe suelta varias (def.GEMS), repartidas alrededor.
local function killEnemy(e)
    local count = e.def.GEMS or (e.elite and Enemy.ELITE_GEMS) or 1
    for i = 1, count do
        if count == 1 then
            Gems.spawn(e.x, e.y)
        else
            Gems.spawn(e.x + math.random(-24, 24), e.y + math.random(-24, 24))
        end
    end
    Effects.puff(e.x, e.y)
    -- algunos sueltan ademas un corazon (el jefe y los elite, mas seguido)
    local heartChance = (e.elite and 3 or 1) * Gems.HEART_CHANCE
    if e.def.BOSS or math.random() < heartChance then Gems.spawnHeart(e.x, e.y) end
    Game.kills = Game.kills + 1
    Sound.play("kill")
    Enemy.pool:release(e)
end

-- Quita vida a un enemigo desde fuera del combate normal (la usa el arma "Rayo", que golpea al
-- instante, sin zona de dano). Si se queda sin vida, muere y suelta sus gemas como siempre.
function Combat.hurtEnemy(e, amount)
    e.hp = e.hp - amount
    if e.hp <= 0 then
        killEnemy(e)
    end
end

function Combat.update()
    local items = Enemy.pool.items
    for i = 1, #items do
        local e = items[i]
        if e.active then
            -- armas que giran vs enemigo: recorre las armas del jugador (Weapon.list) y, de cada una, los
            -- circulos de su zona de dano (w.hits); si alguno toca a este enemigo, le pega. Cada arma
            -- tiene su propio temporizador en el enemigo (e.hitTimers[w.id]): asi un arma no le pega todos
            -- los cuadros mientras lo toca (ni una espada larga varias veces en un solo barrido), y dos
            -- armas distintas pueden golpearlo casi a la vez sin anularse.
            for j = 1, #Weapon.list do
                local w = Weapon.list[j]
                if e.active and e.hitTimers[w.id] <= 0 then
                    for k = 1, #w.hits do
                        local hit = w.hits[k]
                        if Collision.circles(hit.x, hit.y, hit.r, e.x, e.y, e.def.RADIUS) then
                            e.hp = e.hp - w.def.DAMAGE * Stats.damageMult * Stats.meleeMult
                            e.hitTimers[w.id] = w.def.HIT_COOLDOWN
                            if e.hp <= 0 then
                                killEnemy(e)
                            end
                            break
                        end
                    end
                end
            end
            -- latigo vs enemigo: cada golpe del latigo (Whip.swingId) le pega una sola vez a cada enemigo,
            -- aunque lo toque varios frames mientras se estira. No usa e.hitTimers, que es de las armas
            -- que giran, asi el latigo y la espada no se anulan entre si.
            if e.active and Whip.hitCount > 0 and e.lastWhipSwing ~= Whip.swingId then
                for k = 1, Whip.hitCount do
                    local hit = Whip.hits[k]
                    if Collision.circles(hit.x, hit.y, hit.r, e.x, e.y, e.def.RADIUS) then
                        e.lastWhipSwing = Whip.swingId
                        e.hp = e.hp - Whip.damage() * Stats.damageMult
                        if e.hp <= 0 then
                            killEnemy(e)
                        end
                        break
                    end
                end
            end
            -- proyectiles vs enemigo: un proyectil hace dano y desaparece al primer golpe
            if e.active then
                local projectiles = Projectile.pool.items
                for j = 1, #projectiles do
                    local p = projectiles[j]
                    if p.active and Collision.circles(p.x, p.y, Projectile.RADIUS, e.x, e.y, e.def.RADIUS) then
                        e.hp = e.hp - Projectile.DAMAGE * Stats.damageMult
                        Projectile.pool:release(p)
                        if e.hp <= 0 then
                            killEnemy(e)
                        end
                        break
                    end
                end
            end
            -- enemigo vs jugador: si un enemigo toca al jugador, le hace dano de contacto
            if e.active and Collision.circles(Player.x, Player.y, Player.RADIUS, e.x, e.y, e.def.RADIUS) then
                Player.hurt(e.def.DAMAGE)
            end
        end
    end
end
