-- Crank & Slash: conecta todos los modulos y define el bucle del juego (playdate.update).
-- La logica de cada cosa vive en su carpeta: core/, world/, data/, entities/, systems/ y ui/.
import "CoreLibs/graphics"
import "core/config"
import "core/pool"
import "core/collision"
import "systems/energy"
import "systems/round"
import "systems/difficulty"
import "systems/xp"
import "systems/stats"
import "data/upgrades"
import "data/characters"
import "entities/player"
import "world/camera"
import "world/map"
import "data/weapon_types"
import "entities/weapon"
import "data/enemy_types"
import "entities/enemy"
import "entities/gems"
import "entities/projectile"
import "entities/enemy_attacks"
import "systems/ranged"
import "systems/whip"
import "systems/lightning"
import "systems/discharge"
import "systems/effects"
import "systems/combat"
import "systems/spawner"
import "systems/sound"
import "systems/state"
import "systems/save"
import "systems/game"
import "ui/hud"
import "ui/debug"
import "ui/notices"
import "ui/level_menu"
import "ui/test_menu"
import "ui/title"
import "ui/how_to_play"
import "ui/character_select"
import "ui/end_screen"

-- Los estados de la maquina de estados (ver systems/state.lua)
State.register("title", Title)
State.register("howto", HowToPlay)
State.register("select", CharacterSelect)
State.register("test_menu", TestMenu)
State.register("game", Game)
State.register("end", EndScreen)

Save.load()
Game.start() -- deja todos los modulos con valores validos desde el primer cuadro
TestMenu.reset()
State.change("title")

-- Menu del sistema (boton Menu de la consola): volver al titulo y activar o quitar el sonido
local menu = playdate.getSystemMenu()
menu:addMenuItem("Titulo", function() State.change("title") end)
menu:addCheckmarkMenuItem("Sonido", Sound.enabled, function(value) Sound.enabled = value end)

function playdate.update()
    Sound.update(Config.DT)
    State.update(Config.DT)
    State.draw()
end
