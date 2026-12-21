'-----------------------------------------------------------------------------------------------------------------------
' Input - Unified Keyboard, Mouse, Game Controller & Window Event System for QB64-PE
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/Math.bi'
'$INCLUDE:'../common/Asc.bi'
'$INCLUDE:'../common/Vector2f.bi'
'$INCLUDE:'../common/Bounds2f.bi'
'$INCLUDE:'../common/Time.bi'

' Standard ASCII Keys
CONST KEY_SPACE& = _ASC_SPACE
CONST KEY_EXCLAMATION& = _ASC_EXCLAMATION
CONST KEY_QUOTE& = _ASC_QUOTE
CONST KEY_HASH& = _ASC_HASH
CONST KEY_DOLLAR& = _ASC_DOLLAR
CONST KEY_PERCENT& = _ASC_PERCENT
CONST KEY_AMPERSAND& = _ASC_AMPERSAND
CONST KEY_APOSTROPHE& = _ASC_APOSTROPHE
CONST KEY_LEFTBRACKET& = _ASC_LEFTBRACKET
CONST KEY_RIGHTBRACKET& = _ASC_RIGHTBRACKET
CONST KEY_ASTERISK& = _ASC_ASTERISK
CONST KEY_PLUS& = _ASC_PLUS
CONST KEY_COMMA& = _ASC_COMMA
CONST KEY_MINUS& = _ASC_MINUS
CONST KEY_FULLSTOP& = _ASC_FULLSTOP
CONST KEY_FORWARDSLASH& = _ASC_FORWARDSLASH
CONST KEY_0& = ASC_0
CONST KEY_1& = ASC_1
CONST KEY_2& = ASC_2
CONST KEY_3& = ASC_3
CONST KEY_4& = ASC_4
CONST KEY_5& = ASC_5
CONST KEY_6& = ASC_6
CONST KEY_7& = ASC_7
CONST KEY_8& = ASC_8
CONST KEY_9& = ASC_9
CONST KEY_COLON& = _ASC_COLON
CONST KEY_SEMICOLON& = _ASC_SEMICOLON
CONST KEY_LESSTHAN& = _ASC_LESSTHAN
CONST KEY_EQUAL& = _ASC_EQUAL
CONST KEY_GREATERTHAN& = _ASC_GREATERTHAN
CONST KEY_QUESTION& = _ASC_QUESTION
CONST KEY_ATSIGN& = _ASC_ATSIGN
CONST KEY_UPPER_A& = ASC_UPPER_A
CONST KEY_UPPER_B& = ASC_UPPER_B
CONST KEY_UPPER_C& = ASC_UPPER_C
CONST KEY_UPPER_D& = ASC_UPPER_D
CONST KEY_UPPER_E& = ASC_UPPER_E
CONST KEY_UPPER_F& = ASC_UPPER_F
CONST KEY_UPPER_G& = ASC_UPPER_G
CONST KEY_UPPER_H& = ASC_UPPER_H
CONST KEY_UPPER_I& = ASC_UPPER_I
CONST KEY_UPPER_J& = ASC_UPPER_J
CONST KEY_UPPER_K& = ASC_UPPER_K
CONST KEY_UPPER_L& = ASC_UPPER_L
CONST KEY_UPPER_M& = ASC_UPPER_M
CONST KEY_UPPER_N& = ASC_UPPER_N
CONST KEY_UPPER_O& = ASC_UPPER_O
CONST KEY_UPPER_P& = ASC_UPPER_P
CONST KEY_UPPER_Q& = ASC_UPPER_Q
CONST KEY_UPPER_R& = ASC_UPPER_R
CONST KEY_UPPER_S& = ASC_UPPER_S
CONST KEY_UPPER_T& = ASC_UPPER_T
CONST KEY_UPPER_U& = ASC_UPPER_U
CONST KEY_UPPER_V& = ASC_UPPER_V
CONST KEY_UPPER_W& = ASC_UPPER_W
CONST KEY_UPPER_X& = ASC_UPPER_X
CONST KEY_UPPER_Y& = ASC_UPPER_Y
CONST KEY_UPPER_Z& = ASC_UPPER_Z
CONST KEY_LEFTSQUAREBRACKET& = _ASC_LEFTSQUAREBRACKET
CONST KEY_BACKSLASH& = _ASC_BACKSLASH
CONST KEY_RIGHTSQUAREBRACKET& = _ASC_RIGHTSQUAREBRACKET
CONST KEY_CARET& = _ASC_CARET
CONST KEY_UNDERSCORE& = _ASC_UNDERSCORE
CONST KEY_GRAVE& = _ASC_GRAVE
CONST KEY_LOWER_A& = ASC_LOWER_A
CONST KEY_LOWER_B& = ASC_LOWER_B
CONST KEY_LOWER_C& = ASC_LOWER_C
CONST KEY_LOWER_D& = ASC_LOWER_D
CONST KEY_LOWER_E& = ASC_LOWER_E
CONST KEY_LOWER_F& = ASC_LOWER_F
CONST KEY_LOWER_G& = ASC_LOWER_G
CONST KEY_LOWER_H& = ASC_LOWER_H
CONST KEY_LOWER_I& = ASC_LOWER_I
CONST KEY_LOWER_J& = ASC_LOWER_J
CONST KEY_LOWER_K& = ASC_LOWER_K
CONST KEY_LOWER_L& = ASC_LOWER_L
CONST KEY_LOWER_M& = ASC_LOWER_M
CONST KEY_LOWER_N& = ASC_LOWER_N
CONST KEY_LOWER_O& = ASC_LOWER_O
CONST KEY_LOWER_P& = ASC_LOWER_P
CONST KEY_LOWER_Q& = ASC_LOWER_Q
CONST KEY_LOWER_R& = ASC_LOWER_R
CONST KEY_LOWER_S& = ASC_LOWER_S
CONST KEY_LOWER_T& = ASC_LOWER_T
CONST KEY_LOWER_U& = ASC_LOWER_U
CONST KEY_LOWER_V& = ASC_LOWER_V
CONST KEY_LOWER_W& = ASC_LOWER_W
CONST KEY_LOWER_X& = ASC_LOWER_X
CONST KEY_LOWER_Y& = ASC_LOWER_Y
CONST KEY_LOWER_Z& = ASC_LOWER_Z
CONST KEY_LEFTCURLYBRACKET& = _ASC_LEFTCURLYBRACKET
CONST KEY_VERTICALBAR& = _ASC_VERTICALBAR
CONST KEY_RIGHTCURLYBRACKET& = _ASC_RIGHTCURLYBRACKET
CONST KEY_TILDE& = _ASC_TILDE

' Control and Extended Keys
CONST KEY_ESCAPE& = _KEY_ESC
CONST KEY_ENTER& = _KEY_ENTER
CONST KEY_TAB& = _KEY_TAB
CONST KEY_BACKSPACE& = _KEY_BACKSPACE
CONST KEY_INSERT& = _KEY_INSERT
CONST KEY_DELETE& = _KEY_DELETE
CONST KEY_HOME& = _KEY_HOME
CONST KEY_END& = _KEY_END
CONST KEY_PAGEUP& = _KEY_PAGEUP
CONST KEY_PAGE_UP& = _KEY_PAGEUP
CONST KEY_PAGEDOWN& = _KEY_PAGEDOWN
CONST KEY_PAGE_DOWN& = _KEY_PAGEDOWN
CONST KEY_UP& = _KEY_UP
CONST KEY_DOWN& = _KEY_DOWN
CONST KEY_LEFT& = _KEY_LEFT
CONST KEY_RIGHT& = _KEY_RIGHT
CONST KEY_F1& = _KEY_F1
CONST KEY_F2& = _KEY_F2
CONST KEY_F3& = _KEY_F3
CONST KEY_F4& = _KEY_F4
CONST KEY_F5& = _KEY_F5
CONST KEY_F6& = _KEY_F6
CONST KEY_F7& = _KEY_F7
CONST KEY_F8& = _KEY_F8
CONST KEY_F9& = _KEY_F9
CONST KEY_F10& = _KEY_F10
CONST KEY_F11& = _KEY_F11
CONST KEY_F12& = _KEY_F12

' Virtual Key Modifiers
CONST KEY_LSHIFT& = _KEY_LSHIFT
CONST KEY_RSHIFT& = _KEY_RSHIFT
CONST KEY_LCTRL& = _KEY_LCTRL
CONST KEY_RCTRL& = _KEY_RCTRL
CONST KEY_LALT& = _KEY_LALT
CONST KEY_RALT& = _KEY_RALT
CONST KEY_LSUPER& = 100311&
CONST KEY_RSUPER& = 100312&

' Mouse Button Constants
CONST MOUSE_BUTTON_LEFT& = 1&
CONST MOUSE_BUTTON_1& = MOUSE_BUTTON_LEFT
CONST MOUSE_BUTTON_RIGHT& = 2&
CONST MOUSE_BUTTON_2& = MOUSE_BUTTON_RIGHT
CONST MOUSE_BUTTON_MIDDLE& = 3&
CONST MOUSE_BUTTON_CENTER& = MOUSE_BUTTON_MIDDLE
CONST MOUSE_BUTTON_3& = MOUSE_BUTTON_MIDDLE
CONST MOUSE_BUTTON_4& = 4&
CONST MOUSE_BUTTON_5& = 5&
CONST MOUSE_BUTTON_6& = 6&
CONST MOUSE_BUTTON_7& = 7&
CONST MOUSE_BUTTON_8& = 8&
CONST MOUSE_BUTTON_FIRST& = MOUSE_BUTTON_1
CONST MOUSE_BUTTON_LAST& = MOUSE_BUTTON_8

' Gamepad Button Constants (Standard 10-Button Layout)
CONST GAMEPAD_BUTTON_A& = 1&
CONST GAMEPAD_BUTTON_B& = 2&
CONST GAMEPAD_BUTTON_X& = 3&
CONST GAMEPAD_BUTTON_Y& = 4&
CONST GAMEPAD_BUTTON_LB& = 5&
CONST GAMEPAD_BUTTON_RB& = 6&
CONST GAMEPAD_BUTTON_LT& = 7&
CONST GAMEPAD_BUTTON_RT& = 8&
CONST GAMEPAD_BUTTON_BACK& = 9&
CONST GAMEPAD_BUTTON_START& = 10&
CONST GAMEPAD_BUTTON_FIRST& = 1&
CONST GAMEPAD_BUTTON_LAST& = 10&

' Gamepad Axis Constants
CONST GAMEPAD_AXIS_LX& = 1&
CONST GAMEPAD_AXIS_LY& = 2&
CONST GAMEPAD_AXIS_RX& = 3&
CONST GAMEPAD_AXIS_RY& = 4&
CONST GAMEPAD_AXIS_DEADZONE_DEFAULT# = 0.20#

' Internal Structures
TYPE __Input_MouseButtonState
    isDown AS _BYTE
    wasPressed AS _BYTE
    wasClicked AS _BYTE
    downPosition AS Vector2f
    upPosition AS Vector2f
    clickedBounds AS Bounds2f
END TYPE

TYPE __Input_MouseEvent
    position AS Vector2f
    lastPosition AS Vector2f
    delta AS Vector2f
    posX AS DOUBLE
    posY AS DOUBLE
    lastPosX AS DOUBLE
    lastPosY AS DOUBLE
    deltaX AS DOUBLE
    deltaY AS DOUBLE
    scrollWheelValue AS DOUBLE
    button(MOUSE_BUTTON_first TO MOUSE_BUTTON_last) AS __Input_MouseButtonState
END TYPE

TYPE __Input_GamepadButtonState
    isDown AS _BYTE
    wasPressed AS _BYTE
    wasReleased AS _BYTE
END TYPE

TYPE __Input_GamepadState
    isConnected AS _BYTE
    devIdx AS LONG
    lastAxisCount AS LONG
    lastBtnCount AS LONG
    stickLX AS DOUBLE
    stickLY AS DOUBLE
    stickRX AS DOUBLE
    stickRY AS DOUBLE
    dpadX AS DOUBLE
    dpadY AS DOUBLE
    lastStickLX AS DOUBLE
    lastStickLY AS DOUBLE
    rawAxis(1 TO 8) AS DOUBLE
    rawBtn(GAMEPAD_BUTTON_FIRST TO GAMEPAD_BUTTON_LAST) AS _BYTE
    btn(GAMEPAD_BUTTON_FIRST TO GAMEPAD_BUTTON_LAST) AS __Input_GamepadButtonState
END TYPE

TYPE __Input_WindowState
    shouldClose AS _BYTE
    resized AS _BYTE
    size AS Vector2f
END TYPE

TYPE __Input
    initialized AS _BYTE
    kbdKeyCode AS LONG
    isMouseEvent AS _BYTE
    mse AS __Input_MouseEvent
    isWindowEvent AS _BYTE
    win AS __Input_WindowState
    isGamepadEvent AS _BYTE
    gp(1 TO 2) AS __Input_GamepadState
    deadzone AS DOUBLE
    navUp AS _BYTE
    navDown AS _BYTE
    navLeft AS _BYTE
    navRight AS _BYTE
    navConfirm AS _BYTE
    navCancel AS _BYTE
    navPageUp AS _BYTE
    navPageDown AS _BYTE
    gpNavActive AS _BYTE
    gpHeldUp AS _BYTE
    gpHeldDown AS _BYTE
    gpHeldLeft AS _BYTE
    gpHeldRight AS _BYTE
    gpNextTickUp AS _INTEGER64
    gpNextTickDown AS _INTEGER64
    gpNextTickLeft AS _INTEGER64
    gpNextTickRight AS _INTEGER64
END TYPE

DIM __Input AS __Input

''' @brief Applies symmetric deadzone filtering to a normalized axis value in [-1.0, 1.0].
FUNCTION __Input_ApplyDeadzone (rawValue AS DOUBLE, deadzone AS DOUBLE) AS DOUBLE
    DIM norm AS DOUBLE: norm = _CLAMP(rawValue, -1#, 1#)
    IF ABS(norm) >= deadzone THEN __Input_ApplyDeadzone = norm
END FUNCTION

''' @brief Evaluates initial press and held auto-repeat pulses for a directional input.
FUNCTION __Input_EvalNavRepeat (isHeld AS _BYTE, wasHeld AS _BYTE, nextTick AS _INTEGER64, nowTick AS _INTEGER64) AS _BYTE
    IF isHeld THEN
        IF NOT wasHeld THEN
            nextTick = nowTick + CLNG(TIME_TICKS_PER_SECOND * 0.35#)
            __Input_EvalNavRepeat = _TRUE
        ELSEIF nowTick >= nextTick THEN
            nextTick = nowTick + CLNG(TIME_TICKS_PER_SECOND * 0.08#)
            __Input_EvalNavRepeat = _TRUE
        END IF
    ELSE
        nextTick = 0
    END IF
END FUNCTION

''' @brief Updates input manager internals, polling keyboard, mouse, gamepads, and window events.
''' Run this once per frame in the main application loop.
SUB Input_Update
    SHARED __Input AS __Input

    STATIC lastMBDown(MOUSE_BUTTON_FIRST TO MOUSE_BUTTON_LAST) AS _BYTE
    STATIC lastGPDown(1 TO 2, GAMEPAD_BUTTON_FIRST TO GAMEPAD_BUTTON_LAST) AS _BYTE

    ' One-time subsystem initialization (enumerate up to 2 [CONTROLLER] devices)
    IF NOT __Input.initialized THEN
        DIM totalDevs AS LONG: totalDevs = _DEVICES
        DIM foundGP AS LONG: foundGP = 0
        DIM dIdx AS LONG
        FOR dIdx = 1 TO totalDevs
            IF INSTR(_DEVICE$(dIdx), "[CONTROLLER]") > 0 THEN
                foundGP = foundGP + 1
                IF foundGP <= 2 THEN
                    __Input.gp(foundGP).devIdx = dIdx
                    __Input.gp(foundGP).isConnected = _TRUE
                    __Input.gp(foundGP).lastAxisCount = _LASTAXIS(dIdx)
                    __Input.gp(foundGP).lastBtnCount = _LASTBUTTON(dIdx)
                END IF
            END IF
        NEXT dIdx
        __Input.deadzone = GAMEPAD_AXIS_DEADZONE_DEFAULT
        __Input.initialized = _TRUE
    END IF

    ' 1. Poll Keyboard
    __Input.kbdKeyCode = _KEYHIT

    ' 2. Reset Mouse Transient State
    __Input.isMouseEvent = _FALSE
    __Input.mse.lastPosition = __Input.mse.position
    __Input.mse.lastPosX = __Input.mse.posX
    __Input.mse.lastPosY = __Input.mse.posY
    __Input.mse.scrollWheelValue = 0#
    __Input.mse.delta.x = 0!
    __Input.mse.delta.y = 0!
    __Input.mse.deltaX = 0#
    __Input.mse.deltaY = 0#

    DIM i AS LONG
    FOR i = MOUSE_BUTTON_FIRST TO MOUSE_BUTTON_LAST
        __Input.mse.button(i).wasPressed = _FALSE
        __Input.mse.button(i).wasClicked = _FALSE
    NEXT i

    ' 3. Process Pending Mouse Events
    DO WHILE _MOUSEINPUT
        __Input.isMouseEvent = _TRUE

        __Input.mse.posX = _MOUSEX
        __Input.mse.posY = _MOUSEY
        Vector2f_Set __Input.mse.posX, __Input.mse.posY, __Input.mse.position
        __Input.mse.scrollWheelValue = __Input.mse.scrollWheelValue + _MOUSEWHEEL

        FOR i = MOUSE_BUTTON_FIRST TO MOUSE_BUTTON_LAST
            DIM currentDown AS _BYTE: currentDown = _MOUSEBUTTON(i)

            IF currentDown _ANDALSO NOT lastMBDown(i) THEN
                __Input.mse.button(i).downPosition = __Input.mse.position
                __Input.mse.button(i).clickedBounds.lt = __Input.mse.position
                __Input.mse.button(i).wasPressed = _TRUE
            ELSEIF NOT currentDown _ANDALSO lastMBDown(i) THEN
                __Input.mse.button(i).upPosition = __Input.mse.position
                __Input.mse.button(i).clickedBounds.rb = __Input.mse.position
                Bounds2f_Sanitize __Input.mse.button(i).clickedBounds
                __Input.mse.button(i).wasClicked = _TRUE
            END IF

            __Input.mse.button(i).isDown = currentDown
            lastMBDown(i) = currentDown
        NEXT i
    LOOP

    ' Compute mouse delta for the frame
    __Input.mse.deltaX = __Input.mse.posX - __Input.mse.lastPosX
    __Input.mse.deltaY = __Input.mse.posY - __Input.mse.lastPosY
    Vector2f_Subtract __Input.mse.position, __Input.mse.lastPosition, __Input.mse.delta

    ' 4. Poll Game Controllers via _DEVICEINPUT / _AXIS / _BUTTON (preserves held state across frames)
    __Input.isGamepadEvent = _FALSE
    DIM gpIdx AS LONG
    FOR gpIdx = 1 TO 2
        DIM gpDev AS LONG: gpDev = __Input.gp(gpIdx).devIdx
        IF gpDev > 0 THEN
            DIM maxA AS LONG: maxA = _MIN(8, __Input.gp(gpIdx).lastAxisCount)
            DIM maxB AS LONG: maxB = _MIN(GAMEPAD_BUTTON_LAST, __Input.gp(gpIdx).lastBtnCount)

            DO WHILE _DEVICEINPUT(gpDev)
                DIM aIdx AS LONG
                FOR aIdx = 1 TO maxA
                    __Input.gp(gpIdx).rawAxis(aIdx) = _AXIS(aIdx)
                NEXT aIdx
                DIM bIdx AS LONG
                FOR bIdx = GAMEPAD_BUTTON_FIRST TO maxB
                    __Input.gp(gpIdx).rawBtn(bIdx) = (_BUTTON(bIdx) <> 0)
                NEXT bIdx
            LOOP

            __Input.gp(gpIdx).stickLX = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(1), __Input.deadzone)
            __Input.gp(gpIdx).stickLY = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(2), __Input.deadzone)
            IF __Input.gp(gpIdx).lastAxisCount >= 5 THEN
                __Input.gp(gpIdx).stickRX = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(4), __Input.deadzone)
                __Input.gp(gpIdx).stickRY = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(5), __Input.deadzone)
            ELSE
                __Input.gp(gpIdx).stickRX = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(3), __Input.deadzone)
                __Input.gp(gpIdx).stickRY = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(4), __Input.deadzone)
            END IF
            IF __Input.gp(gpIdx).lastAxisCount >= 7 THEN
                __Input.gp(gpIdx).dpadX = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(6), __Input.deadzone)
                __Input.gp(gpIdx).dpadY = __Input_ApplyDeadzone(__Input.gp(gpIdx).rawAxis(7), __Input.deadzone)
            ELSE
                __Input.gp(gpIdx).dpadX = 0#
                __Input.gp(gpIdx).dpadY = 0#
            END IF

            IF __Input.gp(gpIdx).stickLX <> 0# _ORELSE __Input.gp(gpIdx).stickLY <> 0# _ORELSE __Input.gp(gpIdx).stickRX <> 0# _ORELSE __Input.gp(gpIdx).stickRY <> 0# _ORELSE __Input.gp(gpIdx).dpadX <> 0# _ORELSE __Input.gp(gpIdx).dpadY <> 0# THEN
                __Input.isGamepadEvent = _TRUE
            END IF

            DIM b AS LONG
            FOR b = GAMEPAD_BUTTON_FIRST TO GAMEPAD_BUTTON_LAST
                DIM btnDown AS _BYTE: btnDown = __Input.gp(gpIdx).rawBtn(b)
                __Input.gp(gpIdx).btn(b).wasPressed = (btnDown _ANDALSO NOT lastGPDown(gpIdx, b))
                __Input.gp(gpIdx).btn(b).wasReleased = (NOT btnDown _ANDALSO lastGPDown(gpIdx, b))
                __Input.gp(gpIdx).btn(b).isDown = btnDown

                IF btnDown _ORELSE __Input.gp(gpIdx).btn(b).wasPressed _ORELSE __Input.gp(gpIdx).btn(b).wasReleased THEN
                    __Input.isGamepadEvent = _TRUE
                END IF

                lastGPDown(gpIdx, b) = btnDown
            NEXT b
        ELSE
            __Input.gp(gpIdx).isConnected = _FALSE
            __Input.gp(gpIdx).stickLX = 0#
            __Input.gp(gpIdx).stickLY = 0#
            __Input.gp(gpIdx).stickRX = 0#
            __Input.gp(gpIdx).stickRY = 0#
            __Input.gp(gpIdx).dpadX = 0#
            __Input.gp(gpIdx).dpadY = 0#
        END IF
    NEXT gpIdx

    ' 5. Poll Window Events
    __Input.isWindowEvent = _FALSE
    __Input.win.shouldClose = _FALSE
    __Input.win.resized = _FALSE

    IF _RESIZE THEN
        __Input.isWindowEvent = _TRUE
        __Input.win.resized = _TRUE
        Vector2f_Set _RESIZEWIDTH, _RESIZEHEIGHT, __Input.win.size
    END IF

    IF _EXIT THEN
        __Input.isWindowEvent = _TRUE
        __Input.win.shouldClose = _TRUE
    END IF

    ' 6. Synthesize Discrete TUI Navigation Pulses (Left Stick + D-Pad with held auto-repeat)
    DIM sLX AS DOUBLE: sLX = __Input.gp(1).stickLX
    DIM sLY AS DOUBLE: sLY = __Input.gp(1).stickLY
    DIM dX AS DOUBLE: dX = __Input.gp(1).dpadX
    DIM dY AS DOUBLE: dY = __Input.gp(1).dpadY

    DIM heldUp AS _BYTE: heldUp = (sLY < -0.5# _ORELSE dY < -0.5#)
    DIM heldDown AS _BYTE: heldDown = (sLY > 0.5# _ORELSE dY > 0.5#)
    DIM heldLeft AS _BYTE: heldLeft = (sLX < -0.5# _ORELSE dX < -0.5#)
    DIM heldRight AS _BYTE: heldRight = (sLX > 0.5# _ORELSE dX > 0.5#)
    DIM nowTick AS _INTEGER64: nowTick = Time_GetTicks

    DIM gpUp AS _BYTE: gpUp = __Input_EvalNavRepeat(heldUp, __Input.gpHeldUp, __Input.gpNextTickUp, nowTick)
    DIM gpDown AS _BYTE: gpDown = __Input_EvalNavRepeat(heldDown, __Input.gpHeldDown, __Input.gpNextTickDown, nowTick)
    DIM gpLeft AS _BYTE: gpLeft = __Input_EvalNavRepeat(heldLeft, __Input.gpHeldLeft, __Input.gpNextTickLeft, nowTick)
    DIM gpRight AS _BYTE: gpRight = __Input_EvalNavRepeat(heldRight, __Input.gpHeldRight, __Input.gpNextTickRight, nowTick)

    __Input.gpHeldUp = heldUp
    __Input.gpHeldDown = heldDown
    __Input.gpHeldLeft = heldLeft
    __Input.gpHeldRight = heldRight

    DIM gpBtnNav AS _BYTE
    gpBtnNav = (__Input.gp(1).btn(GAMEPAD_BUTTON_A).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_B).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_Y).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_LB).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_RB).wasPressed)
    __Input.gpNavActive = (gpUp _ORELSE gpDown _ORELSE gpLeft _ORELSE gpRight _ORELSE gpBtnNav)

    __Input.navUp = (__Input.kbdKeyCode = _KEY_UP _ORELSE __Input.kbdKeyCode = 100208& _ORELSE gpUp)
    __Input.navDown = (__Input.kbdKeyCode = _KEY_DOWN _ORELSE __Input.kbdKeyCode = 100202& _ORELSE gpDown)
    __Input.navLeft = (__Input.kbdKeyCode = _KEY_LEFT _ORELSE __Input.kbdKeyCode = 100204& _ORELSE gpLeft)
    __Input.navRight = (__Input.kbdKeyCode = _KEY_RIGHT _ORELSE __Input.kbdKeyCode = 100206& _ORELSE gpRight)
    __Input.navConfirm = (__Input.kbdKeyCode = KEY_ENTER _ORELSE __Input.kbdKeyCode = 100271& _ORELSE __Input.kbdKeyCode = KEY_SPACE _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_A).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_START).wasPressed)
    __Input.navCancel = (__Input.kbdKeyCode = KEY_ESCAPE _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_B).wasPressed _ORELSE __Input.gp(1).btn(GAMEPAD_BUTTON_BACK).wasPressed)
    ' LB/RB are reserved for Tab/Shift+Tab focus cycling in TUI_Begin, not page scrolling
    __Input.navPageUp = (__Input.kbdKeyCode = _KEY_PAGEUP _ORELSE __Input.kbdKeyCode = 100209&)
    __Input.navPageDown = (__Input.kbdKeyCode = _KEY_PAGEDOWN _ORELSE __Input.kbdKeyCode = 100203&)

    __Input.gp(1).lastStickLX = sLX
    __Input.gp(1).lastStickLY = sLY
END SUB

''' @brief Alias of Input_Update for compatibility with GlyphUI code.
SUB Input_Poll
    Input_Update
END SUB

''' @brief Returns true if any event is pending (keyboard, mouse, window, or gamepad).
FUNCTION Input_HasEvent AS _BYTE
    SHARED __Input AS __Input
    Input_HasEvent = __Input.kbdKeyCode <> 0 _ORELSE __Input.isMouseEvent _ORELSE __Input.isWindowEvent _ORELSE __Input.isGamepadEvent
END FUNCTION

''' @brief Returns true if a keyboard key hit is pending.
FUNCTION Input_HasKeyboardEvent AS _BYTE
    SHARED __Input AS __Input
    Input_HasKeyboardEvent = __Input.kbdKeyCode <> 0
END FUNCTION

''' @brief Returns the last key code without consuming it.
FUNCTION Input_PeekKeyboardKey AS LONG
    SHARED __Input AS __Input
    Input_PeekKeyboardKey = __Input.kbdKeyCode
END FUNCTION

''' @brief Explicitly consumes the current keyboard key and resets navigation flags.
SUB Input_ConsumeKeyboardKey
    SHARED __Input AS __Input
    __Input.kbdKeyCode = 0
    __Input.navUp = _FALSE
    __Input.navDown = _FALSE
    __Input.navLeft = _FALSE
    __Input.navRight = _FALSE
    __Input.navConfirm = _FALSE
    __Input.navCancel = _FALSE
    __Input.navPageUp = _FALSE
    __Input.navPageDown = _FALSE
    __Input.gpNavActive = _FALSE
END SUB

''' @brief Consumes directional navigation pulses without touching pending keyboard keys.
SUB Input_ConsumeNav
    SHARED __Input AS __Input
    __Input.navUp = _FALSE
    __Input.navDown = _FALSE
    __Input.navLeft = _FALSE
    __Input.navRight = _FALSE
    __Input.navPageUp = _FALSE
    __Input.navPageDown = _FALSE
    __Input.gpNavActive = _FALSE
END SUB

''' @brief Returns true if gamepad navigation input fired this frame.
FUNCTION Input_IsGamepadNavActive AS _BYTE
    SHARED __Input AS __Input
    Input_IsGamepadNavActive = __Input.gpNavActive
END FUNCTION

''' @brief Checks if a specific key is currently held down.
FUNCTION Input_IsKeyDown (keyCode AS LONG) AS _BYTE
    Input_IsKeyDown = _KEYDOWN(keyCode)
END FUNCTION

''' @brief Alias of Input_IsKeyDown for compatibility.
FUNCTION Input_IsKeyPressed (keyCode AS LONG) AS _BYTE
    Input_IsKeyPressed = _KEYDOWN(keyCode)
END FUNCTION

''' @brief Returns true if Shift (left or right) is held down.
FUNCTION Input_IsShiftDown AS _BYTE
    Input_IsShiftDown = _KEYDOWN(KEY_LSHIFT) _ORELSE _KEYDOWN(KEY_RSHIFT)
END FUNCTION

''' @brief Returns true if Ctrl (left or right) is held down.
FUNCTION Input_IsCtrlDown AS _BYTE
    Input_IsCtrlDown = _KEYDOWN(KEY_LCTRL) _ORELSE _KEYDOWN(KEY_RCTRL)
END FUNCTION

''' @brief Returns true if Alt (left or right) is held down.
FUNCTION Input_IsAltDown AS _BYTE
    Input_IsAltDown = _KEYDOWN(KEY_LALT) _ORELSE _KEYDOWN(KEY_RALT)
END FUNCTION

''' @brief Returns true if the Super/Windows/Command key is held down.
FUNCTION Input_IsSuperDown AS _BYTE
    Input_IsSuperDown = _KEYDOWN(KEY_LSUPER) _ORELSE _KEYDOWN(KEY_RSUPER)
END FUNCTION

''' @brief Returns true if mouse activity occurred this frame.
FUNCTION Input_HasMouseEvent AS _BYTE
    SHARED __Input AS __Input
    Input_HasMouseEvent = __Input.isMouseEvent
END FUNCTION

''' @brief Returns the current mouse X coordinate.
FUNCTION Input_GetMouseX () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetMouseX = __Input.mse.posX
END FUNCTION

''' @brief Returns the current mouse Y coordinate.
FUNCTION Input_GetMouseY () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetMouseY = __Input.mse.posY
END FUNCTION

''' @brief Gets the current mouse position in a Vector2f.
SUB Input_GetMousePosition (position AS Vector2f)
    SHARED __Input AS __Input
    position = __Input.mse.position
END SUB

''' @brief Gets the current mouse position in scalar x and y coordinates.
SUB Input_GetMousePositionXY (x AS SINGLE, y AS SINGLE)
    SHARED __Input AS __Input
    x = __Input.mse.position.x
    y = __Input.mse.position.y
END SUB

''' @brief Returns the mouse X movement delta since the last frame.
FUNCTION Input_GetMouseDeltaX () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetMouseDeltaX = __Input.mse.deltaX
END FUNCTION

''' @brief Returns the mouse Y movement delta since the last frame.
FUNCTION Input_GetMouseDeltaY () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetMouseDeltaY = __Input.mse.deltaY
END FUNCTION

''' @brief Gets the mouse movement delta vector.
SUB Input_GetMouseDelta (delta AS Vector2f)
    SHARED __Input AS __Input
    delta = __Input.mse.delta
END SUB

''' @brief Gets the mouse movement delta in scalar dx and dy coordinates.
SUB Input_GetMouseDeltaXY (dx AS SINGLE, dy AS SINGLE)
    SHARED __Input AS __Input
    dx = __Input.mse.delta.x
    dy = __Input.mse.delta.y
END SUB

''' @brief Returns the accumulated mouse scroll wheel delta for the frame.
FUNCTION Input_GetMouseScrollWheelValue () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetMouseScrollWheelValue = __Input.mse.scrollWheelValue
END FUNCTION

''' @brief Alias of Input_GetMouseScrollWheelValue.
FUNCTION Input_GetMouseWheel () AS DOUBLE
    Input_GetMouseWheel = Input_GetMouseScrollWheelValue
END FUNCTION

''' @brief Explicitly consumes the accumulated mouse scroll wheel delta for the rest of the frame.
SUB Input_ConsumeMouseScrollWheel
    SHARED __Input AS __Input
    __Input.mse.scrollWheelValue = 0#
END SUB

''' @brief Checks if a mouse button is currently held down.
FUNCTION Input_IsMouseButtonDown (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_IsMouseButtonDown = __Input.mse.button(button).isDown
    END IF
END FUNCTION

''' @brief Checks if a mouse button is currently held down (alias of Input_IsMouseButtonDown).
FUNCTION Input_IsMouseButtonPressed (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_IsMouseButtonPressed = __Input.mse.button(button).isDown
    END IF
END FUNCTION

''' @brief Checks if a mouse button was pressed down during this frame.
FUNCTION Input_WasMouseButtonPressed (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_WasMouseButtonPressed = __Input.mse.button(button).wasPressed
    END IF
END FUNCTION

''' @brief Checks if a mouse button was pressed down during this frame and consumes the flag.
FUNCTION Input_GetMouseButtonPressed (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_GetMouseButtonPressed = __Input.mse.button(button).wasPressed
        __Input.mse.button(button).wasPressed = _FALSE
    END IF
END FUNCTION

''' @brief Checks if a mouse button was clicked (released) during this frame.
FUNCTION Input_WasMouseButtonClicked (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_WasMouseButtonClicked = __Input.mse.button(button).wasClicked
    END IF
END FUNCTION

''' @brief Checks if a mouse button was clicked during this frame and consumes the flag.
FUNCTION Input_GetMouseButtonClicked (button AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        Input_GetMouseButtonClicked = __Input.mse.button(button).wasClicked
        __Input.mse.button(button).wasClicked = _FALSE
    END IF
END FUNCTION

''' @brief Explicitly consumes the mouse button clicked flag.
SUB Input_ConsumeMouseButtonClick (button AS LONG)
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        __Input.mse.button(button).wasClicked = _FALSE
    END IF
END SUB

''' @brief Explicitly consumes the mouse button pressed flag.
SUB Input_ConsumeMouseButtonPress (button AS LONG)
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        __Input.mse.button(button).wasPressed = _FALSE
    END IF
END SUB

''' @brief Gets the position where the mouse button was pressed down.
SUB Input_GetMouseButtonDownPosition (button AS LONG, position AS Vector2f)
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        position = __Input.mse.button(button).downPosition
    END IF
END SUB

''' @brief Gets the position where the mouse button was released.
SUB Input_GetMouseButtonUpPosition (button AS LONG, position AS Vector2f)
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        position = __Input.mse.button(button).upPosition
    END IF
END SUB

''' @brief Gets the bounding box enclosing the mouse down and release positions.
SUB Input_GetMouseButtonClickBounds (button AS LONG, bounds AS Bounds2f)
    SHARED __Input AS __Input
    IF button >= MOUSE_BUTTON_FIRST _ANDALSO button <= MOUSE_BUTTON_LAST THEN
        bounds = __Input.mse.button(button).clickedBounds
    END IF
END SUB

''' @brief Tests if the mouse cursor is inside a rectangular region.
FUNCTION Input_IsMouseInRect (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE
    SHARED __Input AS __Input
    DIM minX AS SINGLE: minX = _MIN(x1, x2)
    DIM maxX AS SINGLE: maxX = _MAX(x1, x2)
    DIM minY AS SINGLE: minY = _MIN(y1, y2)
    DIM maxY AS SINGLE: maxY = _MAX(y1, y2)
    Input_IsMouseInRect = __Input.mse.position.x >= minX _ANDALSO __Input.mse.position.x <= maxX _ANDALSO __Input.mse.position.y >= minY _ANDALSO __Input.mse.position.y <= maxY
END FUNCTION

''' @brief Tests if the mouse cursor is inside a Bounds2f region.
FUNCTION Input_IsMouseInBounds (bounds AS Bounds2f) AS _BYTE
    Input_IsMouseInBounds = Input_IsMouseInRect(bounds.lt.x, bounds.lt.y, bounds.rb.x, bounds.rb.y)
END FUNCTION

''' @brief Tests if a mouse button was clicked inside a rectangular region (both press and release inside rect).
FUNCTION Input_IsMouseClickInRect (button AS LONG, x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE
    SHARED __Input AS __Input
    IF button < MOUSE_BUTTON_FIRST _ORELSE button > MOUSE_BUTTON_LAST THEN EXIT FUNCTION
    IF __Input.mse.button(button).wasClicked THEN
        DIM minX AS SINGLE: minX = _MIN(x1, x2)
        DIM maxX AS SINGLE: maxX = _MAX(x1, x2)
        DIM minY AS SINGLE: minY = _MIN(y1, y2)
        DIM maxY AS SINGLE: maxY = _MAX(y1, y2)
        DIM dx AS SINGLE: dx = __Input.mse.button(button).downPosition.x
        DIM dy AS SINGLE: dy = __Input.mse.button(button).downPosition.y
        DIM ux AS SINGLE: ux = __Input.mse.button(button).upPosition.x
        DIM uy AS SINGLE: uy = __Input.mse.button(button).upPosition.y
        DIM downInside AS _BYTE: downInside = (dx >= minX _ANDALSO dx <= maxX _ANDALSO dy >= minY _ANDALSO dy <= maxY)
        DIM upInside AS _BYTE: upInside = (ux >= minX _ANDALSO ux <= maxX _ANDALSO uy >= minY _ANDALSO uy <= maxY)
        Input_IsMouseClickInRect = downInside _ANDALSO upInside
    END IF
END FUNCTION

''' @brief Tests if a mouse button was clicked inside a Bounds2f region.
FUNCTION Input_IsMouseClickInBounds (button AS LONG, bounds AS Bounds2f) AS _BYTE
    Input_IsMouseClickInBounds = Input_IsMouseClickInRect(button, bounds.lt.x, bounds.lt.y, bounds.rb.x, bounds.rb.y)
END FUNCTION

''' @brief Tests if a mouse button was pressed inside a rectangular region.
FUNCTION Input_IsMousePressInRect (button AS LONG, x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE
    SHARED __Input AS __Input
    IF button < MOUSE_BUTTON_FIRST _ORELSE button > MOUSE_BUTTON_LAST THEN EXIT FUNCTION
    IF __Input.mse.button(button).wasPressed THEN
        DIM minX AS SINGLE: minX = _MIN(x1, x2)
        DIM maxX AS SINGLE: maxX = _MAX(x1, x2)
        DIM minY AS SINGLE: minY = _MIN(y1, y2)
        DIM maxY AS SINGLE: maxY = _MAX(y1, y2)
        DIM px AS SINGLE: px = __Input.mse.button(button).downPosition.x
        DIM py AS SINGLE: py = __Input.mse.button(button).downPosition.y
        Input_IsMousePressInRect = px >= minX _ANDALSO px <= maxX _ANDALSO py >= minY _ANDALSO py <= maxY
    END IF
END FUNCTION

''' @brief Tests if a mouse button was pressed inside a Bounds2f region.
FUNCTION Input_IsMousePressInBounds (button AS LONG, bounds AS Bounds2f) AS _BYTE
    Input_IsMousePressInBounds = Input_IsMousePressInRect(button, bounds.lt.x, bounds.lt.y, bounds.rb.x, bounds.rb.y)
END FUNCTION

''' @brief Returns true if gamepad activity occurred this frame.
FUNCTION Input_HasGamepadEvent AS _BYTE
    SHARED __Input AS __Input
    Input_HasGamepadEvent = __Input.isGamepadEvent
END FUNCTION

''' @brief Checks if a gamepad is connected.
FUNCTION Input_IsGamepadConnected (gamepadIndex AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        Input_IsGamepadConnected = __Input.gp(gamepadIndex).isConnected
    END IF
END FUNCTION

''' @brief Returns the normalized left stick X axis [-1.0, 1.0].
FUNCTION Input_GetGamepadStickLX (gamepadIndex AS LONG) AS DOUBLE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        Input_GetGamepadStickLX = __Input.gp(gamepadIndex).stickLX
    END IF
END FUNCTION

''' @brief Returns the normalized left stick Y axis [-1.0, 1.0].
FUNCTION Input_GetGamepadStickLY (gamepadIndex AS LONG) AS DOUBLE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        Input_GetGamepadStickLY = __Input.gp(gamepadIndex).stickLY
    END IF
END FUNCTION

''' @brief Returns the normalized right stick X axis [-1.0, 1.0].
FUNCTION Input_GetGamepadStickRX (gamepadIndex AS LONG) AS DOUBLE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        Input_GetGamepadStickRX = __Input.gp(gamepadIndex).stickRX
    END IF
END FUNCTION

''' @brief Returns the normalized right stick Y axis [-1.0, 1.0].
FUNCTION Input_GetGamepadStickRY (gamepadIndex AS LONG) AS DOUBLE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        Input_GetGamepadStickRY = __Input.gp(gamepadIndex).stickRY
    END IF
END FUNCTION

''' @brief Gets the normalized left stick vector.
SUB Input_GetGamepadStickL (vec AS Vector2f, gamepadIndex AS LONG)
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        vec.x = __Input.gp(gamepadIndex).stickLX
        vec.y = __Input.gp(gamepadIndex).stickLY
    END IF
END SUB

''' @brief Gets the normalized right stick vector.
SUB Input_GetGamepadStickR (vec AS Vector2f, gamepadIndex AS LONG)
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 THEN
        vec.x = __Input.gp(gamepadIndex).stickRX
        vec.y = __Input.gp(gamepadIndex).stickRY
    END IF
END SUB

''' @brief Gets a gamepad axis value by axis index (GAMEPAD_AXIS_*).
FUNCTION Input_GetGamepadAxis (axisIndex AS LONG, gamepadIndex AS LONG) AS DOUBLE
    SELECT CASE axisIndex
        CASE GAMEPAD_AXIS_LX
            Input_GetGamepadAxis = Input_GetGamepadStickLX(gamepadIndex)
        CASE GAMEPAD_AXIS_LY
            Input_GetGamepadAxis = Input_GetGamepadStickLY(gamepadIndex)
        CASE GAMEPAD_AXIS_RX
            Input_GetGamepadAxis = Input_GetGamepadStickRX(gamepadIndex)
        CASE GAMEPAD_AXIS_RY
            Input_GetGamepadAxis = Input_GetGamepadStickRY(gamepadIndex)
    END SELECT
END FUNCTION

''' @brief Checks if a gamepad button is currently held down.
FUNCTION Input_IsGamepadButtonDown (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 _ANDALSO buttonIndex >= GAMEPAD_BUTTON_FIRST _ANDALSO buttonIndex <= GAMEPAD_BUTTON_LAST THEN
        Input_IsGamepadButtonDown = __Input.gp(gamepadIndex).btn(buttonIndex).isDown
    END IF
END FUNCTION

''' @brief Checks if a gamepad button was pressed down this frame.
FUNCTION Input_WasGamepadButtonPressed (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 _ANDALSO buttonIndex >= GAMEPAD_BUTTON_FIRST _ANDALSO buttonIndex <= GAMEPAD_BUTTON_LAST THEN
        Input_WasGamepadButtonPressed = __Input.gp(gamepadIndex).btn(buttonIndex).wasPressed
    END IF
END FUNCTION

''' @brief Checks if a gamepad button was pressed down this frame and consumes the flag.
FUNCTION Input_GetGamepadButtonPressed (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 _ANDALSO buttonIndex >= GAMEPAD_BUTTON_FIRST _ANDALSO buttonIndex <= GAMEPAD_BUTTON_LAST THEN
        Input_GetGamepadButtonPressed = __Input.gp(gamepadIndex).btn(buttonIndex).wasPressed
        __Input.gp(gamepadIndex).btn(buttonIndex).wasPressed = _FALSE
    END IF
END FUNCTION

''' @brief Checks if a gamepad button was released this frame.
FUNCTION Input_WasGamepadButtonReleased (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE
    SHARED __Input AS __Input
    IF gamepadIndex >= 1 _ANDALSO gamepadIndex <= 2 _ANDALSO buttonIndex >= GAMEPAD_BUTTON_FIRST _ANDALSO buttonIndex <= GAMEPAD_BUTTON_LAST THEN
        Input_WasGamepadButtonReleased = __Input.gp(gamepadIndex).btn(buttonIndex).wasReleased
    END IF
END FUNCTION

''' @brief Sets the analog stick deadzone (clamped between 0.0 and 0.99).
SUB Input_SetGamepadDeadzone (deadzone AS DOUBLE)
    SHARED __Input AS __Input
    __Input.deadzone = _CLAMP(deadzone, 0#, 0.99#)
END SUB

''' @brief Returns the current analog stick deadzone.
FUNCTION Input_GetGamepadDeadzone () AS DOUBLE
    SHARED __Input AS __Input
    Input_GetGamepadDeadzone = __Input.deadzone
END FUNCTION

''' @brief Compatibility function returning raw controller stick axis (1..254).
FUNCTION Input_GetControllerAxis (axis AS INTEGER) AS INTEGER
    SHARED __Input AS __Input
    IF axis = 0 THEN
        Input_GetControllerAxis = CINT((__Input.gp(1).stickLX * 126.5#) + 127.5#)
    ELSEIF axis = 1 THEN
        Input_GetControllerAxis = CINT((__Input.gp(1).stickLY * 126.5#) + 127.5#)
    ELSE
        Input_GetControllerAxis = 127
    END IF
END FUNCTION

''' @brief Compatibility function returning button state for Gamepad 1.
FUNCTION Input_IsControllerButtonPressed (button AS INTEGER) AS INTEGER
    SHARED __Input AS __Input
    IF button >= GAMEPAD_BUTTON_FIRST _ANDALSO button <= GAMEPAD_BUTTON_LAST THEN
        Input_IsControllerButtonPressed = __Input.gp(1).btn(button).isDown
    END IF
END FUNCTION

''' @brief TUI navigation: returns true if Up navigation was triggered (Arrow Up, Keypad Up, or Stick Up pulse).
FUNCTION Input_NavUp AS _BYTE
    SHARED __Input AS __Input
    Input_NavUp = __Input.navUp
END FUNCTION

''' @brief TUI navigation: returns true if Down navigation was triggered.
FUNCTION Input_NavDown AS _BYTE
    SHARED __Input AS __Input
    Input_NavDown = __Input.navDown
END FUNCTION

''' @brief TUI navigation: returns true if Left navigation was triggered.
FUNCTION Input_NavLeft AS _BYTE
    SHARED __Input AS __Input
    Input_NavLeft = __Input.navLeft
END FUNCTION

''' @brief TUI navigation: returns true if Right navigation was triggered.
FUNCTION Input_NavRight AS _BYTE
    SHARED __Input AS __Input
    Input_NavRight = __Input.navRight
END FUNCTION

''' @brief TUI navigation: returns true if Confirm action was triggered (Enter, Space, or Gamepad Button A / Start).
FUNCTION Input_NavConfirm AS _BYTE
    SHARED __Input AS __Input
    Input_NavConfirm = __Input.navConfirm
END FUNCTION

''' @brief TUI navigation: returns true if Cancel action was triggered (Escape or Gamepad Button B / Back).
FUNCTION Input_NavCancel AS _BYTE
    SHARED __Input AS __Input
    Input_NavCancel = __Input.navCancel
END FUNCTION

''' @brief TUI navigation: returns true if Page Up navigation was triggered (PageUp or Left Bumper).
FUNCTION Input_NavPageUp AS _BYTE
    SHARED __Input AS __Input
    Input_NavPageUp = __Input.navPageUp
END FUNCTION

''' @brief TUI navigation: returns true if Page Down navigation was triggered (PageDown or Right Bumper).
FUNCTION Input_NavPageDown AS _BYTE
    SHARED __Input AS __Input
    Input_NavPageDown = __Input.navPageDown
END FUNCTION

''' @brief TUI navigation: returns true if Home was triggered (Home or Keypad Home).
FUNCTION Input_NavHome AS _BYTE
    SHARED __Input AS __Input
    Input_NavHome = (__Input.kbdKeyCode = _KEY_HOME _ORELSE __Input.kbdKeyCode = 100207&)
END FUNCTION

''' @brief TUI navigation: returns true if End was triggered (End or Keypad End).
FUNCTION Input_NavEnd AS _BYTE
    SHARED __Input AS __Input
    Input_NavEnd = (__Input.kbdKeyCode = _KEY_END _ORELSE __Input.kbdKeyCode = 100201&)
END FUNCTION

''' @brief Returns true if window resize or close occurred.
FUNCTION Input_HasWindowEvent AS _BYTE
    SHARED __Input AS __Input
    Input_HasWindowEvent = __Input.isWindowEvent
END FUNCTION

''' @brief Returns true if window close was requested.
FUNCTION Input_WindowShouldClose AS _BYTE
    SHARED __Input AS __Input
    Input_WindowShouldClose = __Input.win.shouldClose
END FUNCTION

''' @brief Sets the window should close state.
SUB Input_SetWindowShouldClose (shouldClose AS _BYTE)
    SHARED __Input AS __Input
    __Input.win.shouldClose = shouldClose
END SUB

''' @brief Returns true if the window was resized this frame.
FUNCTION Input_WasWindowResized AS _BYTE
    SHARED __Input AS __Input
    Input_WasWindowResized = __Input.win.resized
END FUNCTION

''' @brief Returns the new window width if resized.
FUNCTION Input_GetWindowResizeWidth AS SINGLE
    SHARED __Input AS __Input
    Input_GetWindowResizeWidth = __Input.win.size.x
END FUNCTION

''' @brief Returns the new window height if resized.
FUNCTION Input_GetWindowResizeHeight AS SINGLE
    SHARED __Input AS __Input
    Input_GetWindowResizeHeight = __Input.win.size.y
END FUNCTION

''' @brief Gets the new window size vector if resized.
SUB Input_GetWindowResizeSize (size AS Vector2f)
    SHARED __Input AS __Input
    size = __Input.win.size
END SUB
