-- Dificultad creciente: a medida que avanza la partida, los enemigos aparecen mas seguido
-- y con mas vida, y cada cierto nivel llega un jefe. Solo calcula numeros segun el "nivel de
-- dificultad" (Difficulty.level); quien los usa es main.lua (ritmo de aparicion y jefe) y
-- enemy.lua (vida y que tipos pueden aparecer).
Difficulty = {
    SPAWN_STEP = 0.07,         -- cuantos segundos baja el intervalo entre apariciones en cada nivel
    MIN_SPAWN_INTERVAL = 0.3,  -- el intervalo nunca baja de esto
    HP_STEP = 0.18,            -- cuanta vida extra tienen los enemigos en cada nivel (0.18 = +18%)
    EARLY_HP_BONUS = 0.6,      -- vida extra al principio (+60% en la ronda 1)...
    EARLY_HP_DECAY = 0.6,      -- ...que se reduce a 0,6 veces en cada ronda, asi casi no cuenta despues de la 5
    BOSS_EVERY = 5,            -- llega un jefe en cada nivel multiplo de este numero
}

-- Nivel de dificultad actual. Hoy es el numero de ronda; si mas adelante se quitan las rondas
-- (como en Vampire Survivors), basta con que esta funcion devuelva otra cosa, por ejemplo los
-- minutos jugados, y todo lo demas sigue funcionando igual.
function Difficulty.level()
    return Round.number
end

-- Segundos entre un enemigo y el siguiente: parte de Config.SPAWN_INTERVAL en el nivel 1 y baja
function Difficulty.spawnInterval()
    local interval = Config.SPAWN_INTERVAL - Difficulty.SPAWN_STEP * (Difficulty.level() - 1)
    return math.max(Difficulty.MIN_SPAWN_INTERVAL, interval)
end

-- Multiplicador de la vida de los enemigos: 1 en el nivel 1 y sube en cada nivel
function Difficulty.hpMult()
    local level = Difficulty.level()
    local early = 1 + Difficulty.EARLY_HP_BONUS * Difficulty.EARLY_HP_DECAY ^ (level - 1)
    return (1 + Difficulty.HP_STEP * (level - 1)) * early
end

-- Los enemigos que atacan a distancia mejoran con las rondas: atacan mas seguido, el mago dispara mas bolas
-- y desde la ronda 8 el ojo dispara dos rayos.
function Difficulty.attackSpeedMult()
    return math.min(1.6, 1 + 0.05 * (Difficulty.level() - 1))
end

function Difficulty.shotCount()
    return math.min(3, 1 + math.floor(Difficulty.level() / 5))
end

function Difficulty.beamCount()
    return Difficulty.level() >= 8 and 2 or 1
end

-- true si el nivel actual es de jefe (5, 10, 15...)
function Difficulty.isBossRound()
    return Difficulty.level() % Difficulty.BOSS_EVERY == 0
end
