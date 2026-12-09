-- Aparicion de enemigos: cada cuanto sale uno nuevo (segun la dificultad) y que pasa al empezar
-- cada ronda (se borran los enemigos normales y, si toca, llega el jefe).
Spawner = {
    HORDE_INTERVAL = 40,  -- cada cuantos segundos de juego llega una horda
    HORDE_MIN_LEVEL = 2,  -- desde que ronda
}

local timer = 0 -- segundos desde el ultimo enemigo que aparecio
local hordeTimer = 0 -- segundos desde la ultima horda

function Spawner.reset()
    timer = 0
    hordeTimer = 0
    -- si la partida empieza en una ronda de jefe (desde la pantalla de pruebas), llega de inmediato
    if Difficulty.isBossRound() then Enemy.spawnBoss() end
end

-- Hace aparecer un enemigo cada Difficulty.spawnInterval() segundos
function Spawner.update(dt)
    timer = timer + dt
    if timer >= Difficulty.spawnInterval() then
        timer = 0
        Enemy.spawn()
    end
    hordeTimer = hordeTimer + dt
    if hordeTimer >= Spawner.HORDE_INTERVAL and Difficulty.level() >= Spawner.HORDE_MIN_LEVEL then
        hordeTimer = 0
        Enemy.spawnHorde()
        Notices.show("round", "HORDA!")
        Sound.play("horde")
    end
end

-- Se llama al empezar una ronda nueva
function Spawner.newRound()
    Enemy.clearNormals() -- el jefe, si sigue vivo, no desaparece
    if Difficulty.isBossRound() and not Enemy.bossAlive() then
        Enemy.spawnBoss()
    end
end
