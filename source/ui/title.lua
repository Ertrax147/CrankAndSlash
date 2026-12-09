-- Pantalla de titulo: el nombre del juego sobre el mapa que se desplaza despacio, el personaje caminando
-- y las opciones. A pasa a elegir personaje, B abre "Como jugar" y arriba (solo con Config.DEBUG_MENU) la pantalla de pruebas.
local gfx = playdate.graphics

Title = {}

local TITLE_SCALE = 3      -- el nombre del juego se dibuja a este multiplo del tamano del texto
local HERO_SCALE = 3       -- y el personaje tambien
local SCROLL_SPEED = 28    -- pixeles por segundo que se mueve el mapa de fondo
local STEP_TIME = 0.28     -- cada cuanto el personaje cambia de cuadro al caminar

local titleImage = nil     -- el nombre del juego ya agrandado (se arma la primera vez)
local heroFrames = {}      -- por personaje: sus dos cuadros agrandados
local clock = 0            -- segundos desde que se entro a la pantalla (para el parpadeo y la caminata)

-- Los dos cuadros del personaje, agrandados (se arman una sola vez por personaje)
local function framesFor(character)
    if heroFrames[character] == nil then
        heroFrames[character] = {
            gfx.image.new(character.SPRITE .. "_1"):scaledImage(HERO_SCALE),
            gfx.image.new(character.SPRITE .. "_2"):scaledImage(HERO_SCALE),
        }
    end
    return heroFrames[character]
end

function Title.enter()
    clock = 0
    Camera.x, Camera.y = 640, 480
    Camera.shakeX, Camera.shakeY = 0, 0
end

function Title.update(dt)
    clock = clock + dt
    Camera.x = Camera.x + SCROLL_SPEED * dt
    if playdate.buttonJustPressed(playdate.kButtonA) then
        Sound.play("select")
        State.change("select")
    elseif playdate.buttonJustPressed(playdate.kButtonB) then
        Sound.play("select")
        State.change("howto")
    elseif Config.DEBUG_MENU and playdate.buttonJustPressed(playdate.kButtonUp) then
        State.change("test_menu")
    end
end

-- Dibuja un cuadro blanco con doble borde (igual que el menu de nivel)
local function drawPanel(x, y, w, h)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
end

-- Escribe un texto centrado horizontalmente
local function centered(text, y)
    local width = gfx.getTextSize(text)
    gfx.drawText(text, (Config.SCREEN_W - width) / 2, y)
end

function Title.draw()
    Map.draw()
    if titleImage == nil then
        titleImage = gfx.imageWithText("CRANK & SLASH", 200, 30):scaledImage(TITLE_SCALE)
    end

    drawPanel(40, 14, 320, 96)
    local w, h = titleImage:getSize()
    titleImage:draw((Config.SCREEN_W - w) / 2, 24)
    centered("Arena survival con manivela", 24 + h + 4)
    if Save.data.bestRound > 0 then
        centered("Mejor ronda: " .. Save.data.bestRound .. "   Victorias: " .. Save.data.wins, 24 + h + 22)
    end

    -- el personaje camina en el lugar
    local frames = framesFor(Player.character)
    local hero = frames[math.floor(clock / STEP_TIME) % 2 + 1]
    local heroW, heroH = hero:getSize()
    hero:draw((Config.SCREEN_W - heroW) / 2, 118)

    -- opciones (parpadean)
    if math.floor(clock * 2) % 2 == 0 then
        local prompt = "A: Jugar     B: Como jugar"
        gfx.setColor(gfx.kColorWhite)
        local width = gfx.getTextSize(prompt)
        gfx.fillRect((Config.SCREEN_W - width) / 2 - 6, 204, width + 12, 20)
        gfx.setColor(gfx.kColorBlack)
        centered(prompt, 206)
    end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 226, Config.SCREEN_W, 14)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawText("Suelo: tileset de chuckiecatt (itch.io)", 6, 225)
    if Config.DEBUG_MENU then gfx.drawText("Arriba: pruebas", 280, 225) end
end
