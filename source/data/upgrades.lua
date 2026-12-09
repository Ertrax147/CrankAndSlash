-- Mejoras que se pueden elegir al subir de nivel. Cada una tiene un nombre, una descripcion corta
-- y una funcion "apply" que modifica las estadisticas (Stats) o da algo nuevo (la pistola, el latigo, el rayo).
-- Cada una tiene un "icon": el dibujo (24x24, de arte/herramientas/generar_iconos.py) que se ve a la
-- izquierda en el menu de nivel.
-- Opcionalmente tiene "available": si existe y devuelve false, esa mejora no se ofrece (por
-- ejemplo, la pistola no se ofrece si ya la tienes). El menu muestra CHOICES al azar.
Upgrades = {
    CHOICES = 3,          -- cuantas opciones se ofrecen cada vez
    HP_STEP = 1,          -- vida maxima que da "Vitalidad" (y cuanto cura)
    DAMAGE_STEP = 0.15,   -- +15% de dano
    SPEED_STEP = 0.08,    -- +8% de velocidad de movimiento
    ENERGY_STEP = 0.10,   -- +10% de energia por giro de manivela
    FIRE_RATE_STEP = 0.10, -- +10% de cadencia de la pistola
    PICKUP_STEP = 14,     -- pixeles extra de alcance para recoger gemas
    REACH_STEP = 0.15,    -- +15% de distancia a la que gira el arma
    MELEE_STEP = 0.3      -- +30% de dano en las armas que giran (mejora "Acero")
}

-- Convierte 0.15 en "15" para escribirlo en las descripciones
local function percent(step)
    return math.floor(step * 100 + 0.5)
end

Upgrades.LIST = {
    {
        name = "Vitalidad",
        icon = "images/icons/vitalidad",
        text = "+" .. Upgrades.HP_STEP .. " vida maxima y te cura " .. Upgrades.HP_STEP,
        apply = function()
            Stats.hpBonus = Stats.hpBonus + Upgrades.HP_STEP
            Player.hp = math.min(Player.hp + Upgrades.HP_STEP, Stats.maxHp())
        end,
    },
    {
        name = "Fuerza",
        icon = "images/icons/fuerza",
        text = "+" .. percent(Upgrades.DAMAGE_STEP) .. "% de dano con todas las armas",
        apply = function() Stats.damageMult = Stats.damageMult + Upgrades.DAMAGE_STEP end,
    },
    {
        name = "Rapidez",
        icon = "images/icons/rapidez",
        text = "+" .. percent(Upgrades.SPEED_STEP) .. "% de velocidad al moverte",
        apply = function() Stats.speedMult = Stats.speedMult + Upgrades.SPEED_STEP end,
    },
    {
        name = "Carga",
        icon = "images/icons/carga",
        text = "+" .. percent(Upgrades.ENERGY_STEP) .. "% de energia por giro de la manivela",
        apply = function() Stats.energyMult = Stats.energyMult + Upgrades.ENERGY_STEP end,
    },
    {
        name = "Alcance",
        icon = "images/icons/alcance",
        text = "+" .. percent(Upgrades.REACH_STEP) .. "% de alcance del arma y del latigo",
        apply = function() Stats.reachMult = Stats.reachMult + Upgrades.REACH_STEP end,
    },
    {
        name = "Iman",
        icon = "images/icons/iman",
        text = "+" .. Upgrades.PICKUP_STEP .. " px de alcance para recoger gemas",
        apply = function() Stats.pickupBonus = Stats.pickupBonus + Upgrades.PICKUP_STEP end,
    },
    {
        name = "Pistola",
        icon = "images/icons/pistola",
        text = "Arma nueva: dispara al mas cercano",
        apply = function() Ranged.unlocked = true end,
        available = function() return not Ranged.unlocked end, -- solo se ofrece una vez
    },
    {
        name = "Latigo",
        icon = "images/icons/latigo",
        text = "Arma nueva: golpea al enemigo cercano",
        apply = function() Whip.unlocked = true end,
        available = function() return not Whip.unlocked end, -- solo se ofrece una vez
    },
    {
        name = "Rayo",
        icon = "images/icons/rayo",
        text = "Arma nueva: rayo sobre un enemigo",
        apply = function() Lightning.unlocked = true end,
        available = function() return not Lightning.unlocked end, -- solo se ofrece una vez
    },
    {
        name = "Espada larga",
        icon = "images/icons/espada",
        text = "Arma nueva: gira al otro lado",
        apply = function() Weapon.add("ESPADA_LARGA") end,
        available = function() return Weapon.canAdd("ESPADA_LARGA") end, -- solo si no la tienes
    },
    {
        name = "Maza",
        icon = "images/icons/maza",
        text = "Arma nueva: gira al otro lado",
        apply = function() Weapon.add("MAZA") end,
        available = function() return Weapon.canAdd("MAZA") end,
    },
    {
        name = "Mandoble",
        icon = "images/icons/mandoble",
        text = "Arma nueva: lenta, pero pega doble",
        apply = function() Weapon.add("MANDOBLE") end,
        available = function() return Weapon.canAdd("MANDOBLE") end,
    },
    {
        name = "Acero",
        icon = "images/icons/acero",
        text = "+" .. percent(Upgrades.MELEE_STEP) .. "% de dano en las armas que giran",
        apply = function() Stats.meleeMult = Stats.meleeMult + Upgrades.MELEE_STEP end,
    },
    {
        name = "Pistola +",
        icon = "images/icons/pistola_mas",
        text = "+1 bala por disparo (maximo 3)",
        apply = function() Ranged.level = Ranged.level + 1 end,
        available = function() return Ranged.unlocked and Ranged.level < Ranged.MAX_LEVEL end,
    },
    {
        name = "Latigo +",
        icon = "images/icons/latigo_mas",
        text = "+20% de alcance y +1 de dano",
        apply = function() Whip.level = Whip.level + 1 end,
        available = function() return Whip.unlocked and Whip.level < Whip.MAX_LEVEL end,
    },
    {
        name = "Rayo +",
        icon = "images/icons/rayo_mas",
        text = "+1 rayo a la vez y mas seguidos",
        apply = function() Lightning.level = Lightning.level + 1 end,
        available = function() return Lightning.unlocked and Lightning.level < Lightning.MAX_LEVEL end,
    },
    {
        name = "Descarga",
        icon = "images/icons/descarga",
        text = "B con la energia llena: onda que golpea y empuja (espera 12 s)",
        apply = function() Discharge.unlocked = true end,
        available = function() return not Discharge.unlocked end,
    },
    {
        name = "Escudo",
        icon = "images/icons/escudo",
        text = "Bloquea un golpe y se recarga solo",
        apply = function() Stats.shield = true end,
        available = function() return not Stats.shield end,
    },
    {
        name = "Regeneracion",
        icon = "images/icons/regeneracion",
        text = "Te cura 1 de vida cada cierto tiempo (mas seguido en cada nivel)",
        apply = function() Stats.regenLevel = Stats.regenLevel + 1 end,
        available = function() return Stats.regenLevel < #Player.REGEN_TIMES end,
    },
    {
        name = "Punteria",
        icon = "images/icons/punteria",
        text = "+" .. percent(Upgrades.FIRE_RATE_STEP) .. "% de cadencia de la pistola",
        apply = function() Stats.fireRateMult = Stats.fireRateMult + Upgrades.FIRE_RATE_STEP end,
        available = function() return Ranged.unlocked end, -- de nada sirve sin la pistola
    },
}

-- Devuelve hasta CHOICES mejoras distintas elegidas al azar, entre las que estan disponibles
function Upgrades.pickChoices()
    local pool = {}
    for i = 1, #Upgrades.LIST do
        local upgrade = Upgrades.LIST[i]
        if not upgrade.available or upgrade.available() then
            pool[#pool + 1] = upgrade
        end
    end
    local choices = {}
    for i = 1, math.min(Upgrades.CHOICES, #pool) do
        local index = math.random(#pool)
        choices[i] = pool[index]
        table.remove(pool, index) -- ya salio: no se puede repetir en este menu
    end
    return choices
end
