-- Records guardados: la mejor ronda y la cantidad de victorias, que se guardan en el Playdate
-- (playdate.datastore) para que sigan ahi la proxima vez que se abra el juego.
Save = {}

-- Valores por defecto; Save.data es lo que se lee y se escribe en el archivo
local function defaults()
    return { bestRound = 0, bestKills = 0, bestLevel = 0, wins = 0 }
end

Save.data = defaults()

-- Lee el archivo de records (si no existe o esta danado, quedan los valores por defecto)
function Save.load()
    Save.data = defaults()
    local stored = playdate.datastore.read()
    if type(stored) == "table" then
        for key, _ in pairs(Save.data) do
            if type(stored[key]) == "number" then Save.data[key] = stored[key] end
        end
    end
end

-- Anota el resultado de una partida y lo guarda. Devuelve true si la ronda alcanzada es un record nuevo.
function Save.record(round, kills, level, won)
    local newRecord = round > Save.data.bestRound
    if newRecord then Save.data.bestRound = round end
    if kills > Save.data.bestKills then Save.data.bestKills = kills end
    if level > Save.data.bestLevel then Save.data.bestLevel = level end
    if won then Save.data.wins = Save.data.wins + 1 end
    playdate.datastore.write(Save.data)
    return newRecord
end
