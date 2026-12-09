-- La partida: empezarla, actualizarla cada cuadro y dibujarla. Es el estado "game" de la maquina de
-- estados (ver state.lua). Aqui vive el orden de actualizacion de todos los sistemas del juego.
local gfx = playdate.graphics

Game = {
    kills = 0,      -- enemigos derrotados en esta partida
    time = 0,       -- segundos jugados (sin contar el menu de nivel)
    result = nil,   -- "lose" o "win" cuando la partida termino
    endless = false, -- true si, despues de ganar, se eligio seguir jugando
    newRecord = false, -- true si la ronda alcanzada fue un record
}

-- Deja los ajustes de antes de empezar como en una partida normal (la pantalla de pruebas los cambia, y
-- la de elegir personaje los vuelve a dejar asi antes de aplicar lo del personaje)
function Game.setDefaults()
    Round.startNumber = 1
    Round.TIME_LIMIT = Round.DEFAULT_TIME_LIMIT
    Weapon.startingType = "ESPADA_LARGA"
    Ranged.startUnlocked = false
    Whip.startUnlocked = false
    Lightning.startUnlocked = false
    Discharge.startUnlocked = false
    Effects.startEnabled = true
    Whip.aimMode = "NEAREST"
    Whip.drawStyle = "BRAID"
    Lightning.style = "BRANCHES"
    Player.boltMode = "BODY"
    Player.setMechanism("CRANK")
    Map.setFloor("GRASS")
end

-- Deja listo lo que el personaje trae al empezar una partida normal: su arma que gira y las armas
-- extra (ver data/characters.lua). La pantalla de pruebas, en cambio, elige a mano.
function Game.applyCharacterStart(character)
    Weapon.startingType = character.START_WEAPON or "ESPADA_LARGA"
    local extras = character.START_EXTRAS or {}
    Ranged.startUnlocked = extras.pistol or false
    Whip.startUnlocked = extras.whip or false
    Lightning.startUnlocked = extras.lightning or false
    Discharge.startUnlocked = character.START_DISCHARGE or false
end

-- Empieza una partida desde cero (se llama al arrancar, al jugar de nuevo y desde las pantallas de
-- eleccion). Usa lo que haya en Player.character y en los ajustes de antes de empezar.
function Game.start()
    Energy.reset()
    Round.reset()
    Xp.reset()
    Stats.reset()
    Stats.applyCharacter(Player.character)
    Player.reset()
    Camera.reset()
    Weapon.reset()
    Enemy.reset()
    Gems.reset()
    Projectile.reset()
    EnemyAttacks.reset()
    Ranged.reset()
    Whip.reset()
    Lightning.reset()
    Discharge.reset()
    Effects.reset()
    Notices.reset()
    Spawner.reset()
    LevelMenu.reset() -- despues de Xp.reset: toma el nivel inicial
    Game.kills = 0
    Game.time = 0
    Game.result = nil
    Game.endless = false
    Game.newRecord = false
end

-- Termina la partida ("lose" o "win"): anota el record y pasa a la pantalla final
function Game.finish(result)
    Game.result = result
    Sound.play(result == "win" and "victory" or "gameover")
    Game.newRecord = Save.record(Round.number, Game.kills, Xp.level, result == "win")
    State.change("end")
end

-- Despues de ganar, sigue jugando sin limite de rondas
function Game.continue()
    Game.endless = true
    Game.result = nil
    State.change("game")
end

-- Un cuadro de la partida. El orden importa: el jugador se mueve antes que la camara (para que lo
-- siga), el arma gira despues del jugador, y el combate va al final de los movimientos.
function Game.update(dt)
    if LevelMenu.isOpen() then
        LevelMenu.update() -- con el menu abierto el juego esta en pausa
        return
    end

    Game.time = Game.time + dt
    Energy.update(dt)
    if Round.update(dt) then
        Spawner.newRound()
        local roundText = "Ronda " .. Round.number
        if Difficulty.isBossRound() then
            roundText = roundText .. " - JEFE: " .. Enemy.bossDef().NAME
            Sound.play("boss")
        end
        Notices.show("round", roundText)
        -- terminar la ronda WIN_ROUND es ganar (a menos que ya se haya elegido seguir jugando)
        if not Game.endless and Round.number > Config.WIN_ROUND then
            Game.finish("win")
            return
        end
    end
    Notices.update(dt)
    Player.update(dt)
    Camera.update()
    Weapon.update(dt)
    Ranged.update(dt)
    Whip.update(dt)
    Lightning.update(dt)
    Discharge.update(dt)

    Spawner.update(dt)
    Enemy.update(dt)
    Projectile.update(dt)
    EnemyAttacks.update(dt)
    Combat.update()
    Gems.update(dt)
    Effects.update(dt)

    LevelMenu.detectLevelUp()
    if Player.hp <= 0 then
        Game.finish("lose")
        return
    end
    LevelMenu.openIfPending()
end

-- Dibuja el mundo, el HUD y, encima, el menu de nivel si esta abierto
function Game.draw()
    gfx.clear(gfx.kColorWhite)
    Map.draw()
    Gems.draw()
    Enemy.draw()
    Weapon.draw()
    Whip.draw()
    Projectile.draw()
    EnemyAttacks.draw()
    Effects.draw()
    Player.draw()
    Ranged.draw()
    Lightning.draw()
    Discharge.draw()
    if Config.DEBUG_HITBOXES then DebugDraw.hitboxes() end
    Hud.draw()
    Notices.draw()
    if LevelMenu.isOpen() then
        LevelMenu.draw()
    end
end
