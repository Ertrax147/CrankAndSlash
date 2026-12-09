-- Pantalla para elegir personaje: izquierda/derecha cambia, A empieza la partida y B vuelve al titulo.
local gfx = playdate.graphics

CharacterSelect = {}

local PREVIEW_SCALE = 4   -- el personaje se muestra agrandado
local STEP_TIME = 0.3     -- cada cuanto cambia de cuadro al caminar

local index = 1           -- cual de Characters.LIST esta elegido (se recuerda entre visitas)
local previews = {}       -- por personaje: sus dos cuadros agrandados
local clock = 0

local function framesFor(character)
    if previews[character] == nil then
        previews[character] = {
            gfx.image.new(character.SPRITE .. "_1"):scaledImage(PREVIEW_SCALE),
            gfx.image.new(character.SPRITE .. "_2"):scaledImage(PREVIEW_SCALE),
        }
    end
    return previews[character]
end

-- Al entrar, deja elegido el personaje que se esta usando
function CharacterSelect.enter()
    clock = 0
    for i = 1, #Characters.LIST do
        if Characters.LIST[i] == Player.character then index = i end
    end
end

-- Las lineas con que se presenta un personaje: vida, velocidad, arma y lo que lo hace distinto
local function describe(character)
    local lines = {
        "Vida: " .. (Player.MAX_HP + (character.HP_BONUS or 0)),
        "Velocidad: " .. math.floor((character.SPEED_MULT or 1) * 100 + 0.5) .. "%",
    }
    local startWeapon = character.START_WEAPON or "ESPADA_LARGA"
    if startWeapon ~= "NONE" then lines[#lines + 1] = "Arma: " .. WeaponTypes[startWeapon].NAME end
    local extras = character.START_EXTRAS or {}
    if extras.pistol then lines[#lines + 1] = "Arma: pistola" end
    if extras.whip then lines[#lines + 1] = "Arma: latigo" end
    if extras.lightning then lines[#lines + 1] = "Arma: rayo" end
    if character.START_DISCHARGE then lines[#lines + 1] = "Habilidad: descarga" end
    if character.DAMAGE_MULT then lines[#lines + 1] = "Dano: +" .. math.floor((character.DAMAGE_MULT - 1) * 100 + 0.5) .. "%" end
    if character.ENERGY_MULT then lines[#lines + 1] = "Energia: +" .. math.floor((character.ENERGY_MULT - 1) * 100 + 0.5) .. "%" end
    return lines
end

-- Empieza una partida normal con el personaje elegido
local function startGame()
    Game.setDefaults()
    Player.setCharacter(Characters.LIST[index])
    Game.applyCharacterStart(Characters.LIST[index])
    Game.start()
    State.change("game")
end

function CharacterSelect.update(dt)
    clock = clock + dt
    if playdate.buttonJustPressed(playdate.kButtonLeft) then index = index - 1; Sound.play("move") end
    if playdate.buttonJustPressed(playdate.kButtonRight) then index = index + 1; Sound.play("move") end
    if index < 1 then index = #Characters.LIST end
    if index > #Characters.LIST then index = 1 end

    if playdate.buttonJustPressed(playdate.kButtonA) then
        Sound.play("select")
        startGame()
    elseif playdate.buttonJustPressed(playdate.kButtonB) then
        State.change("title")
    end
end

local function centered(text, y, x)
    local width = gfx.getTextSize(text)
    gfx.drawText(text, (x or Config.SCREEN_W / 2) - width / 2, y)
end

function CharacterSelect.draw()
    gfx.clear(gfx.kColorWhite)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(4, 4, Config.SCREEN_W - 8, Config.SCREEN_H - 8)
    centered("ELIGE TU PERSONAJE", 10)

    local character = Characters.LIST[index]
    local frames = framesFor(character)
    local image = frames[math.floor(clock / STEP_TIME) % 2 + 1]
    local w, h = image:getSize()
    image:draw(110 - w / 2, 120 - h / 2)

    -- nombre y datos, a la derecha
    gfx.drawText(character.NAME, 220, 46)
    local lines = describe(character)
    for i = 1, #lines do
        gfx.drawText(lines[i], 220, 72 + (i - 1) * 20)
    end

    -- flechas y puntos que indican cuantos hay
    gfx.drawText("<", 14, 112)
    gfx.drawText(">", 378, 112)
    local count = #Characters.LIST
    local startX = Config.SCREEN_W / 2 - (count - 1) * 7
    for i = 1, count do
        if i == index then
            gfx.fillCircleAtPoint(startX + (i - 1) * 14, 192, 4)
        else
            gfx.drawCircleAtPoint(startX + (i - 1) * 14, 192, 3)
        end
    end
    centered("Izq/Der: cambiar   A: elegir   B: volver", 212)
end
