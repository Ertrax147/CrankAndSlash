-- Definiciones de los tipos de enemigo: solo valores, sin logica (igual que weapon_types.lua).
-- enemy.lua usa estos valores al crear cada enemigo. Para agregar un enemigo nuevo, se agrega
-- otra entrada aqui y se pone en EnemyTypes.LIST.
--   RADIUS: tamano para las colisiones (el dibujo puede ser mas grande o de otra forma)
--   SPEED: pixeles por segundo   HP: vida   DAMAGE: dano al tocar al jugador
--   MIN_ROUND: primera ronda en la que puede aparecer
--   WEIGHT: que tan seguido aparece comparado con los demas (mayor = mas frecuente)
--   SPRITE: nombre base de los dibujos (se agrega _1 y _2, los dos cuadros de la animacion)
--   ANIM_TIME: segundos que dura cada cuadro de la animacion
--   WOBBLE / WOBBLE_SPEED (opcionales): hacen que el enemigo avance en zigzag en vez de en linea recta.
--     WOBBLE es cuanto se desvia hacia los lados (0 = recto, 1 = mucho) y WOBBLE_SPEED que tan rapido cambia.
--   KEEP_DISTANCE (opcional): los enemigos que atacan a distancia no se acercan mas que esto al jugador
--     (retroceden si se les acerca). ATTACK = "shoot" (lanza bolas) o "bolt" (marca una zona y cae un rayo);
--     ATTACK_COOLDOWN: segundos entre ataques. Solo atacan cuando se ven en pantalla.
--     Tambien existe ATTACK = "beam" (linea de aviso y rayo hacia el jugador), "fan" (abanico de bolas, FAN_COUNT y
--     FAN_SPREAD) y "mixed" (alterna abanico y zona de rayo). Con las rondas atacan mas seguido (ver Difficulty).
--   CHARGE (opcional): el enemigo corre hacia el jugador y, al estar a TRIGGER pixeles, se frena (WINDUP segundos,
--     marca la direccion), se lanza en linea recta (DASH_SPEED durante DASH_TIME) y descansa REST segundos.
--   NO_ELITE (opcional): true si nunca puede salir como elite (los muy rapidos y los que ya tienen mucha vida o una mecanica propia)
--   SCALE (opcional): agranda el dibujo (los jefes usan los dibujos de otros enemigos, ampliados).
EnemyTypes = {
    FANTASMA = {
        RADIUS = 7, SPEED = 40, HP = 3, DAMAGE = 1, MIN_ROUND = 1, WEIGHT = 100,
        SPRITE = "images/enemies/fantasma", ANIM_TIME = 0.3,
    },
    -- Rapido y fragil: aletea muy seguido
    MURCIELAGO = {
        RADIUS = 6, SPEED = 70, HP = 2, DAMAGE = 1, MIN_ROUND = 2, WEIGHT = 50,
        SPRITE = "images/enemies/murcielago", ANIM_TIME = 0.12,
        NO_ELITE = true, -- muy rapido: como elite se pegaria al jugador y seria imposible de matar
    },
    -- Rapida y erratica: avanza en zigzag
    ARANA = {
        RADIUS = 6, SPEED = 55, HP = 2, DAMAGE = 1, MIN_ROUND = 3, WEIGHT = 35,
        SPRITE = "images/enemies/arana", ANIM_TIME = 0.15,
        WOBBLE = 1.0, WOBBLE_SPEED = 5,
    },
    -- Mago: se mantiene a distancia y lanza bolas lentas hacia el jugador
    MAGO = {
        RADIUS = 7, SPEED = 32, HP = 8, DAMAGE = 1, MIN_ROUND = 3, WEIGHT = 22,
        SPRITE = "images/enemies/mago", ANIM_TIME = 0.35,
        NO_ELITE = true,
        KEEP_DISTANCE = 110, ATTACK = "shoot", ATTACK_COOLDOWN = 2.4, -- en rondas altas dispara varias bolas y mas seguido
    },
    -- Ojo: flota a distancia, apunta una linea hacia el jugador y, tras un aviso, dispara un rayo por ella (hay que salirse)
    OJO = {
        RADIUS = 7, SPEED = 26, HP = 10, DAMAGE = 1, MIN_ROUND = 5, WEIGHT = 16,
        SPRITE = "images/enemies/ojo", ANIM_TIME = 0.4,
        NO_ELITE = true,
        KEEP_DISTANCE = 130, ATTACK = "beam", ATTACK_COOLDOWN = 4.5,
    },
    -- Toro: corre, se frena un momento marcando la direccion y se lanza en linea recta (esquivalo de lado)
    TORO = {
        RADIUS = 11, SPEED = 35, HP = 14, DAMAGE = 2, MIN_ROUND = 4, WEIGHT = 14,
        SPRITE = "images/enemies/toro", ANIM_TIME = 0.3,
        NO_ELITE = true,
        CHARGE = { TRIGGER = 140, WINDUP = 0.8, DASH_TIME = 0.7, DASH_SPEED = 190, REST = 1.0 },
    },
    -- Tanque: lento, muy resistente y hace el doble de dano
    OSO = {
        RADIUS = 11, SPEED = 22, HP = 10, DAMAGE = 2, MIN_ROUND = 4, WEIGHT = 18,
        SPRITE = "images/enemies/oso", ANIM_TIME = 0.35,
    },
}

-- El jefe no esta en LIST (no sale al azar): aparece solo al empezar cada ronda multiplo de
-- Difficulty.BOSS_EVERY. GEMS es cuantas gemas suelta al morir (los demas sueltan 1).
-- Hay dos jefes distintos y se turnan: el primero (ronda 5) es un murcielago que se lanza en picada y el segundo
-- (ronda 10) un archimago que dispara abanicos de bolas y rayos; despues vuelve el primero (ronda 15), y asi.
EnemyTypes.BOSS = {
    NAME = "Murcielago",
    RADIUS = 14, SPEED = 38, HP = 40, DAMAGE = 2, MIN_ROUND = 1, WEIGHT = 0,
    SPRITE = "images/enemies/jefe", ANIM_TIME = 0.15,
    GEMS = 12, BOSS = true,
    CHARGE = { TRIGGER = 170, WINDUP = 0.9, DASH_TIME = 0.8, DASH_SPEED = 170, REST = 1.4 },
}
EnemyTypes.ARCHIMAGO = {
    NAME = "Archimago",
    RADIUS = 17, SPEED = 30, HP = 70, DAMAGE = 2, MIN_ROUND = 1, WEIGHT = 0,
    SPRITE = "images/enemies/mago", SCALE = 2, ANIM_TIME = 0.35,
    GEMS = 16, BOSS = true,
    KEEP_DISTANCE = 120, ATTACK = "mixed", ATTACK_COOLDOWN = 2.2, FAN_COUNT = 5, FAN_SPREAD = 0.3,
}
-- Orden en que llegan los jefes (el de la ronda 5 es el primero, el de la 10 el segundo, y asi, dando la vuelta)
EnemyTypes.BOSSES = { EnemyTypes.BOSS, EnemyTypes.ARCHIMAGO }

-- Lista de los tipos que pueden aparecer en el juego
EnemyTypes.LIST = {
    EnemyTypes.FANTASMA,
    EnemyTypes.MURCIELAGO,
    EnemyTypes.ARANA,
    EnemyTypes.OSO,
    EnemyTypes.TORO,
    EnemyTypes.MAGO,
    EnemyTypes.OJO,
}
