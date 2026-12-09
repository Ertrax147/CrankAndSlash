-- Pantalla final: aparece al perder o al ganar, encima del mundo congelado, con el resumen de la
-- partida. Al perder: A juega de nuevo y B vuelve al titulo. Al ganar: A vuelve al titulo y B sigue
-- jugando sin limite de rondas.
local gfx = playdate.graphics

EndScreen = {}

local titleImages = {} -- "FIN DEL JUEGO" y "VICTORIA!" ya agrandados (se arman la primera vez)

-- Segundos a texto "m:ss"
local function clockText(seconds)
    local total = math.floor(seconds)
    return string.format("%d:%02d", total // 60, total % 60)
end

function EndScreen.update(dt)
    if Game.result == "win" then
        if playdate.buttonJustPressed(playdate.kButtonA) then
            State.change("title")
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            Game.continue()
        end
    else
        if playdate.buttonJustPressed(playdate.kButtonA) then
            Game.start()
            State.change("game")
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            State.change("title")
        end
    end
end

function EndScreen.draw()
    Game.draw() -- el mundo queda de fondo, congelado

    local x, y, w, h = 60, 20, 280, 200
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)

    local won = Game.result == "win"
    local text = won and "VICTORIA!" or "FIN DEL JUEGO"
    if titleImages[text] == nil then titleImages[text] = gfx.imageWithText(text, 200, 30):scaledImage(2) end
    local titleW, titleH = titleImages[text]:getSize()
    titleImages[text]:draw((Config.SCREEN_W - titleW) / 2, y + 12)

    local top = y + 20 + titleH
    local lines = {
        "Ronda alcanzada: " .. Round.number,
        "Nivel: " .. Xp.level,
        "Enemigos derrotados: " .. Game.kills,
        "Tiempo: " .. clockText(Game.time),
    }
    for i = 1, #lines do
        gfx.drawText(lines[i], x + 40, top + (i - 1) * 20)
    end
    if Game.newRecord then
        gfx.drawText("*** Nueva mejor ronda! ***", x + 40, top + 84)
    else
        gfx.drawText("Mejor ronda: " .. Save.data.bestRound, x + 40, top + 84)
    end

    local prompt = won and "A: Titulo     B: Seguir jugando" or "A: Jugar de nuevo     B: Titulo"
    local promptW = gfx.getTextSize(prompt)
    gfx.drawText(prompt, (Config.SCREEN_W - promptW) / 2, y + h - 26)
end
