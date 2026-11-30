-- Sonido: efectos hechos con el sintetizador de la Playdate (no hay archivos de audio). Cada efecto es
-- una lista de notas {retraso, voz, frecuencia, duracion, volumen}; Sound.play las pone en una cola y
-- Sound.update las toca cuando les llega el momento. Hay tres voces (cuadrada, ruido y triangular):
-- una voz toca una nota a la vez, asi que un efecto nuevo corta al anterior de la misma voz.
local sound = playdate.sound

Sound = {
    enabled = true,   -- se apaga desde el menu del sistema o la pantalla de pruebas
    QUEUE_SIZE = 24,  -- cuantas notas pueden estar esperando a la vez
}

-- Voces: nombre -> sintetizador (se crean una sola vez)
local voices = {}
if sound then
    voices.square = sound.synth.new(sound.kWaveSquare)
    voices.square:setADSR(0, 0.04, 0.5, 0.03)
    voices.noise = sound.synth.new(sound.kWaveNoise)
    voices.noise:setADSR(0, 0.08, 0.3, 0.05)
    voices.tri = sound.synth.new(sound.kWaveTriangle)
    voices.tri:setADSR(0, 0.05, 0.6, 0.05)
end

-- Los efectos. Cada nota: retraso en segundos desde que se pide el efecto, voz, frecuencia en Hz,
-- duracion y volumen (0 a 1). "gap" es cuanto debe pasar antes de poder repetir el mismo efecto (para
-- que, por ejemplo, recoger muchas gemas seguidas no sature).
local EFFECTS = {
    shoot = { gap = 0.05, { 0, "square", 1200, 0.03, 0.22 }, { 0.03, "square", 800, 0.03, 0.22 }, { 0.06, "square", 500, 0.05, 0.22 } },
    whip = { gap = 0.1, { 0, "noise", 500, 0.14, 0.3 }, { 0, "square", 180, 0.06, 0.18 } },
    lightning = { gap = 0.1, { 0, "noise", 1200, 0.22, 0.4 }, { 0, "square", 90, 0.18, 0.3 } },
    kill = { gap = 0.04, { 0, "square", 320, 0.04, 0.18 }, { 0.04, "square", 190, 0.06, 0.18 } },
    gem = { gap = 0.04, { 0, "tri", 880, 0.05, 0.25 }, { 0.05, "tri", 1320, 0.07, 0.25 } },
    hurt = { gap = 0.2, { 0, "square", 170, 0.1, 0.35 }, { 0.1, "square", 110, 0.16, 0.35 } },
    discharge = { gap = 0.3, { 0, "noise", 300, 0.4, 0.5 }, { 0, "tri", 200, 0.1, 0.35 }, { 0.1, "tri", 320, 0.1, 0.35 }, { 0.2, "tri", 520, 0.18, 0.35 } },
    levelup = { gap = 0.3, { 0, "tri", 523, 0.09, 0.3 }, { 0.09, "tri", 659, 0.09, 0.3 }, { 0.18, "tri", 784, 0.09, 0.3 }, { 0.27, "tri", 1047, 0.2, 0.3 } },
    heal = { gap = 0.2, { 0, "tri", 659, 0.08, 0.3 }, { 0.08, "tri", 880, 0.08, 0.3 }, { 0.16, "tri", 1175, 0.14, 0.3 } },
    horde = { gap = 1, { 0, "noise", 150, 0.5, 0.4 }, { 0, "square", 110, 0.15, 0.35 }, { 0.2, "square", 110, 0.15, 0.35 }, { 0.4, "square", 82, 0.4, 0.35 } },
    boss = { gap = 1, { 0, "square", 75, 0.3, 0.4 }, { 0.35, "square", 55, 0.45, 0.4 } },
    gameover = { gap = 1, { 0, "tri", 392, 0.2, 0.35 }, { 0.22, "tri", 330, 0.2, 0.35 }, { 0.44, "tri", 262, 0.2, 0.35 }, { 0.66, "tri", 196, 0.5, 0.35 } },
    victory = { gap = 1, { 0, "tri", 523, 0.12, 0.35 }, { 0.14, "tri", 659, 0.12, 0.35 }, { 0.28, "tri", 784, 0.12, 0.35 },
        { 0.42, "tri", 659, 0.12, 0.35 }, { 0.56, "tri", 784, 0.12, 0.35 }, { 0.7, "tri", 1047, 0.5, 0.35 } },
    move = { gap = 0.03, { 0, "square", 600, 0.025, 0.15 } },
    select = { gap = 0.1, { 0, "square", 900, 0.03, 0.2 }, { 0.03, "square", 1200, 0.06, 0.2 } },
}

local clock = 0        -- segundos desde que se abrio el juego
local lastPlayed = {}  -- efecto -> cuando se toco por ultima vez
local queue = {}       -- cola de notas esperando: se crean una vez y se reutilizan
for i = 1, Sound.QUEUE_SIZE do
    queue[i] = { active = false, when = 0, voice = "square", frequency = 0, length = 0, volume = 0 }
end

-- Pide un efecto por su nombre ("shoot", "gem", "hurt"...). Si el sonido esta apagado, no hace nada.
function Sound.play(name)
    if not Sound.enabled or not sound then return end
    local effect = EFFECTS[name]
    if effect == nil then return end
    if lastPlayed[name] and clock - lastPlayed[name] < effect.gap then return end
    lastPlayed[name] = clock
    for i = 1, #effect do
        local note = effect[i]
        for slot = 1, Sound.QUEUE_SIZE do
            local queued = queue[slot]
            if not queued.active then
                queued.active = true
                queued.when = clock + note[1]
                queued.voice, queued.frequency, queued.length, queued.volume = note[2], note[3], note[4], note[5]
                break
            end
        end
    end
end

-- Toca las notas de la cola a las que ya les llego el momento (se llama cada cuadro, en cualquier pantalla)
function Sound.update(dt)
    clock = clock + dt
    if not sound then return end
    for i = 1, Sound.QUEUE_SIZE do
        local queued = queue[i]
        if queued.active and queued.when <= clock then
            queued.active = false
            if Sound.enabled then
                voices[queued.voice]:playNote(queued.frequency, queued.volume, queued.length)
            end
        end
    end
end
