'-----------------------------------------------------------------------------------------------------------------------
' Background visual animations
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$UNSTABLE:TYPEFIELDS

'$INCLUDE:'../common/Bounds2f.bi'
'$INCLUDE:'../common/Vector2f.bi'
'$INCLUDE:'../common/Vector3f.bi'

' Background constants
CONST BACKGROUND_MODE_NONE& = 0&
CONST BACKGROUND_MODE_STARS& = 1&
CONST BACKGROUND_MODE_SNAKES& = 2&
CONST BACKGROUND_MODE_FIREWORKS& = 3&
CONST BACKGROUND_MODE_FIRE& = 4&
CONST BACKGROUND_MODE_PLASMA& = 5&
CONST BACKGROUND_MODE_BALLS& = 6&
CONST BACKGROUND_MODE_MATRIX& = 7&
CONST BACKGROUND_MODE_GRID& = 8&
CONST BACKGROUND_MODE_FISHTANK& = 9&
CONST BACKGROUND_MODE_FIRST& = BACKGROUND_MODE_STARS
CONST BACKGROUND_MODE_LAST& = BACKGROUND_MODE_FISHTANK&
CONST __BACKGROUND_FIREWORK_ROCKETS& = 6& ' simultaneous firework rockets
CONST __BACKGROUND_FIREWORK_PARTICLES& = 192& ' total firework particle pool (32 per rocket)
CONST __BACKGROUND_BALL_COUNT& = 20& ' bouncing kinetic balls
CONST __BACKGROUND_FISH_COUNT& = 24& ' swimming aquarium fish
CONST __BACKGROUND_KELP_COUNT& = 18& ' swaying kelp stalks
CONST __BACKGROUND_BUBBLE_COUNT& = 28& ' rising aeration bubbles
CONST __BACKGROUND_GRID_STAR_COUNT& = 56& ' twinkling sky stars in cyber grid

TYPE __Background_Star
    p AS Vector3f ' position (x, y, z)
    a AS SINGLE ' angle
    c AS _UNSIGNED LONG ' color
    prevX AS SINGLE ' previous screen X position for motion trails
    prevY AS SINGLE ' previous screen Y position for motion trails
    speed AS SINGLE ' individual star velocity multiplier
END TYPE

TYPE __Background_Starfield
    _DYNAMIC stars(0 TO 0) AS __Background_Star
    count AS LONG
    rollAngle AS SINGLE
    rollSpeed AS SINGLE
    warpTimer AS LONG
    swayTimer AS SINGLE
    swayTimerY AS SINGLE
    cometActive AS _BYTE
    cometX AS SINGLE
    cometY AS SINGLE
    cometVX AS SINGLE
    cometVY AS SINGLE
    cometLife AS LONG
    cometCooldown AS LONG
END TYPE

TYPE __Background_Snake
    p AS STRING ' position buffer (x = 1 byte, y = 1 byte)
    position AS Vector2f ' continuous sub-character position
    direction AS Vector2f ' continuous direction unit vector
    turnRate AS SINGLE ' angular velocity (radians per frame)
    speed AS SINGLE ' speed in characters per frame
    c AS _UNSIGNED LONG ' color
END TYPE

TYPE __Background_Snakes
    _DYNAMIC snakes(0 TO 0) AS __Background_Snake
    _DYNAMIC grid(0 TO 0, 0 TO 0) AS _BYTE
    gridW AS LONG
    gridH AS LONG
    count AS LONG
END TYPE

TYPE __Background_Rocket
    position AS Vector2f
    velocity AS Vector2f
    targetY AS SINGLE
    state AS LONG ' 0 = idle/countdown, 1 = ascending, 2 = detonated
    countdown AS LONG
    c AS _UNSIGNED LONG
END TYPE

TYPE __Background_FireworkParticle
    position AS Vector2f
    velocity AS Vector2f
    life AS SINGLE
    maxLife AS SINGLE
    c AS _UNSIGNED LONG
    active AS _BYTE
END TYPE

TYPE __Background_Fireworks
    rockets(1 TO __BACKGROUND_FIREWORK_ROCKETS) AS __Background_Rocket
    particles(1 TO __BACKGROUND_FIREWORK_PARTICLES) AS __Background_FireworkParticle
    count AS LONG
END TYPE

TYPE __Background_Fire
    _DYNAMIC grid(0 TO 0, 0 TO 0) AS _BYTE
    _DYNAMIC decayRate(0 TO 0) AS SINGLE
    gridW AS LONG
    gridH AS LONG
    phase1 AS SINGLE
    phase2 AS SINGLE
    phase3 AS SINGLE
    flareX AS LONG
    flareIntensity AS SINGLE
    flareTimer AS LONG
END TYPE

TYPE __Background_Plasma
    _DYNAMIC sinLUT(0 TO 0) AS LONG
    tick1 AS LONG
    tick2 AS LONG
    tick3 AS LONG
    lutReady AS _BYTE
END TYPE

TYPE __Background_Ball
    position AS Vector2f
    velocity AS Vector2f
    radius AS SINGLE
    c AS _UNSIGNED LONG
    trailX(1 TO 4) AS LONG
    trailY(1 TO 4) AS LONG
END TYPE

TYPE __Background_Balls
    balls(1 TO __BACKGROUND_BALL_COUNT) AS __Background_Ball
    count AS LONG
END TYPE

TYPE __Background_MatrixDrop
    y AS SINGLE
    speed AS SINGLE
    length AS LONG
    active AS _BYTE
    countdown AS LONG
    charSeed AS LONG
END TYPE

TYPE __Background_Matrix
    _DYNAMIC drops(1 TO 1) AS __Background_MatrixDrop
END TYPE

TYPE __Background_Grid
    scrollZ AS SINGLE
    starCount AS LONG
    stars(1 TO __BACKGROUND_GRID_STAR_COUNT) AS Vector2f
    starBlink(1 TO __BACKGROUND_GRID_STAR_COUNT) AS SINGLE
END TYPE

TYPE __Background_Fish
    x AS SINGLE
    y AS SINGLE
    baseY AS SINGLE
    dx AS SINGLE
    swimPhase AS SINGLE
    swimSpeed AS SINGLE
    species AS LONG
    bodyLen AS LONG
    cHead AS _UNSIGNED LONG
    cBody AS _UNSIGNED LONG
    cTail AS _UNSIGNED LONG
    layer AS LONG
END TYPE

TYPE __Background_KelpStalk
    rootX AS LONG
    height AS LONG
    swayPhase AS SINGLE
    swayFlex AS SINGLE
    layer AS LONG
END TYPE

TYPE __Background_Bubble
    x AS SINGLE
    y AS SINGLE
    baseX AS SINGLE
    speed AS SINGLE
    wobblePhase AS SINGLE
    active AS _BYTE
END TYPE

TYPE __Background_Fishtank
    fish(1 TO __BACKGROUND_FISH_COUNT) AS __Background_Fish
    kelp(1 TO __BACKGROUND_KELP_COUNT) AS __Background_KelpStalk
    bubbles(1 TO __BACKGROUND_BUBBLE_COUNT) AS __Background_Bubble
    waterPhase AS SINGLE
    crabX AS SINGLE
    crabDir AS SINGLE
    fishCount AS LONG
    kelpCount AS LONG
    bubbleCount AS LONG
END TYPE

TYPE Background
    starfield AS __Background_Starfield
    snakes AS __Background_Snakes
    fireworks AS __Background_Fireworks
    fire AS __Background_Fire
    plasma AS __Background_Plasma
    balls AS __Background_Balls
    matrix AS __Background_Matrix
    grid AS __Background_Grid
    fishtank AS __Background_Fishtank
    mode AS LONG
    viewport AS Bounds2f
    size AS Vector2f
END TYPE

''' @brief Initializes all visual background effects within a specified viewport.
''' @param ctx Background context to initialize.
''' @param viewport Rectangular viewport defining rendering bounds.
DECLARE SUB Background_InitializeEx (ctx AS Background, viewport AS Bounds2f)

''' @brief Initializes all visual background effects using full-screen bounds (0, 0) - (_WIDTH, _HEIGHT).
''' @param ctx Background context to initialize.
DECLARE SUB Background_Initialize (ctx AS Background)

''' @brief Updates and renders the active background effect.
''' @param ctx Background context.
DECLARE SUB Background_UpdateAndDraw (ctx AS Background)

''' @brief Randomly selects a background mode from the available modes.
''' @param ctx Background context.
DECLARE SUB Background_SetRandomMode (ctx AS Background)

''' @brief Cycles to the next available background effect mode.
''' @param ctx Background context.
DECLARE SUB Background_CycleMode (ctx AS Background)

''' @brief Returns human-readable name of the given background mode.
''' @param mode Background mode ID.
''' @return Mode name string.
DECLARE FUNCTION Background_GetModeName (mode AS LONG) AS STRING
