-- Maquina de estados del juego: decide que pantalla esta activa (titulo, eleccion de personaje,
-- pantalla de pruebas, partida y pantalla final). Cada estado es una tabla con "update(dt)" y
-- "draw()", y opcionalmente "enter(...)", que se llama al entrar. main.lua los registra y
-- playdate.update solo llama a State.update y State.draw.
State = {}

local registry = {} -- nombre -> tabla del estado
State.current = nil -- nombre del estado activo

-- Registra un estado con su nombre
function State.register(name, definition)
    registry[name] = definition
end

-- Pasa a otro estado. Los parametros extra se le pasan a su "enter" (si tiene).
function State.change(name, ...)
    assert(registry[name], "estado desconocido: " .. tostring(name))
    State.current = name
    if registry[name].enter then registry[name].enter(...) end
end

function State.update(dt)
    registry[State.current].update(dt)
end

function State.draw()
    registry[State.current].draw()
end
