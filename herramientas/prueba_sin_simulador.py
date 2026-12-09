# Prueba automatica del juego SIN el simulador de Playdate.
# Ejecuta el codigo Lua real de source/ con un "playdate" falso (no dibuja nada) y juega miles de
# cuadros con teclas y manivela al azar, forzando subidas de nivel, cambios de ronda y jefes.
# Detecta errores de ejecucion (nombres mal escritos, valores nulos...) e imagenes que faltan, cosas
# que el compilador pdc NO detecta. No reemplaza probar jugando: no puede juzgar si algo "se ve bien".
#
# Uso, desde la raiz del repositorio:   python herramientas/prueba_sin_simulador.py
# Necesita:                              pip install lupa
import glob
import os
import random
import sys

from lupa import LuaRuntime

SOURCE = "source"
FRAMES_PER_RUN = 4000
SEEDS = (1, 2, 3)

LUA_STUBS = r"""
Harness = { missing = {}, notes = 0 }
local function noop() end

local Image = {}
Image.__index = Image
function Image:draw() end
function Image:drawRotated() end
function Image:getSize() return 16, 16 end
function Image:scaledImage() return self end

local gfx = {
    kColorBlack = 0, kColorWhite = 1, kImageUnflipped = 0, kImageFlippedX = 1, kDrawModeCopy = 0, kDrawModeFillBlack = 1, setImageDrawMode = noop,
    setColor = noop, fillRect = noop, drawRect = noop, drawText = noop, drawLine = noop,
    fillCircleAtPoint = noop, setLineWidth = noop, drawCircleAtPoint = noop, fillPolygon = noop, clear = noop,
    getTextSize = function(text) return #text * 7, 18 end,
    imageWithText = function() return setmetatable({}, Image) end,
}
gfx.image = {
    new = function(path)
        if python_file_exists(path) then return setmetatable({}, Image) end
        Harness.missing[#Harness.missing + 1] = path
        return nil -- igual que el Playdate real cuando falta una imagen
    end,
}

-- tabla de imagenes: en disco es un solo archivo "nombre-table-ancho-alto.png"
gfx.imagetable = {
    new = function(path)
        if python_table_exists(path) then
            return { getImage = function() return setmetatable({}, Image) end, getLength = function() return 1 end }
        end
        Harness.missing[#Harness.missing + 1] = path .. "-table-*"
        return nil -- igual que el Playdate real cuando falta
    end,
}

Input = { held = {}, pressed = {}, crank = 0 }
playdate = {
    graphics = gfx,
    kButtonUp = 1, kButtonDown = 2, kButtonLeft = 4, kButtonRight = 8, kButtonA = 16, kButtonB = 32,
    getCrankChange = function() return Input.crank end,
    -- sonido: sintetizadores falsos que solo cuentan las notas que se tocarian
    sound = {
        kWaveSquare = 1, kWaveNoise = 2, kWaveTriangle = 3, kWaveSine = 4,
        synth = { new = function(wave)
            return { setADSR = function() end, setVolume = function() end,
                     playNote = function(self, freq, vol, length) Harness.notes = Harness.notes + 1 end }
        end },
    },
    -- records guardados: aqui viven en memoria
    getSystemMenu = function() return { addMenuItem = function() end, addCheckmarkMenuItem = function() end } end,
    datastore = {
        stored = nil,
        read = function() return playdate.datastore.stored end,
        write = function(data) playdate.datastore.stored = data end,
    },
    buttonIsPressed = function(b) return Input.held[b] or false end,
    buttonJustPressed = function(b) return Input.pressed[b] or false end,
}

function import(name)
    if name:sub(1, 9) == "CoreLibs/" then return end
    local chunk = assert(loadfile(SOURCE_DIR .. "/" .. name .. ".lua"))
    chunk()
end

function Harness.setInput(up, down, left, right, a, crank, b)
    Input.held = { [1] = up, [2] = down, [4] = left, [8] = right }
    Input.pressed = { [1] = up, [2] = down, [4] = left, [8] = right, [16] = a, [32] = b or false }
    Input.crank = crank
end

function Harness.frame()
    local ok, err = xpcall(playdate.update, debug.traceback)
    return ok, err
end

function Harness.load(name)
    local ok, err = xpcall(function() import(name) end, debug.traceback)
    return ok, err
end
"""


def make_runtime(seed):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().python_file_exists = lambda path: os.path.exists(f"{SOURCE}/{path}.png")
    lua.globals().python_table_exists = lambda path: bool(glob.glob(f"{SOURCE}/{path}-table-*.png"))
    lua.globals().SOURCE_DIR = SOURCE
    lua.execute(LUA_STUBS)
    lua.execute(f"math.randomseed({seed})")
    return lua


def run(seed, debug_hitboxes):
    rnd = random.Random(seed)
    lua = make_runtime(seed)
    ok, err = lua.eval("Harness.load('main')")
    if not ok:
        return f"error al cargar main.lua: {err}"
    if debug_hitboxes:
        lua.execute("Config.DEBUG_HITBOXES = true")

    up = down = left = right = False
    stats = {"niveles": 0, "rondas": 0, "jefes": 0, "muertes": 0, "victorias": 0, "menu_abierto": 0}
    seen_states = set()
    last_round = 1
    for frame in range(FRAMES_PER_RUN):
        if frame % 25 == 0:  # cambia de direccion cada tanto
            up, down, left, right = (rnd.random() < 0.4 for _ in range(4))
        state = lua.eval("State.current")
        seen_states.add(state)
        menu_open = state == "game" and lua.eval("LevelMenu.isOpen()")
        # A y B segun la pantalla: se recorren todas (titulo, como jugar, elegir personaje, pruebas, partida y fin)
        press_a = press_b = False
        if state == "title":
            press_a, press_b = rnd.random() < 0.06, rnd.random() < 0.03
        elif state == "howto":
            press_a = rnd.random() < 0.1
        elif state == "select":
            press_a, press_b = rnd.random() < 0.15, rnd.random() < 0.02
        elif state == "test_menu":
            press_a, press_b = rnd.random() < 0.08, rnd.random() < 0.02
        elif state == "end":
            press_a, press_b = rnd.random() < 0.15, rnd.random() < 0.1
        elif menu_open:
            press_a = rnd.random() < 0.15   # elige una mejora
        else:
            press_b = rnd.random() < 0.05   # suelta la descarga de la manivela si hay energia
        crank = rnd.choice((0, 0, 5, 20, -15))
        lua.eval(f"Harness.setInput({str(up).lower()}, {str(down).lower()}, {str(left).lower()}, "
                 f"{str(right).lower()}, {str(press_a).lower()}, {crank}, {str(press_b).lower()})")

        # cambia de personaje jugable cada tanto, para probar los dibujos y datos de todos
        if frame % 500 == 0:
            lua.execute(f"Player.setCharacter(Characters.ALL[({frame // 500} + {seed}) % #Characters.ALL + 1])")
            lua.execute("Discharge.unlocked = true")  # la descarga es una mejora: aqui se fuerza para probarla
            lua.execute(f"Whip.unlocked = {'true' if (frame // 500) % 2 == 0 else 'false'}")  # latigo encendido y apagado
            lua.execute(f"Lightning.unlocked = {'true' if (frame // 500) % 3 != 1 else 'false'}")  # rayo encendido y apagado
            lua.execute(f'Lightning.style = "{("BRANCHES", "SIMPLE")[(frame // 500 + seed) % 2]}"')  # estilo del rayo
            floors = ("GRASS", "CLEAN", "DOTS", "DIRT", "STONE", "SAND")
            lua.execute(f'Map.setFloor("{floors[(frame // 500 + seed) % len(floors)]}")')  # el suelo cambia
            lua.execute(f'Whip.drawStyle = "{("BRAID", "ARC", "LINE")[(frame // 500 + seed) % 3]}"')  # dibujo del latigo
            lua.execute(f"Effects.enabled = {'true' if (frame // 500 + seed) % 2 == 0 else 'false'}")  # efectos de golpe
            aim = ("NEAREST", "ALTERNATE", "FACING")[(frame // 500 + seed) % 3]
            lua.execute(f'Whip.aimMode = "{aim}"')  # el latigo cambia de modo de punteria
            modes = ("BODY", "ANTENNA", "BOTH", "NONE")
            lua.execute(f'Player.boltMode = "{modes[(frame // 500 + seed) % 4]}"')
            lua.execute(f'Player.setMechanism("{("CRANK", "WHEEL")[(frame // 500) % 2]}")')

        # empujones para llegar rapido a situaciones raras (solo durante la partida)
        if state == "game":
            if frame % 150 == 0:
                lua.execute("if not LevelMenu.isOpen() then Xp.add(Xp.needed() * 2) end")  # sube 2 niveles
            if frame % 200 == 100:
                lua.execute("Round.timeLeft = 0.01")  # fuerza el cambio de ronda
            if frame % 400 == 0:
                lua.execute("Energy.value = Energy.MAX")
            if frame % 400 == 200:
                lua.execute("Energy.value = Energy.MAX * 0.4")  # energia media: pocos rayos

        ok, err = lua.eval("Harness.frame()")
        if not ok:
            return f"error en el cuadro {frame}: {err}"

        if menu_open:
            stats["menu_abierto"] += 1
        if state == "end":
            stats["muertes" if lua.eval("Game.result") == "lose" else "victorias"] += 1
        round_now = lua.eval("Round.number")
        if round_now != last_round:
            stats["rondas"] += 1
            last_round = round_now
        if lua.eval("Enemy.bossAlive()"):
            stats["jefes"] += 1
        stats["niveles"] = lua.eval("Xp.level")

    missing = list(lua.eval("Harness.missing").values()) if lua.eval("#Harness.missing") > 0 else []
    if missing:
        return f"imagenes que faltan: {missing}"
    if "game" not in seen_states:
        return f"nunca se llego a la partida (pantallas vistas: {sorted(seen_states)})"
    print(f"   semilla {seed}{' (con hitbox)' if debug_hitboxes else ''}: ok "
          f"- nivel final {stats['niveles']}, {stats['rondas']} cambios de ronda, "
          f"{stats['jefes']} cuadros con jefe vivo, {stats['menu_abierto']} cuadros con menu abierto, "
          f"{stats['muertes']} cuadros en derrota, {stats['victorias']} en victoria, "
          f"pantallas: {','.join(sorted(seen_states))}")
    return None


def main():
    print(f"Probando el juego sin simulador ({FRAMES_PER_RUN} cuadros por corrida, Lua {LuaRuntime().eval('_VERSION')})...")
    failures = 0
    for seed in SEEDS:
        for debug_hitboxes in (False, True):
            problem = run(seed, debug_hitboxes)
            if problem:
                failures += 1
                print(f"   semilla {seed}: FALLO -> {problem}")
    print("RESULTADO:", "TODO OK" if failures == 0 else f"{failures} corrida(s) con errores")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
