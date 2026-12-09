-- Pantalla "Como jugar": explica los controles y la idea del juego. Se abre con B desde el titulo;
-- A o B vuelven al titulo.
local gfx = playdate.graphics

HowToPlay = {}

-- Cada linea: { titulo, explicacion } (cortas, para que quepan en los 400 px de la pantalla)
local LINES = {
    { "Cruceta", "mueve al personaje" },
    { "Manivela", "carga energia: armas mas rapidas" },
    { "Armas", "atacan solas, no hay que apuntar" },
    { "B", "DESCARGA (mejora), con energia llena" },
    { "Gemas", "suben de nivel: elige una mejora" },
    { "Meta", "sobrevive 10 rondas; jefe cada 5" },
}

function HowToPlay.update(dt)
    if playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB) then
        Sound.play("select")
        State.change("title")
    end
end

function HowToPlay.draw()
    Map.draw()
    local x, y, w, h = 20, 12, 360, 216
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
    local title = "Como jugar"
    gfx.drawText(title, (Config.SCREEN_W - gfx.getTextSize(title)) / 2, y + 12)
    for i = 1, #LINES do
        local rowY = y + 40 + (i - 1) * 24
        gfx.drawText("*" .. LINES[i][1] .. "*", x + 16, rowY)
        gfx.drawText(LINES[i][2], x + 100, rowY)
    end
    local back = "A o B: volver"
    gfx.drawText(back, (Config.SCREEN_W - gfx.getTextSize(back)) / 2, y + h - 26)
end
