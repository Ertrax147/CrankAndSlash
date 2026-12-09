-- Mejoras del jugador: guarda cuanto se han mejorado sus estadisticas (al subir de nivel).
-- Los valores base siguen en cada modulo (Player.MAX_HP, Player.SPEED, etc.); aqui solo estan
-- los modificadores, y cada modulo los aplica al usar su valor base.
Stats = {}
Stats.testHp = 0 -- vida maxima fija para pruebas (0 = normal)

function Stats.reset()
    Stats.hpBonus = 0       -- vida maxima extra (se suma a Player.MAX_HP)
    Stats.speedMult = 1     -- multiplica la velocidad de movimiento
    Stats.damageMult = 1    -- multiplica el dano de todas las armas
    Stats.meleeMult = 1     -- multiplica ademas el dano de las armas que giran (mejora "Acero")
    Stats.energyMult = 1    -- multiplica la energia que da cada giro de la manivela
    Stats.fireRateMult = 1  -- multiplica la cadencia de disparo de la pistola
    Stats.pickupBonus = 0   -- pixeles extra de alcance para recoger gemas
    Stats.reachMult = 1     -- multiplica la distancia a la que gira el arma del jugador
    Stats.shield = false    -- true si tiene la mejora "Escudo" (bloquea un golpe y se recarga)
    Stats.regenLevel = 0    -- nivel de "Regeneracion" (0 = no la tiene): cura 1 de vida cada cierto tiempo
end

-- Suma lo propio del personaje (ver data/characters.lua) a las estadisticas recien reiniciadas
function Stats.applyCharacter(character)
    Stats.hpBonus = Stats.hpBonus + (character.HP_BONUS or 0)
    Stats.speedMult = Stats.speedMult * (character.SPEED_MULT or 1)
    Stats.damageMult = Stats.damageMult * (character.DAMAGE_MULT or 1)
    Stats.energyMult = Stats.energyMult * (character.ENERGY_MULT or 1)
end

-- Vida maxima actual del jugador
function Stats.maxHp()
    if Stats.testHp > 0 then return Stats.testHp end -- solo la pantalla de pruebas lo usa
    return Player.MAX_HP + Stats.hpBonus
end
