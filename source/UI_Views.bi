'-----------------------------------------------------------------------------------------------------------------------
' UI_Views - Modular Views for QB64-PE MOD Player
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Math.bi'
'$INCLUDE:'Asc.bi'
'$INCLUDE:'Pathname.bi'
'$INCLUDE:'Vector2f.bi'
'$INCLUDE:'Bounds2f.bi'
'$INCLUDE:'Vector3f.bi'
'$INCLUDE:'Input.bi'
'$INCLUDE:'TUI.bi'
'$INCLUDE:'Playlist.bi'
'$INCLUDE:'AudioAnalyzer.bi'
'$INCLUDE:'Background.bi'
'$INCLUDE:'MODPlayer.bm'

' View identifier constants
CONST UI_VIEW_MODE_TRACKER% = 1%
CONST UI_VIEW_MODE_MIXER% = 2%
CONST UI_VIEW_MODE_INSTRUMENTS% = 3%
CONST UI_VIEW_MODE_PLAYLIST% = 4%
CONST UI_VIEW_MODE_SONGINFO% = 5%
CONST UI_VIEW_MODE_VISUALIZER% = 6%

' UI layout constants
CONST UI_SCREEN_WIDTH& = 144&
CONST UI_SCREEN_HEIGHT& = 90&
CONST UI_TRACKER_VISIBLE_CHANNELS& = 8&
CONST UI_TRACKER_GRID_X& = 3&
CONST UI_TRACKER_GRID_W& = 140&
CONST UI_TRACKER_PATCOL_W& = 11&
CONST UI_TRACKER_CHAN_STRIDE& = 16& ' 1 divider + 1 pad + 13 content + 1 pad
CONST UI_MIXER_VISIBLE_CHANNELS& = 16&
CONST UI_MIXER_STRIP_STRIDE& = 8& ' 1 divider + 1 pad + 5 content + 1 pad

' Application UI action events
CONST UI_ACTION_NONE%% = 0%%
CONST UI_ACTION_QUIT%% = 1%%
CONST UI_ACTION_OPEN_FILE%% = 2%%
CONST UI_ACTION_OPEN_FOLDER%% = 3%%
CONST UI_ACTION_MODARCHIVE%% = 4%%
CONST UI_ACTION_PREV_TRACK%% = 5%%
CONST UI_ACTION_NEXT_TRACK%% = 6%%
CONST UI_ACTION_STOP%% = 7%%
CONST UI_ACTION_PLAY_INDEX%% = 8%%
CONST UI_ACTION_ADD_FILE%% = 9%%
CONST UI_ACTION_ADD_FOLDER%% = 10%%

' CP437 glyph and control character constants for UI rendering
CONST __UI_GLYPH_NOTE = CHR$(14) ' Music note
CONST __UI_GLYPH_STAR = CHR$(15) ' Sun / star
CONST __UI_GLYPH_RIGHT_ARROW = CHR$(16) ' Right pointer
CONST __UI_GLYPH_LEFT_ARROW = CHR$(17) ' Left pointer
CONST __UI_GLYPH_DOWN_ARROW = CHR$(25) ' Down arrow
CONST __UI_GLYPH_HLINE = CHR$(196) ' Horizontal line
CONST __UI_GLYPH_T_DOWN = CHR$(194) ' Single downward T-junction
CONST __UI_GLYPH_PAUSE = CHR$(186) ' Double vertical bar
CONST __UI_GLYPH_VLINE = CHR$(179) ' Single vertical line
CONST __UI_GLYPH_SOLID = CHR$(219) ' Full block
CONST __UI_GLYPH_HALF_BLOCK = CHR$(220) ' Lower half block
CONST __UI_GLYPH_INACTIVE_DOT = CHR$(250) ' Inactive dot
CONST __UI_GLYPH_STOP = CHR$(254) ' Square block

''' @brief Returns standard 3-character note name (e.g. "C-4", "F#5", "---", "^^^").
''' @param note Note period/semitone code from tracker pattern.
''' @return 3-character note string.
FUNCTION UI_GetNoteName$ (note AS LONG)
    IF note = __MODPLAYER_NOTE_NONE THEN
        UI_GetNoteName = "---"
    ELSEIF note = __MODPLAYER_NOTE_KEY_OFF THEN
        UI_GetNoteName = "^^^"
    ELSE
        STATIC noteNames(0 TO 11) AS STRING * 2
        STATIC initDone AS _BYTE
        IF NOT initDone THEN
            noteNames(0) = "C-"
            noteNames(1) = "C#"
            noteNames(2) = "D-"
            noteNames(3) = "D#"
            noteNames(4) = "E-"
            noteNames(5) = "F-"
            noteNames(6) = "F#"
            noteNames(7) = "G-"
            noteNames(8) = "G#"
            noteNames(9) = "A-"
            noteNames(10) = "A#"
            noteNames(11) = "B-"
            initDone = _TRUE
        END IF
        DIM octave AS LONG: octave = 1 + note \ 12
        UI_GetNoteName = noteNames(note MOD 12) + _TOSTR$(octave)
    END IF
END FUNCTION

''' @brief Returns tracker module format display name.
''' @param fmt Tracker format constant.
''' @return Short format name string.
FUNCTION UI_GetFormatName$ (fmt AS _UNSIGNED INTEGER)
    SELECT CASE fmt
        CASE MODPLAYER_FORMAT_MOD: UI_GetFormatName = "MOD"
        CASE MODPLAYER_FORMAT_S3M: UI_GetFormatName = "S3M"
        CASE MODPLAYER_FORMAT_MTM: UI_GetFormatName = "MTM"
        CASE MODPLAYER_FORMAT_FAR: UI_GetFormatName = "FAR"
        CASE MODPLAYER_FORMAT_STM: UI_GetFormatName = "STM"
        CASE MODPLAYER_FORMAT_669: UI_GetFormatName = "669"
        CASE MODPLAYER_FORMAT_RAD: UI_GetFormatName = "RAD"
        CASE MODPLAYER_FORMAT_ULT: UI_GetFormatName = "ULT"
        CASE MODPLAYER_FORMAT_MDL: UI_GetFormatName = "MDL"
        CASE MODPLAYER_FORMAT_AMF: UI_GetFormatName = "AMF"
        CASE ELSE: UI_GetFormatName = "???"
    END SELECT
END FUNCTION

''' @brief Formats an integer to 3 digits with leading zeros (e.g. "005"), or "---" if negative.
FUNCTION __UI_Format3$ (v AS LONG)
    IF v < 0 THEN
        __UI_Format3 = "---"
    ELSE
        DIM s AS STRING: s = _TOSTR$(v)
        IF LEN(s) = 1 THEN
            __UI_Format3 = "00" + s
        ELSEIF LEN(s) = 2 THEN
            __UI_Format3 = "0" + s
        ELSE
            __UI_Format3 = s
        END IF
    END IF
END FUNCTION

''' @brief Renders the fixed top header across rows 1 to 7.
''' @param player The active MODPlayer instance.
''' @param pl The Playlist instance.
''' @param currentView In/Out: Currently selected view.
''' @param showHelpModal In/Out: Flag indicating if help overlay is visible.
''' @return UI_ACTION code if transport button was triggered.
FUNCTION UI_DrawHeader%% (player AS MODPlayer, pl AS Playlist, currentView AS INTEGER, showHelpModal AS _BYTE)
    DIM action AS _BYTE

    ' Row 1: Full-width Dark Gray Top Bar (Subtype, Song Title, and Telemetry)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (1, 1), SPACE$(UI_SCREEN_WIDTH)

    ' 4-character module subtype badge (columns 2 to 7)
    DIM subTypeStr AS STRING
    IF player.song.isPlaying THEN
        subTypeStr = String_MakePrintable(player.song.subtype)
        IF LEN(subTypeStr) < 4 THEN subTypeStr = subTypeStr + SPACE$(4 - LEN(subTypeStr))
        IF LEN(subTypeStr) > 4 THEN subTypeStr = LEFT$(subTypeStr, 4)
    ELSE
        subTypeStr = "----"
    END IF
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CTRL_BG
    _PRINTSTRING (2, 1), " " + subTypeStr + " "

    ' Song title (columns 9 to 98, max 90 chars)
    DIM titleStr AS STRING
    IF player.song.isPlaying THEN
        titleStr = player.song.caption
        IF LEN(titleStr) = 0 THEN titleStr = "[Untitled Module]"
        COLOR TUI_THEME_STATUS_WARN_FG, TUI_THEME_CHROME_BG
    ELSE
        titleStr = "No module loaded. Drag and drop a module file or click File/Folder..."
        COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    END IF
    IF LEN(titleStr) > 90 THEN titleStr = LEFT$(titleStr, 90)
    _PRINTSTRING (9, 1), titleStr

    ' Divider space (cols 99..100)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (99, 1), "  "

    ' Telemetry: BPM, SPD, VOC, BUF (columns 101 to 143)
    DIM bpmValStr AS STRING, spdValStr AS STRING
    DIM vocValStr AS STRING, bufValStr AS STRING
    IF player.song.isPlaying THEN
        bpmValStr = RIGHT$("  " + _TOSTR$(_CLAMP(player.song.BPM, 0, 999)), 3)
        spdValStr = RIGHT$(" " + _TOSTR$(_CLAMP(player.song.speed, 0, 99)), 2)
        DIM actVoc AS LONG: actVoc = _CLAMP(SoftSynth_GetActiveVoices(player.synth), 0, 999)
        DIM totVoc AS LONG: totVoc = _CLAMP(SoftSynth_GetTotalVoices(player.synth), 0, 999)
        vocValStr = RIGHT$("  " + _TOSTR$(actVoc), 3) + "/" + RIGHT$("  " + _TOSTR$(totVoc), 3)
        DIM bufMs AS LONG: bufMs = _CLAMP(CLNG(SoftSynth_GetBufferedSoundTime(player.synth) * 1000#), 0, 999)
        bufValStr = RIGHT$("  " + _TOSTR$(bufMs), 3) + "ms"
    ELSE
        bpmValStr = "---"
        spdValStr = "--"
        vocValStr = "---/---"
        bufValStr = "---ms"
    END IF

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (101, 1), "BPM:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (105, 1), " " + bpmValStr
    _PRINTSTRING (109, 1), "  "

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (111, 1), "SPD:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (115, 1), " " + spdValStr
    _PRINTSTRING (118, 1), "  "

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (120, 1), "VOC:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (124, 1), " " + vocValStr
    _PRINTSTRING (132, 1), "  "

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (134, 1), "BUF:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (138, 1), " " + bufValStr

    ' Row 2: Full-width Dark Gray Top Bar (Scrubber, Order/Pattern/Row Counters, and Volume)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (1, 2), SPACE$(UI_SCREEN_WIDTH)

    DIM curOrd AS LONG: curOrd = _IIF(player.song.isPlaying, player.song.orderPosition, 0)
    DIM maxOrd AS LONG: maxOrd = _IIF(player.song.isPlaying, _MAX(1, player.song.orders - 1), 1)

    DIM smoothOrd AS SINGLE
    IF player.song.isPlaying _ANDALSO maxOrd > 0 THEN
        DIM pRow AS LONG: pRow = player.song.patternRow
        DIM pIdx AS LONG: pIdx = player.order(curOrd)
        DIM pRows AS LONG
        pRows = _IIF(pIdx >= 0 _ANDALSO pIdx < player.song.patterns, player.pattern(pIdx).rows, 64)
        smoothOrd = CSNG(curOrd) + CSNG(pRow) / CSNG(_MAX(1, pRows))
    ELSE
        smoothOrd = 0!
    END IF

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    DIM scrubResult AS LONG
    scrubResult = TUI_ProgressBar(2, 2, 63, smoothOrd, CSNG(maxOrd), "POS:")
    IF scrubResult >= 0 _ANDALSO player.song.isPlaying THEN
        player.song.orderPosition = scrubResult
        player.song.patternRow = 0
    END IF

    ' Divider space (cols 75..76)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (75, 2), "  "

    ' Position Counters: ORD: xxx/yyy, PAT: xxx/yyy, ROW: xxx/yyy (columns 77 to 116)
    DIM ordVal AS LONG, maxOrdVal AS LONG
    DIM patVal AS LONG, maxPatVal AS LONG
    DIM rowVal AS LONG, maxRowVal AS LONG
    IF player.song.isPlaying THEN
        ordVal = player.song.orderPosition
        maxOrdVal = _MAX(0, player.song.orders - 1)
        patVal = player.order(player.song.orderPosition)
        maxPatVal = _MAX(0, player.song.patterns - 1)
        rowVal = player.song.patternRow
        DIM curPatRows AS LONG
        curPatRows = _IIF(patVal >= 0 _ANDALSO patVal < player.song.patterns, player.pattern(patVal).rows, 64)
        maxRowVal = _MAX(0, curPatRows - 1)
    ELSE
        ordVal = -1
        maxOrdVal = -1
        patVal = -1
        maxPatVal = -1
        rowVal = -1
        maxRowVal = -1
    END IF

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (77, 2), "ORD:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (81, 2), " " + __UI_Format3(ordVal) + "/" + __UI_Format3(maxOrdVal)
    _PRINTSTRING (89, 2), "  "

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (91, 2), "PAT:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (95, 2), " " + __UI_Format3(patVal) + "/" + __UI_Format3(maxPatVal)
    _PRINTSTRING (103, 2), "  "

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (105, 2), "ROW:"
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (109, 2), " " + __UI_Format3(rowVal) + "/" + __UI_Format3(maxRowVal)

    ' Divider space (cols 117..118)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (117, 2), "  "

    ' Interactive Master Volume Slider (cols 119..143)
    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    DIM curVol AS SINGLE: curVol = SoftSynth_GetMasterVolume(player.synth)
    DIM newVol AS SINGLE
    newVol = TUI_Slider(119, 2, 16, curVol, 0!, SOFTSYNTH_MASTER_VOLUME_MAX, "VOL")
    IF newVol <> curVol THEN
        SoftSynth_SetMasterVolume player.synth, newVol
    END IF

    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG

    ' Rows 3 to 5: 3D Transport & Quick Action Toolbar
    DIM isSongPlaying AS _BYTE: isSongPlaying = player.song.isPlaying
    DIM hasMultiQueue AS _BYTE: hasMultiQueue = (pl.count > 1)
    DIM hasQueue AS _BYTE: hasQueue = (pl.count > 0)

    DIM bx AS LONG: bx = 2

    ' Group 1: Transport Controls (Cols 2..55)
    IF TUI_ButtonEx(bx, 3, 9, __UI_GLYPH_LEFT_ARROW + __UI_GLYPH_LEFT_ARROW + " Prev", NOT (isSongPlaying _ORELSE hasMultiQueue)) THEN action = UI_ACTION_PREV_TRACK
    bx = bx + 10

    IF TUI_ButtonEx(bx, 3, 7, __UI_GLYPH_LEFT_ARROW + " Rwd", NOT isSongPlaying) THEN
        IF player.song.isPlaying THEN MODPlayer_GoToPreviousPosition player
    END IF
    bx = bx + 8

    DIM playLabel AS STRING
    IF player.song.isPlaying _ANDALSO NOT player.song.isPaused THEN
        playLabel = __UI_GLYPH_PAUSE + " Pause"
    ELSE
        playLabel = __UI_GLYPH_RIGHT_ARROW + " Play "
    END IF
    DIM canPlay AS _BYTE: canPlay = isSongPlaying _ORELSE hasQueue
    IF TUI_ToggleButtonEx(bx, 3, 9, playLabel, player.song.isPlaying _ANDALSO NOT player.song.isPaused, NOT canPlay) THEN
        IF player.song.isPlaying THEN
            player.song.isPaused = NOT player.song.isPaused
        ELSEIF pl.count > 0 THEN
            action = UI_ACTION_PLAY_INDEX
        END IF
    END IF
    bx = bx + 10

    IF TUI_ButtonEx(bx, 3, 8, __UI_GLYPH_STOP + " Stop", NOT isSongPlaying) THEN action = UI_ACTION_STOP
    bx = bx + 9

    IF TUI_ButtonEx(bx, 3, 7, "Fwd " + __UI_GLYPH_RIGHT_ARROW, NOT isSongPlaying) THEN
        IF player.song.isPlaying THEN MODPlayer_GoToNextPosition player
    END IF
    bx = bx + 8

    IF TUI_ButtonEx(bx, 3, 9, "Next " + __UI_GLYPH_RIGHT_ARROW + __UI_GLYPH_RIGHT_ARROW, NOT (isSongPlaying _ORELSE hasMultiQueue)) THEN action = UI_ACTION_NEXT_TRACK
    bx = bx + 9 + 2

    ' Group 2: Playback Modes (Cols 58..81)
    DIM repLabel AS STRING
    SELECT CASE pl.repeatMode
        CASE PLAYLIST_REPEAT_NONE: repLabel = "Loop: None"
        CASE PLAYLIST_REPEAT_ALL: repLabel = "Loop: All "
        CASE PLAYLIST_REPEAT_ONE: repLabel = "Loop: Song"
    END SELECT
    IF TUI_Button(bx, 3, 12, repLabel) THEN
        DIM nextRep AS _BYTE
        SELECT CASE pl.repeatMode
            CASE PLAYLIST_REPEAT_NONE: nextRep = PLAYLIST_REPEAT_ALL
            CASE PLAYLIST_REPEAT_ALL: nextRep = PLAYLIST_REPEAT_ONE
            CASE PLAYLIST_REPEAT_ONE: nextRep = PLAYLIST_REPEAT_NONE
        END SELECT
        Playlist_SetRepeatMode pl, nextRep
        player.song.isLooping = (nextRep = PLAYLIST_REPEAT_ONE)
    END IF
    bx = bx + 13

    ' Shuffle button
    DIM shufLabel AS STRING: shufLabel = _IIF(pl.isShuffle, "Shuf: ON ", "Shuf: OFF")
    IF TUI_ToggleButton(bx, 3, 11, shufLabel, pl.isShuffle) THEN
        Playlist_SetShuffle pl, NOT pl.isShuffle
    END IF
    bx = bx + 11 + 2

    ' Group 3: File Sources (Cols 84..121)
    IF TUI_Button(bx, 3, 11, __UI_GLYPH_NOTE + " File...") THEN action = UI_ACTION_OPEN_FILE
    bx = bx + 12

    IF TUI_Button(bx, 3, 13, __UI_GLYPH_NOTE + " Folder...") THEN action = UI_ACTION_OPEN_FOLDER
    bx = bx + 14

    IF TUI_Button(bx, 3, 12, __UI_GLYPH_STAR + " ModArch") THEN action = UI_ACTION_MODARCHIVE
    bx = bx + 12 + 2

    ' Group 4: System (Cols 124..143)
    IF TUI_Button(bx, 3, 9, "Help F1") THEN showHelpModal = NOT showHelpModal
    bx = bx + 10

    IF TUI_Button(bx, 3, 10, "Quit F12") THEN action = UI_ACTION_QUIT

    ' Rows 6 to 7: 3D TabBar for Views
    STATIC tabs(1 TO 6) AS STRING
    IF LEN(tabs(1)) = 0 THEN
        tabs(1) = "F2: Tracker"
        tabs(2) = "F3: Mixer"
        tabs(3) = "F4: Instruments"
        tabs(4) = "F5: Playlist"
        tabs(5) = "F6: Song Info"
        tabs(6) = "F7: Visualizer"
    END IF

    DIM tabSel AS LONG: tabSel = currentView
    IF tabSel < 1 THEN tabSel = 1
    IF tabSel > 6 THEN tabSel = 6

    ' Bitmask for disabled tabs (bit i-1 for tab i):
    ' Tab 1: F2: Tracker (bit 0 = 1) - requires active playback
    ' Tab 2: F3: Mixer (bit 1 = 2) - requires active playback
    ' Tab 3: F4: Instruments (bit 2 = 4) - requires active playback
    ' Tab 4: F5: Playlist (bit 3 = 8) - ALWAYS enabled (mask bit remains 0)
    ' Tab 5: F6: Song Info (bit 4 = 16) - requires active playback
    ' Tab 6: F7: Visualizer (bit 5 = 32) - ALWAYS enabled (mask bit remains 0; idle shows demoscene background)
    DIM disabledMask AS _UNSIGNED LONG
    IF NOT player.song.isPlaying THEN
        disabledMask = &H01& OR &H02& OR &H04& OR &H10&
    END IF

    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    IF TUI_TabBarEx(4, 6, 1, 8, UI_SCREEN_WIDTH, 88, tabs(), 6, tabSel, disabledMask) THEN
        currentView = tabSel
    END IF

    UI_DrawHeader = action
END FUNCTION

''' @brief Records the active non-playlist view to restore when playback starts or resumes.
''' @param isPlaying _TRUE when a module is actively playing, _FALSE when idle.
''' @param currentView Current active view mode.
''' @param resumeView In/Out: Remembered non-playlist view mode for playback start/resume.
SUB UI_RecordResumeView (isPlaying AS _BYTE, currentView AS INTEGER, resumeView AS INTEGER)
    IF isPlaying _ANDALSO currentView <> UI_VIEW_MODE_PLAYLIST THEN
        IF currentView >= UI_VIEW_MODE_TRACKER _ANDALSO currentView <= UI_VIEW_MODE_VISUALIZER THEN
            resumeView = currentView
        END IF
    END IF
END SUB

''' @brief Updates currentView when transitioning between playing and idle states without losing resumeView.
''' @param isPlaying _TRUE when playback started/resumed, _FALSE when playback stopped/ended.
''' @param currentView In/Out: Active view mode adjusted for current playback state.
''' @param resumeView Remembered non-playlist view mode to restore when playback starts/resumes.
SUB UI_ApplyPlaybackView (isPlaying AS _BYTE, currentView AS INTEGER, resumeView AS INTEGER)
    IF isPlaying THEN
        IF currentView <> UI_VIEW_MODE_PLAYLIST THEN
            IF resumeView >= UI_VIEW_MODE_TRACKER _ANDALSO resumeView <= UI_VIEW_MODE_VISUALIZER _ANDALSO resumeView <> UI_VIEW_MODE_PLAYLIST THEN
                currentView = resumeView
            ELSE
                currentView = UI_VIEW_MODE_TRACKER
            END IF
        END IF
    ELSE
        IF currentView <> UI_VIEW_MODE_PLAYLIST THEN
            currentView = UI_VIEW_MODE_VISUALIZER
        END IF
    END IF
END SUB

''' @brief Determines which F-key (1-10, 30, 31) softkey text hitbox covers a text column on the bottom row.
''' @param col The 1-based text column (1 to 144).
''' @return Key index (1-10, 30, 31) if clicked within text hitbox, 0 otherwise.
FUNCTION UI_GetFooterSoftkeyAtColumn% (col AS LONG)
    IF col < 1 _ORELSE col > UI_SCREEN_WIDTH THEN EXIT FUNCTION

    DIM slot AS LONG: slot = (col - 1) \ 12 + 1
    DIM baseCol AS LONG: baseCol = (slot - 1) * 12
    DIM textStart AS LONG: textStart = _IIF(slot < 10, baseCol + 2, baseCol + 3)
    DIM textEnd AS LONG: textEnd = baseCol + 11

    IF col >= textStart _ANDALSO col <= textEnd THEN
        IF slot >= 1 _ANDALSO slot <= 10 THEN
            UI_GetFooterSoftkeyAtColumn = slot
        ELSEIF slot = 11 THEN
            UI_GetFooterSoftkeyAtColumn = 30
        ELSEIF slot = 12 THEN
            UI_GetFooterSoftkeyAtColumn = 31
        END IF
    END IF
END FUNCTION

''' @brief Renders the footer with channel VU ribbons and detects softkey clicks on row 90.
''' @param player The active MODPlayer instance.
''' @return The key code clicked (1-10, 30, 31) or 0 if none.
FUNCTION UI_DrawFooter% (player AS MODPlayer)
    SHARED __TUI AS __TUI_Context

    ' Row 89: Mini VU Meter Ribbon across all song channels (full-width Dark Gray ribbon)
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (1, 89), SPACE$(UI_SCREEN_WIDTH)
    COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (2, 89), "CH:"

    DIM maxChans AS LONG: maxChans = _IIF(player.song.isPlaying, player.song.channels, 0)
    IF maxChans > 32 THEN maxChans = 32

    DIM c AS LONG
    FOR c = 0 TO maxChans - 1
        DIM chX AS LONG: chX = 6 + c * 4
        IF chX + 3 > UI_SCREEN_WIDTH - 2 THEN EXIT FOR

        DIM isMuted AS _BYTE: isMuted = MODPlayer_IsChannelMuted(player, c)
        DIM isSoloed AS _BYTE: isSoloed = MODPlayer_IsChannelSoloed(player, c)
        DIM vVol AS SINGLE: vVol = SoftSynth_GetVoiceVolume(player.synth, c)

        ' Channel number badge
        IF isMuted THEN
            COLOR TUI_THEME_STATUS_ERR_FG, TUI_THEME_CHROME_BG
        ELSEIF isSoloed THEN
            COLOR TUI_THEME_STATUS_WARN_FG, TUI_THEME_CHROME_BG
        ELSE
            COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
        END IF

        DIM chStr AS STRING: chStr = _TOSTR$(c + 1)
        IF LEN(chStr) < 2 THEN chStr = "0" + chStr
        _PRINTSTRING (chX, 89), chStr

        ' 1-character mini activity indicator
        IF isMuted THEN
            COLOR TUI_THEME_STATUS_ERR_FG, TUI_THEME_CHROME_BG
            _PRINTSTRING (chX + 2, 89), "x"
        ELSEIF vVol > 0.65! THEN
            COLOR TUI_THEME_STATUS_ERR_FG, TUI_THEME_CHROME_BG
            _PRINTSTRING (chX + 2, 89), __UI_GLYPH_SOLID
        ELSEIF vVol > 0.25! THEN
            COLOR TUI_THEME_STATUS_WARN_FG, TUI_THEME_CHROME_BG
            _PRINTSTRING (chX + 2, 89), __UI_GLYPH_HALF_BLOCK
        ELSEIF vVol > 0.05! THEN
            COLOR TUI_THEME_STATUS_OK_FG, TUI_THEME_CHROME_BG
            _PRINTSTRING (chX + 2, 89), __UI_GLYPH_INACTIVE_DOT
        ELSE
            COLOR TUI_THEME_MUTED_ON_CHROME_FG, TUI_THEME_CHROME_BG
            _PRINTSTRING (chX + 2, 89), " "
        END IF
    NEXT c

    ' Detect mouse click on Row 90 softkeys with drag-in / drag-off prevention
    IF __TUI.mouseClickedL _ANDALSO __TUI.activeId = 0 THEN
        IF INT(__TUI.mousePos.y) = UI_SCREEN_HEIGHT THEN
            DIM curReleaseKey AS INTEGER
            curReleaseKey = UI_GetFooterSoftkeyAtColumn(INT(__TUI.mousePos.x))
            IF curReleaseKey > 0 THEN
                DIM slot AS LONG: slot = _IIF(curReleaseKey = 30, 11, _IIF(curReleaseKey = 31, 12, curReleaseKey))
                DIM baseCol AS LONG: baseCol = (slot - 1) * 12
                DIM textStart AS LONG: textStart = _IIF(slot < 10, baseCol + 2, baseCol + 3)
                DIM textEnd AS LONG: textEnd = baseCol + 11
                IF TUI_IsMouseClickedInRect(textStart, UI_SCREEN_HEIGHT, textEnd, UI_SCREEN_HEIGHT) THEN
                    UI_DrawFooter = curReleaseKey
                    TUI_ConsumeClick
                END IF
            END IF
        END IF
    END IF
END FUNCTION

''' @brief Returns the VGA foreground color for a tracker effect code.
''' @param nFx Effect code (__MODPLAYER_FX_*).
''' @param onHighlight _TRUE when drawing over the blue active-row highlight (avoids low-contrast blue).
''' @return TUI_COLOR_* foreground color constant.
FUNCTION UI_GetEffectColor& (nFx AS LONG, onHighlight AS _BYTE)
    SELECT CASE nFx
        CASE __MODPLAYER_FX_PORTAMENTO_UP, __MODPLAYER_FX_PORTAMENTO_DOWN, _
             __MODPLAYER_FX_PORTAMENTO, __MODPLAYER_FX_VIBRATO, _
             __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN, __MODPLAYER_FX_PORTA_EXTRA_FINE_UP, _
             __MODPLAYER_FX_VIBRATO_FINE
            UI_GetEffectColor = TUI_COLOR_LIGHT_CYAN

        CASE __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE, __MODPLAYER_FX_VIBRATO_VOLUME_SLIDE, _
             __MODPLAYER_FX_TREMOLO, __MODPLAYER_FX_VOLUME_SLIDE, _
             __MODPLAYER_FX_VOLUME, __MODPLAYER_FX_VOLUME_FINE_SLIDE, _
             __MODPLAYER_FX_TREMOR, __MODPLAYER_FX_VIBRATO_VOL_FINE_SLIDE, _
             __MODPLAYER_FX_PORTA_VOL_FINE_SLIDE, __MODPLAYER_FX_CHANNEL_VOLUME, _
             __MODPLAYER_FX_CHANNEL_VOLUME_SLIDE, __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE, _
             __MODPLAYER_FX_GLOBAL_VOLUME, __MODPLAYER_FX_GLOBAL_VOLUME_SLIDE
            UI_GetEffectColor = TUI_COLOR_LIGHT_GREEN

        CASE __MODPLAYER_FX_PANNING_8, __MODPLAYER_FX_PANNING_FINE_SLIDE, _
             __MODPLAYER_FX_PANBRELLO_WAVEFORM, __MODPLAYER_FX_PANBRELLO, _
             __MODPLAYER_FX_STEREO_CONTROL
            UI_GetEffectColor = TUI_COLOR_LIGHT_MAGENTA

        CASE __MODPLAYER_FX_SAMPLE_OFFSET, __MODPLAYER_FX_HIGH_OFFSET
            IF onHighlight THEN
                UI_GetEffectColor = TUI_COLOR_BRIGHT_WHITE
            ELSE
                UI_GetEffectColor = TUI_COLOR_LIGHT_BLUE
            END IF

        CASE __MODPLAYER_FX_POSITION_JUMP, __MODPLAYER_FX_PATTERN_BREAK, _
             __MODPLAYER_FX_SPEED_TEMPO, __MODPLAYER_FX_SPEED, __MODPLAYER_FX_TEMPO
            UI_GetEffectColor = TUI_COLOR_LIGHT_RED

        CASE ELSE
            ' Arpeggio / arpeggio memory, extended Exy, fine delay, sound control, MIDI macro
            UI_GetEffectColor = TUI_COLOR_LIGHT_CYAN
    END SELECT
END FUNCTION

''' @brief Draws the centered channel-range label (row 9) and horizontal channel scrollbar (row 10).
''' @param totalChans Total channels in the active module.
''' @param visibleChans Maximum number of channels visible simultaneously.
''' @param chanOffset In/Out: 0-based first visible channel offset.
''' @return Number of visible channels on the current page.
FUNCTION __UI_DrawChannelScrollHeader& (totalChans AS LONG, visibleChans AS LONG, chanOffset AS LONG)
    DIM maxOffset AS LONG: maxOffset = _MAX(0, totalChans - visibleChans)
    chanOffset = _CLAMP(chanOffset, 0, maxOffset)

    DIM endCh AS LONG: endCh = _MIN(totalChans, chanOffset + visibleChans)
    DIM pageInfo AS STRING
    pageInfo = "Channels " + _TOSTR$(chanOffset + 1) + " - " + _TOSTR$(endCh) + " of " + _TOSTR$(totalChans)
    DIM infoX AS LONG: infoX = UI_TRACKER_GRID_X + (UI_TRACKER_GRID_W - LEN(pageInfo)) \ 2
    COLOR TUI_COLOR_BRIGHT_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (infoX, 9), pageInfo

    DIM newChOffset1 AS LONG
    newChOffset1 = TUI_ScrollBarH(UI_TRACKER_GRID_X, 10, UI_TRACKER_GRID_W, chanOffset + 1, visibleChans, totalChans)
    chanOffset = newChOffset1 - 1

    __UI_DrawChannelScrollHeader = _MIN(visibleChans, totalChans - chanOffset)
END FUNCTION

''' @brief Computes starting column and total width to center the tracker matrix in cols 3..142.
''' @param visCount Number of visible channels (1 to UI_TRACKER_VISIBLE_CHANNELS).
''' @param outStartX Output: 1-based starting column of the PAT:ROW column.
''' @param outMatrixW Output: total character width including PAT:ROW, visible channels, and closing border.
SUB UI_GetTrackerLayout (visCount AS LONG, outStartX AS LONG, outMatrixW AS LONG)
    DIM clampedVis AS LONG: clampedVis = _CLAMP(visCount, 1, UI_TRACKER_VISIBLE_CHANNELS)
    outMatrixW = UI_TRACKER_PATCOL_W + clampedVis * UI_TRACKER_CHAN_STRIDE + 1
    outStartX = UI_TRACKER_GRID_X + (UI_TRACKER_GRID_W - outMatrixW) \ 2
END SUB

''' @brief Renders View 1: Multi-channel tracker pattern matrix with 8-channel viewport.
''' @param player The active MODPlayer instance.
''' @param chanOffset In/Out: 0-based channel viewport offset (0, 8, 16, 24...).
SUB UI_RenderTracker (player AS MODPlayer, chanOffset AS LONG)
    IF NOT player.song.isPlaying THEN EXIT SUB

    DIM totalChans AS LONG: totalChans = player.song.channels
    IF totalChans < 1 THEN EXIT SUB

    DIM curPat AS LONG: curPat = player.order(player.song.orderPosition)
    IF curPat < 0 _ORELSE curPat >= player.song.patterns THEN EXIT SUB

    DIM visCount AS LONG
    visCount = __UI_DrawChannelScrollHeader(totalChans, UI_TRACKER_VISIBLE_CHANNELS, chanOffset)
    DIM matrixX AS LONG, matrixW AS LONG
    UI_GetTrackerLayout visCount, matrixX, matrixW
    DIM div0X AS LONG: div0X = matrixX + UI_TRACKER_PATCOL_W
    DIM endDivX AS LONG: endDivX = matrixX + matrixW - 1

    ' Pattern Header Row (row 12)
    COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
    _PRINTSTRING (matrixX, 12), SPACE$(matrixW)
    _PRINTSTRING (matrixX, 12), "  PAT:ROW  "

    DIM vc AS LONG
    FOR vc = 0 TO visCount - 1
        DIM ch AS LONG: ch = chanOffset + vc
        DIM divX AS LONG: divX = div0X + vc * UI_TRACKER_CHAN_STRIDE
        DIM chBadgeX AS LONG: chBadgeX = divX + 2

        COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
        _PRINTSTRING (divX, 12), __UI_GLYPH_VLINE

        DIM chSub AS STRING: chSub = MODPlayer_GetChannelSubtypeCaption(player, ch)
        DIM badgeText AS STRING
        IF chSub = "PCM" THEN
            badgeText = RIGHT$("0" + _TOSTR$(ch + 1), 2)
        ELSE
            badgeText = chSub
        END IF

        DIM chAct AS _BYTE
        IF TUI_ChannelBadge(chBadgeX, 12, ch, badgeText, MODPlayer_IsChannelMuted(player, ch), MODPlayer_IsChannelSoloed(player, ch), chAct) THEN
            IF chAct = TUI_CHANNEL_ACTION_MUTE THEN
                MODPlayer_ToggleChannelMute player, ch
            ELSEIF chAct = TUI_CHANNEL_ACTION_SOLO THEN
                MODPlayer_SoloChannel player, ch
            END IF
        END IF

        COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
        _PRINTSTRING (chBadgeX + 4, 12), " S# FX OP"
    NEXT vc
    COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
    _PRINTSTRING (endDivX, 12), __UI_GLYPH_VLINE

    ' Pattern data matrix: rows 13 to 86 (74 rows visible!)
    DIM centerLine AS LONG: centerLine = 50
    DIM dispOrder AS LONG: dispOrder = player.song.orderPosition
    DIM dispRow AS LONG: dispRow = player.song.patternRow
    DIM rowsAbove AS LONG: rowsAbove = centerLine - 13
    DIM blankRowsAbove AS LONG: blankRowsAbove = 0

    ' Rewind dispOrder / dispRow by rowsAbove; keep leading blank rows so current row stays on centerLine
    WHILE rowsAbove > 0
        IF dispRow >= rowsAbove THEN
            dispRow = dispRow - rowsAbove
            rowsAbove = 0
        ELSE
            rowsAbove = rowsAbove - dispRow
            IF dispOrder > 0 THEN
                dispOrder = dispOrder - 1
                DIM prevP AS LONG: prevP = player.order(dispOrder)
                IF prevP >= 0 _ANDALSO prevP < player.song.patterns THEN
                    dispRow = player.pattern(prevP).rows
                ELSE
                    dispRow = 0
                    blankRowsAbove = rowsAbove
                    rowsAbove = 0
                END IF
            ELSE
                dispRow = 0
                blankRowsAbove = rowsAbove
                rowsAbove = 0
            END IF
        END IF
    WEND

    DIM r AS LONG
    FOR r = 13 TO 86
        DIM isValidRow AS _BYTE: isValidRow = _FALSE
        DIM drawP AS LONG: drawP = -1

        IF r >= 13 + blankRowsAbove THEN
            IF dispOrder >= 0 _ANDALSO dispOrder < player.song.orders THEN
                drawP = player.order(dispOrder)
                IF drawP >= 0 _ANDALSO drawP < player.song.patterns THEN
                    IF dispRow >= 0 _ANDALSO dispRow < player.pattern(drawP).rows THEN
                        isValidRow = _TRUE
                    END IF
                END IF
            END IF
        END IF

        IF isValidRow THEN
            DIM isPlayhead AS _BYTE: isPlayhead = (r = centerLine)
            DIM rowBg AS _UNSIGNED LONG
            IF isPlayhead THEN
                rowBg = TUI_COLOR_BLUE
                COLOR TUI_COLOR_BRIGHT_WHITE, rowBg
                _PRINTSTRING (matrixX, r), SPACE$(matrixW)
            ELSE
                rowBg = TUI_COLOR_BLACK
            END IF

            DIM isMeasure AS _BYTE: isMeasure = ((dispRow MOD 16) = 0)
            DIM isBeat AS _BYTE: isBeat = ((dispRow MOD 4) = 0)

            DIM emptyFg AS _UNSIGNED LONG
            DIM divFg AS _UNSIGNED LONG
            IF isPlayhead THEN
                emptyFg = TUI_COLOR_CYAN
                divFg = TUI_COLOR_CYAN
            ELSE
                divFg = TUI_COLOR_GRAY
                IF isMeasure THEN
                    emptyFg = TUI_COLOR_WHITE
                ELSE
                    emptyFg = TUI_COLOR_GRAY
                END IF
            END IF

            DIM hdrFg AS _UNSIGNED LONG
            IF isPlayhead _ORELSE isMeasure THEN
                hdrFg = TUI_COLOR_YELLOW
            ELSEIF isBeat THEN
                hdrFg = TUI_COLOR_LIGHT_CYAN
            ELSE
                hdrFg = TUI_COLOR_WHITE
            END IF

            DIM rowHdr AS STRING
            DIM pStr AS STRING: pStr = _TOSTR$(drawP)
            IF LEN(pStr) < 2 THEN pStr = "0" + pStr
            DIM rStr AS STRING: rStr = _TOSTR$(dispRow)
            IF LEN(rStr) < 2 THEN rStr = "0" + rStr
            DIM coreHdr AS STRING: coreHdr = pStr + ":" + rStr
            DIM hdrPadL AS LONG: hdrPadL = _MAX(0, (UI_TRACKER_PATCOL_W - LEN(coreHdr)) \ 2)
            rowHdr = LEFT$(SPACE$(hdrPadL) + coreHdr + SPACE$(UI_TRACKER_PATCOL_W), UI_TRACKER_PATCOL_W)
            COLOR hdrFg, rowBg
            _PRINTSTRING (matrixX, r), rowHdr

            DIM mutedFg AS _UNSIGNED LONG
            IF isPlayhead THEN mutedFg = TUI_COLOR_WHITE ELSE mutedFg = TUI_COLOR_GRAY

            FOR vc = 0 TO visCount - 1
                ch = chanOffset + vc
                divX = div0X + vc * UI_TRACKER_CHAN_STRIDE
                DIM cellX AS LONG: cellX = divX + 2

                ' Leading divider (1 space left and 1 space right of each 13-col channel slot)
                COLOR divFg, rowBg
                _PRINTSTRING (divX, r), __UI_GLYPH_VLINE

                DIM nNote AS LONG: nNote = player.pattern(drawP).note(dispRow, ch).note
                DIM nSmp AS LONG: nSmp = player.pattern(drawP).note(dispRow, ch).instrument
                DIM nFx AS LONG: nFx = player.pattern(drawP).note(dispRow, ch).effect
                DIM nOp AS LONG: nOp = player.pattern(drawP).note(dispRow, ch).operand

                DIM noteStr AS STRING: noteStr = UI_GetNoteName(nNote)
                DIM smpStr AS STRING
                IF nSmp = 0 THEN smpStr = "--" ELSE smpStr = RIGHT$("0" + _TOSTR$(nSmp), 2)

                DIM fxCodeStr AS STRING, opStr AS STRING
                DIM hasFx AS _BYTE
                IF nFx = __MODPLAYER_FX_ARPEGGIO_MEMORY THEN
                    fxCodeStr = "00"
                    opStr = "00"
                    hasFx = _TRUE
                ELSEIF nFx = 0 _ANDALSO nOp = 0 THEN
                    fxCodeStr = "--"
                    opStr = "--"
                    hasFx = _FALSE
                ELSE
                    fxCodeStr = RIGHT$("0" + HEX$(nFx), 2)
                    opStr = RIGHT$("0" + HEX$(nOp), 2)
                    hasFx = _TRUE
                END IF

                IF MODPlayer_IsChannelMuted(player, ch) THEN
                    COLOR mutedFg, rowBg
                    _PRINTSTRING (cellX, r), noteStr + "  " + smpStr + " " + fxCodeStr + " " + opStr
                ELSE
                    IF nNote = __MODPLAYER_NOTE_NONE THEN
                        COLOR emptyFg, rowBg
                    ELSEIF nNote = __MODPLAYER_NOTE_KEY_OFF THEN
                        COLOR TUI_COLOR_LIGHT_RED, rowBg
                    ELSE
                        COLOR TUI_COLOR_BRIGHT_WHITE, rowBg
                    END IF
                    _PRINTSTRING (cellX, r), noteStr

                    IF nSmp = 0 THEN COLOR emptyFg, rowBg ELSE COLOR TUI_COLOR_YELLOW, rowBg
                    _PRINTSTRING (cellX + 5, r), smpStr

                    IF hasFx THEN
                        COLOR UI_GetEffectColor(nFx, isPlayhead), rowBg
                        _PRINTSTRING (cellX + 8, r), fxCodeStr
                        COLOR TUI_COLOR_WHITE, rowBg
                        _PRINTSTRING (cellX + 11, r), opStr
                    ELSE
                        COLOR emptyFg, rowBg
                        _PRINTSTRING (cellX + 8, r), fxCodeStr + " " + opStr
                    END IF
                END IF
            NEXT vc
            COLOR divFg, rowBg
            _PRINTSTRING (endDivX, r), __UI_GLYPH_VLINE

            ' Advance row
            dispRow = dispRow + 1
            IF dispRow >= player.pattern(drawP).rows THEN
                dispRow = 0
                dispOrder = dispOrder + 1
            END IF
        ELSE
            COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
            _PRINTSTRING (matrixX, r), "   --:--   " + SPACE$(matrixW - UI_TRACKER_PATCOL_W)
        END IF
    NEXT r

    ' Row 87: Voice volume & balance for visible channels
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (matrixX, 87), "  VOL/PAN  "
    FOR vc = 0 TO visCount - 1
        ch = chanOffset + vc
        divX = div0X + vc * UI_TRACKER_CHAN_STRIDE
        cellX = divX + 2
        COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
        _PRINTSTRING (divX, 87), __UI_GLYPH_VLINE

        DIM vV AS LONG: vV = _CLAMP(CLNG(SoftSynth_GetVoiceVolume(player.synth, ch) * 100!), 0, 100)
        DIM vB AS LONG: vB = _CLAMP(CLNG(SoftSynth_GetVoiceBalance(player.synth, ch) * 100!), -100, 100)
        DIM vpStr AS STRING
        vpStr = "V:" + RIGHT$("   " + _TOSTR$(vV), 3) + "  P:" + RIGHT$("    " + _TOSTR$(vB), 4)
        COLOR TUI_COLOR_LIGHT_CYAN, TUI_COLOR_BLACK
        _PRINTSTRING (cellX, 87), vpStr
    NEXT vc
    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (endDivX, 87), __UI_GLYPH_VLINE
END SUB

''' @brief Computes starting column and total width to center the mixer console strips in cols 3..142.
''' @param visCount Number of visible channel strips (1 to UI_MIXER_VISIBLE_CHANNELS).
''' @param outStartX Output: 1-based starting column of the leftmost divider.
''' @param outMatrixW Output: total character width including all visible strips and closing border.
SUB UI_GetMixerLayout (visCount AS LONG, outStartX AS LONG, outMatrixW AS LONG)
    DIM clampedVis AS LONG: clampedVis = _CLAMP(visCount, 1, UI_MIXER_VISIBLE_CHANNELS)
    outMatrixW = clampedVis * UI_MIXER_STRIP_STRIDE + 1
    outStartX = UI_TRACKER_GRID_X + (UI_TRACKER_GRID_W - outMatrixW) \ 2
END SUB

''' @brief Renders View 3: Console Mixer with scrollable channel banks, VU meters, pan pots, and mute/solo.
''' @param player The active MODPlayer instance.
''' @param chanOffset In/Out: 0-based channel viewport offset.
SUB UI_RenderMixer (player AS MODPlayer, chanOffset AS LONG)
    IF NOT player.song.isPlaying THEN
        EXIT SUB
    END IF

    DIM totalChans AS LONG: totalChans = player.song.channels
    IF totalChans < 1 THEN EXIT SUB

    DIM visCount AS LONG
    visCount = __UI_DrawChannelScrollHeader(totalChans, UI_MIXER_VISIBLE_CHANNELS, chanOffset)

    DIM matrixX AS LONG, matrixW AS LONG
    UI_GetMixerLayout visCount, matrixX, matrixW

    ' Vertically centered inside rows 11..87 (77 rows below scrollbar): rows 13..85 (2 blank rows top & bottom)
    CONST MIXER_TOP_Y& = 13&
    CONST MIXER_BOT_Y& = 85&
    CONST MIXER_VU_Y& = 23&
    CONST MIXER_VU_H& = 55&

    DIM vc AS LONG, r AS LONG
    FOR r = MIXER_TOP_Y TO MIXER_BOT_Y
        COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
        FOR vc = 0 TO visCount
            _PRINTSTRING (matrixX + vc * UI_MIXER_STRIP_STRIDE, r), __UI_GLYPH_VLINE
        NEXT vc
    NEXT r

    FOR vc = 0 TO visCount - 1
        DIM c AS LONG: c = chanOffset + vc
        DIM sx AS LONG: sx = matrixX + vc * UI_MIXER_STRIP_STRIDE + 2
        DIM isMuted AS _BYTE: isMuted = MODPlayer_IsChannelMuted(player, c)
        DIM isSoloed AS _BYTE: isSoloed = MODPlayer_IsChannelSoloed(player, c)

        ' Channel Number (row 13)
        DIM chLabel AS STRING: chLabel = _TOSTR$(c + 1)
        IF LEN(chLabel) < 2 THEN chLabel = "0" + chLabel
        DIM hdrStr AS STRING: hdrStr = "[" + chLabel + "]"
        COLOR TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx + _MAX(0, (5 - LEN(hdrStr)) \ 2), MIXER_TOP_Y), hdrStr

        ' Subtype Badge (row 14)
        DIM bText AS STRING: bText = LEFT$(MODPlayer_GetChannelSubtypeCaption(player, c), 5)
        COLOR TUI_THEME_DATA_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx + _MAX(0, (5 - LEN(bText)) \ 2), MIXER_TOP_Y + 1), bText

        ' Interactive Mute / Solo semantic toggle buttons (rows 16-21)
        IF TUI_ToggleButtonColorEx(sx, 16, 5, "M", isMuted, _FALSE, TUI_THEME_STATUS_MUTE_BG, TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_STATUS_ERR_FG, TUI_THEME_TEXT_BRIGHT_FG) THEN
            MODPlayer_ToggleChannelMute player, c
        END IF

        IF TUI_ToggleButtonColorEx(sx, 19, 5, "S", isSoloed, _FALSE, TUI_THEME_STATUS_WARN_FG, TUI_THEME_ACTIVE_TEXT_FG, TUI_THEME_STATUS_WARN_FG, TUI_THEME_ACTIVE_TEXT_FG) THEN
            MODPlayer_SoloChannel player, c
        END IF

        ' Tall 3D VU Meter (rows 23 to 77: 55 characters tall, centered in 5-col strip)
        DIM vVol AS SINGLE: vVol = SoftSynth_GetVoiceVolume(player.synth, c)
        TUI_VUMeter sx + 2, MIXER_VU_Y, MIXER_VU_H, vVol, vVol * 1.1!, isMuted

        ' Volume readout (row 79, fixed width V:  0..V:100, matches Tracker VOL/PAN)
        DIM vPct AS LONG: vPct = _CLAMP(CLNG(vVol * 100!), 0, 100)
        COLOR TUI_THEME_DATA_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx, 79), "V:" + RIGHT$("   " + _TOSTR$(vPct), 3)

        ' Pan readout (row 81, fixed width L100..MID..R100)
        DIM panVal AS SINGLE: panVal = SoftSynth_GetVoiceBalance(player.synth, c)
        DIM panPct AS LONG: panPct = _CLAMP(CLNG(panVal * 100!), -100, 100)
        DIM panStr AS STRING
        IF panPct < -10 THEN
            panStr = "L" + RIGHT$("   " + _TOSTR$(ABS(panPct)), 3) + " "
        ELSEIF panPct > 10 THEN
            panStr = "R" + RIGHT$("   " + _TOSTR$(panPct), 3) + " "
        ELSE
            panStr = " MID "
        END IF
        COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx, 81), panStr

        ' Last Note (row 83, centered)
        DIM lastN AS LONG: lastN = player.channel(c).note
        COLOR TUI_THEME_STATUS_OK_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx + 1, 83), UI_GetNoteName(lastN)

        ' Sample # (row 85, fixed width I:  0..I:999, matches Tracker S#)
        DIM instNum AS LONG: instNum = _CLAMP(player.channel(c).instrument, 0, 999)
        COLOR TUI_THEME_STATUS_WARN_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (sx, 85), "I:" + RIGHT$("   " + _TOSTR$(instNum), 3)
    NEXT vc
END SUB

''' @brief Populates 0-based active flags for instruments currently sounding on any unmuted channel.
''' @param player The active MODPlayer instance.
''' @param outActive() Pre-allocated byte array indexed at least 0 TO player.song.instruments - 1.
SUB UI_BuildActiveInstrumentMask (player AS MODPlayer, outActive() AS _BYTE)
    DIM totalInsts AS LONG: totalInsts = player.song.instruments
    IF totalInsts < 1 THEN EXIT SUB

    DIM i AS LONG
    FOR i = 0 TO totalInsts - 1
        outActive(i) = _FALSE
    NEXT i

    IF NOT player.song.isPlaying THEN EXIT SUB

    DIM c AS LONG
    FOR c = 0 TO player.song.channels - 1
        IF MODPlayer_IsChannelMuted(player, c) THEN _CONTINUE

        DIM instIdx0 AS LONG: instIdx0 = -1
        DIM chSub AS _UNSIGNED _BYTE: chSub = player.channel(c).subtype
        IF chSub >= __MODPLAYER_INSTRUMENT_FM_MELODY _ANDALSO chSub <= __MODPLAYER_INSTRUMENT_FM_HIHAT THEN
            IF player.channel(c).oplKeyOn _ANDALSO player.channel(c).volume > 0 THEN
                instIdx0 = player.channel(c).instrument
            END IF
        ELSEIF player.synth.initialized _ANDALSO c < player.synth.totalVoices THEN
            IF player.synth.voices(c).sound <> SOFTSYNTH_VOICE_NO_SOUND _ANDALSO player.synth.voices(c).volume > 0! THEN
                instIdx0 = player.synth.voices(c).sound
            END IF
        END IF

        IF instIdx0 >= 0 _ANDALSO instIdx0 < totalInsts THEN
            outActive(instIdx0) = _TRUE
        END IF
    NEXT c
END SUB

''' @brief Renders View 4: Instrument & Sample Bank with detailed synth inspector.
''' @param player The active MODPlayer instance.
''' @param selectedInst In/Out: 1-based index of selected instrument.
''' @param scrollOffset In/Out: 1-based top visible index in instrument list.
SUB UI_RenderInstruments (player AS MODPlayer, selectedInst AS LONG, scrollOffset AS LONG)
    SHARED __TUI AS __TUI_Context
    IF NOT player.song.isPlaying THEN
        EXIT SUB
    END IF

    CONST INST_PANEL_X& = 3&
    CONST INST_PANEL_W& = 92& ' cols 3..94 (text cols 5..91 = 87 chars, scrollbar col 92)
    CONST INST_TEXT_X& = 5&
    CONST INST_TEXT_W& = 87&
    CONST INST_NAME_W& = 54&
    CONST INST_SCROLL_X& = 92&
    CONST INSP_PANEL_X& = 97&
    CONST INSP_PANEL_W& = 46& ' cols 97..142 (text cols 99..140 = 42 chars)
    CONST INSP_TEXT_X& = 99&
    CONST INSP_TEXT_W& = 42&

    DIM totalInsts AS LONG: totalInsts = player.song.instruments
    selectedInst = _CLAMP(selectedInst, 1, _MAX(1, totalInsts))

    REDIM isInstActive(0 TO _MAX(0, totalInsts - 1)) AS _BYTE
    UI_BuildActiveInstrumentMask player, isInstActive()

    ' Left Panel: Instrument Table (columns 3 to 94, rows 10 to 86)
    TUI_Panel INST_PANEL_X, 10, INST_PANEL_W, 77, "Sample & Instrument Bank (" + _TOSTR$(totalInsts) + ")", _TRUE

    ' Exact 87-char column header matching row layout: 3 + 1 + 54 + 1 + 3 + 1 + 6 + 1 + 7 + 1 + 4 + 1 + 3 + 1
    DIM instHdr AS STRING
    instHdr = " #  " + "NAME" + SPACE$(INST_NAME_W - 4) + " VOL  C2SPD     LEN LOOP TYP "
    COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
    _PRINTSTRING (INST_TEXT_X, 12), instHdr

    DIM maxRows AS LONG: maxRows = 73
    scrollOffset = _CLAMP(scrollOffset, 1, _MAX(1, totalInsts - maxRows + 1))

    DIM r AS LONG
    FOR r = 0 TO maxRows - 1
        DIM instIdx AS LONG: instIdx = scrollOffset + r
        DIM drawY AS LONG: drawY = 13 + r

        IF instIdx <= totalInsts THEN
            DIM iName AS STRING: iName = player.instrument(instIdx - 1).caption
            IF LEN(iName) > INST_NAME_W THEN
                iName = LEFT$(iName, INST_NAME_W)
            ELSE
                iName = iName + SPACE$(INST_NAME_W - LEN(iName))
            END IF

            DIM iVol AS STRING: iVol = _TOSTR$(player.instrument(instIdx - 1).volume)
            IF LEN(iVol) < 3 THEN iVol = SPACE$(3 - LEN(iVol)) + iVol

            DIM iSpd AS STRING: iSpd = _TOSTR$(player.instrument(instIdx - 1).c2Spd)
            IF LEN(iSpd) < 6 THEN iSpd = SPACE$(6 - LEN(iSpd)) + iSpd

            DIM iLen AS STRING: iLen = _TOSTR$(player.instrument(instIdx - 1).length)
            IF LEN(iLen) < 7 THEN iLen = SPACE$(7 - LEN(iLen)) + iLen

            DIM iLoop AS STRING
            IF player.instrument(instIdx - 1).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP THEN
                iLoop = "Yes "
            ELSEIF player.instrument(instIdx - 1).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP THEN
                iLoop = "Bidi"
            ELSE
                iLoop = "No  "
            END IF

            DIM iType AS STRING
            SELECT CASE player.instrument(instIdx - 1).subtype
                CASE __MODPLAYER_INSTRUMENT_AM_SYNTH: iType = "AM "
                CASE __MODPLAYER_INSTRUMENT_FM_MELODY: iType = "OPL"
                CASE __MODPLAYER_INSTRUMENT_FM_BASSDRUM: iType = "BD "
                CASE __MODPLAYER_INSTRUMENT_FM_SNAREDRUM: iType = "SD "
                CASE __MODPLAYER_INSTRUMENT_FM_TOMTOM: iType = "TT "
                CASE __MODPLAYER_INSTRUMENT_FM_CYMBAL: iType = "CY "
                CASE __MODPLAYER_INSTRUMENT_FM_HIHAT: iType = "HH "
                CASE ELSE: iType = "PCM"
            END SELECT

            DIM rowB AS Bounds2f
            Bounds2f_Set INST_TEXT_X, drawY, INST_SCROLL_X - 0.001!, drawY + 0.999!, rowB
            DIM isRowHovered AS _BYTE
            IF NOT __TUI_IsInputBlockedByModal THEN
                isRowHovered = Bounds2f_ContainsPoint(rowB, __TUI.mousePos) _ANDALSO __TUI.activeId = 0
            END IF

            DIM isSel AS _BYTE: isSel = (instIdx = selectedInst)
            DIM isActive AS _BYTE: isActive = isInstActive(instIdx - 1)
            IF isRowHovered THEN
                IF isActive THEN
                    COLOR TUI_THEME_ACTIVE_TEXT_FG, TUI_THEME_ON_HOVER_BG
                ELSE
                    COLOR TUI_THEME_CTRL_HOVER_FG, TUI_THEME_CTRL_HOVER_BG
                END IF
            ELSEIF isSel THEN
                IF isActive THEN
                    COLOR TUI_COLOR_GREEN, TUI_THEME_SEL_BG
                ELSE
                    COLOR TUI_THEME_SEL_FG, TUI_THEME_SEL_BG
                END IF
            ELSEIF isActive THEN
                COLOR TUI_THEME_STATUS_OK_FG, TUI_THEME_SURFACE_BG
            ELSE
                COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
            END IF

            DIM numStr AS STRING: numStr = RIGHT$("00" + _TOSTR$(instIdx), 3)
            DIM rowStr AS STRING
            rowStr = numStr + " " + iName + " " + iVol + " " + iSpd + " " + iLen + " " + iLoop + " " + iType + " "
            _PRINTSTRING (INST_TEXT_X, drawY), LEFT$(rowStr, INST_TEXT_W)

            ' Mouse click row selection
            IF isRowHovered _ANDALSO TUI_IsMouseClickedInBounds(rowB) THEN
                selectedInst = instIdx
                TUI_ConsumeClick
            END IF
        END IF
    NEXT r

    ' Reset surface colors after table rows so selection/hover backgrounds never bleed into the scrollbar
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG

    ' Standalone Vertical Scrollbar at column 92 (rows 13 to 85, height 73, client area columns 5 to 92)
    scrollOffset = TUI_ScrollBarVEx(INST_SCROLL_X, 13, maxRows, scrollOffset, maxRows, totalInsts, INST_TEXT_X, INST_TEXT_W + 1)

    ' Right Panel: Lean Detailed Synth Inspector (columns 97 to 142, rows 10 to 86)
    TUI_Panel INSP_PANEL_X, 10, INSP_PANEL_W, 77, "Instrument Inspector", _TRUE

    DIM selIdx0 AS LONG: selIdx0 = selectedInst - 1
    DIM slotStr AS STRING: slotStr = "Slot: #" + _TOSTR$(selectedInst) + " - " + player.instrument(selIdx0).caption
    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (INSP_TEXT_X, 12), LEFT$(slotStr, INSP_TEXT_W)

    COLOR TUI_COLOR_LIGHT_CYAN, TUI_COLOR_BLACK
    DIM subName AS STRING
    SELECT CASE player.instrument(selIdx0).subtype
        CASE __MODPLAYER_INSTRUMENT_AM_SYNTH: subName = "StarTrekker AM Synthesizer Voice"
        CASE __MODPLAYER_INSTRUMENT_FM_MELODY: subName = "AdLib OPL2 FM Melodic Instrument"
        CASE __MODPLAYER_INSTRUMENT_FM_BASSDRUM TO __MODPLAYER_INSTRUMENT_FM_HIHAT: subName = "AdLib OPL2 FM Percussion Voice"
        CASE ELSE: subName = "Digital PCM Sample"
    END SELECT
    _PRINTSTRING (INSP_TEXT_X, 14), LEFT$("Type: " + subName, INSP_TEXT_W)

    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (INSP_TEXT_X, 17), "Volume:       " + _TOSTR$(player.instrument(selIdx0).volume) + " / 64"
    _PRINTSTRING (INSP_TEXT_X, 19), "Sample Rate:  " + _TOSTR$(player.instrument(selIdx0).c2Spd) + " Hz (C-2 Spd)"
    _PRINTSTRING (INSP_TEXT_X, 21), "Length:       " + _TOSTR$(player.instrument(selIdx0).length) + " bytes"
    _PRINTSTRING (INSP_TEXT_X, 23), "Loop Start:   " + _TOSTR$(player.instrument(selIdx0).loopStart)
    _PRINTSTRING (INSP_TEXT_X, 25), "Loop End:     " + _TOSTR$(player.instrument(selIdx0).loopEnd)

    IF player.instrument(selIdx0).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH THEN
        ' StarTrekker AM Synth Card
        COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 29), "-- StarTrekker AM Synth --"
        COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
        DIM waveName AS STRING
        SELECT CASE player.instrument(selIdx0).am.waveform
            CASE 0: waveName = "Sine"
            CASE 1: waveName = "Sawtooth"
            CASE 2: waveName = "Square"
            CASE 3: waveName = "Noise"
            CASE ELSE: waveName = "Unknown"
        END SELECT
        _PRINTSTRING (INSP_TEXT_X, 32), "Waveform:     " + waveName
        _PRINTSTRING (INSP_TEXT_X, 34), "Attack 1 Spd: " + _TOSTR$(player.instrument(selIdx0).am.attack1Speed)
        _PRINTSTRING (INSP_TEXT_X, 36), "Attack 1 Lvl: " + _TOSTR$(player.instrument(selIdx0).am.attack1Level)
        _PRINTSTRING (INSP_TEXT_X, 38), "Attack 2 Spd: " + _TOSTR$(player.instrument(selIdx0).am.attack2Speed)
        _PRINTSTRING (INSP_TEXT_X, 40), "Attack 2 Lvl: " + _TOSTR$(player.instrument(selIdx0).am.attack2Level)
        _PRINTSTRING (INSP_TEXT_X, 42), "Decay Speed:  " + _TOSTR$(player.instrument(selIdx0).am.decaySpeed)
        _PRINTSTRING (INSP_TEXT_X, 44), "Sustain Time: " + _TOSTR$(player.instrument(selIdx0).am.sustainTime)
        _PRINTSTRING (INSP_TEXT_X, 46), "Release Spd:  " + _TOSTR$(player.instrument(selIdx0).am.releaseSpeed)
        _PRINTSTRING (INSP_TEXT_X, 48), "Vibrato Spd:  " + _TOSTR$(player.instrument(selIdx0).am.vibSpeed)
        _PRINTSTRING (INSP_TEXT_X, 50), "Vibrato Amp:  " + _TOSTR$(player.instrument(selIdx0).am.vibAmp)
        _PRINTSTRING (INSP_TEXT_X, 52), "Octave Trans: " + _TOSTR$(player.instrument(selIdx0).am.octave)
    ELSEIF player.instrument(selIdx0).subtype >= __MODPLAYER_INSTRUMENT_FM_MELODY _ANDALSO player.instrument(selIdx0).subtype <= __MODPLAYER_INSTRUMENT_FM_HIHAT THEN
        ' OPL2 FM Synth Card
        COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 29), "-- AdLib OPL2 FM Registers --"
        COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 32), "Modulator Parameters (D00-D05):"
        _PRINTSTRING (INSP_TEXT_X + 2, 34), "Mult/KSR/EGT/VIB/AM: &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(0)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 36), "KSL / Total Level:   &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(2)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 38), "Attack / Decay Rate: &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(4)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 40), "Sustain / Release:   &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(6)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 42), "Waveform Select:     &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(8)), 2)

        _PRINTSTRING (INSP_TEXT_X, 45), "Carrier Parameters (D06-D0B):"
        _PRINTSTRING (INSP_TEXT_X + 2, 47), "Mult/KSR/EGT/VIB/AM: &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(1)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 49), "KSL / Total Level:   &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(3)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 51), "Attack / Decay Rate: &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(5)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 53), "Sustain / Release:   &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(7)), 2)
        _PRINTSTRING (INSP_TEXT_X + 2, 55), "Waveform Select:     &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(9)), 2)

        _PRINTSTRING (INSP_TEXT_X, 58), "Feedback / Connect:  &H" + RIGHT$("0" + HEX$(player.instrument(selIdx0).adlib(10)), 2)
    ELSE
        ' Digital PCM Sample Info
        COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 29), "-- PCM Sample Info --"
        COLOR TUI_COLOR_LIGHT_CYAN, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 34), STRING$(INSP_TEXT_W, __UI_GLYPH_HLINE)
        COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
        _PRINTSTRING (INSP_TEXT_X, 38), "Direct digital PCM playback buffer"
    END IF
END SUB

''' @brief Renders View 5: Multi-song Playlist Queue Manager.
''' @param pl The Playlist instance.
''' @param selectedItem In/Out: 1-based index of selected playlist track.
''' @param scrollOffset In/Out: 1-based top visible index.
''' @return UI_ACTION code if an action was triggered.
FUNCTION UI_RenderPlaylist%% (pl AS Playlist, selectedItem AS LONG, scrollOffset AS LONG)
    SHARED __TUI AS __TUI_Context
    DIM action AS _BYTE

    CONST PL_PANEL_X& = 3&
    CONST PL_PANEL_W& = 112& ' cols 3..114 (list cols 5..111 = 107 chars, v-scroll col 112)
    CONST PL_LIST_X& = 5&
    CONST PL_LIST_Y& = 12&
    CONST PL_VIS_ROWS& = 72& ' rows 12..83
    CONST PL_TEXT_W& = 107&
    CONST PL_PFX_W& = 7& ' "X 001. "
    CONST PL_NAME_W& = 100& ' PL_TEXT_W - PL_PFX_W
    CONST PL_VSCROLL_X& = 112&
    CONST PL_HSCROLL_Y& = 84&
    CONST QM_PANEL_X& = 117&
    CONST QM_PANEL_W& = 26& ' cols 117..142
    CONST QM_BTN_X& = 119&
    CONST QM_BTN_W& = 22& ' innerW = 20 (fits 17-char captions comfortably)

    ' Left Panel: Playlist Queue Table (columns 3 to 114, rows 10 to 86)
    TUI_Panel PL_PANEL_X, 10, PL_PANEL_W, 77, "Playback Queue (" + _TOSTR$(pl.count) + " Tracks)", _TRUE

    DIM maxNameLen AS LONG: maxNameLen = PL_NAME_W
    DIM i AS LONG
    FOR i = 1 TO pl.count
        IF LEN(pl.entries(i).fileName) > maxNameLen THEN maxNameLen = LEN(pl.entries(i).fileName)
    NEXT i

    STATIC plHScroll AS LONG
    plHScroll = _CLAMP(plHScroll, 1, _MAX(1, maxNameLen - PL_NAME_W + 1))
    DIM maxScroll AS LONG: maxScroll = _MAX(1, pl.count - PL_VIS_ROWS + 1)
    scrollOffset = _CLAMP(scrollOffset, 1, maxScroll)

    DIM activated AS LONG
    DIM r AS LONG
    FOR r = 0 TO PL_VIS_ROWS - 1
        DIM itemIdx AS LONG: itemIdx = scrollOffset + r
        DIM drawY AS LONG: drawY = PL_LIST_Y + r

        IF itemIdx <= pl.count THEN
            DIM mark AS STRING: mark = _IIF(itemIdx = pl.currentIndex, __UI_GLYPH_RIGHT_ARROW + " ", "  ")
            DIM pfx AS STRING: pfx = mark + RIGHT$("00" + _TOSTR$(itemIdx), 3) + ". "

            DIM rawName AS STRING: rawName = pl.entries(itemIdx).fileName
            DIM visName AS STRING
            IF plHScroll > 1 THEN
                IF LEN(rawName) >= plHScroll THEN
                    visName = MID$(rawName, plHScroll, PL_NAME_W)
                ELSE
                    visName = ""
                END IF
            ELSE
                visName = MID$(rawName, 1, PL_NAME_W)
            END IF
            IF LEN(visName) < PL_NAME_W THEN visName = visName + SPACE$(PL_NAME_W - LEN(visName))

            DIM isSelected AS _BYTE: isSelected = (itemIdx = selectedItem)
            DIM rowBounds AS Bounds2f
            Bounds2f_Set PL_LIST_X, drawY, PL_VSCROLL_X - 0.001!, drawY + 0.999!, rowBounds
            DIM isRowHovered AS _BYTE
            IF NOT __TUI_IsInputBlockedByModal THEN
                isRowHovered = Bounds2f_ContainsPoint(rowBounds, __TUI.mousePos) _ANDALSO __TUI.activeId = 0
            END IF

            IF isRowHovered THEN
                selectedItem = itemIdx
            END IF

            IF isRowHovered _ANDALSO __TUI.activeId = 0 _ANDALSO TUI_IsMouseClickedInBounds(rowBounds) THEN
                selectedItem = itemIdx
                activated = itemIdx
                TUI_ConsumeClick
            END IF

            IF isRowHovered THEN
                COLOR TUI_THEME_CTRL_HOVER_FG, TUI_THEME_CTRL_HOVER_BG
                _PRINTSTRING (PL_LIST_X, drawY), pfx + visName
            ELSEIF isSelected THEN
                COLOR TUI_THEME_SEL_FG, TUI_THEME_SEL_BG
                _PRINTSTRING (PL_LIST_X, drawY), pfx + visName
            ELSE
                IF itemIdx = pl.currentIndex THEN
                    COLOR TUI_THEME_STATUS_OK_FG, TUI_THEME_SURFACE_BG
                    _PRINTSTRING (PL_LIST_X, drawY), mark
                    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
                    _PRINTSTRING (PL_LIST_X + LEN(mark), drawY), RIGHT$(pfx, LEN(pfx) - LEN(mark)) + visName
                ELSE
                    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
                    _PRINTSTRING (PL_LIST_X, drawY), pfx + visName
                END IF
            END IF
        ELSE
            COLOR TUI_THEME_SURFACE_BG, TUI_THEME_SURFACE_BG
            _PRINTSTRING (PL_LIST_X, drawY), SPACE$(PL_TEXT_W)
        END IF
    NEXT r

    ' Reset surface colors after list rows so selection/hover backgrounds never bleed into the scrollbars
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG

    ' Standalone Vertical Scrollbar at column 112 (rows 12 to 83, height 72, client columns 5 to 112)
    ' Inherits Up, Down, PageUp, PageDown, Home, End, and mouse wheel
    scrollOffset = TUI_ScrollBarVEx(PL_VSCROLL_X, PL_LIST_Y, PL_VIS_ROWS, scrollOffset, PL_VIS_ROWS, pl.count, PL_LIST_X, PL_TEXT_W + 1)

    ' Standalone Horizontal Scrollbar spanning full list width at row 84 (columns 5 to 111, width 107)
    ' Inherits Left and Right arrow keys
    plHScroll = TUI_ScrollBarHEx(PL_LIST_X, PL_HSCROLL_Y, PL_TEXT_W, plHScroll, PL_NAME_W, maxNameLen, PL_LIST_Y, PL_VIS_ROWS + 1)

    ' Enter key confirms selected item in playlist table
    DIM tableBounds AS Bounds2f
    Bounds2f_Set PL_LIST_X, PL_LIST_Y, PL_VSCROLL_X - 0.001!, PL_LIST_Y + PL_VIS_ROWS - 0.001!, tableBounds
    IF NOT __TUI_IsInputBlockedByModal THEN
        IF Bounds2f_ContainsPoint(tableBounds, __TUI.mousePos) THEN
            IF Input_PeekKeyboardKey = KEY_ENTER THEN
                Input_ConsumeKeyboardKey
                IF selectedItem >= 1 _ANDALSO selectedItem <= pl.count THEN
                    activated = selectedItem
                END IF
            END IF
        END IF
    END IF

    ' Keep selection within visible bounds when scrollOffset was moved by vertical scrollbar
    IF selectedItem < scrollOffset THEN
        selectedItem = scrollOffset
    ELSEIF pl.count > 0 _ANDALSO selectedItem >= scrollOffset + PL_VIS_ROWS THEN
        selectedItem = scrollOffset + PL_VIS_ROWS - 1
    END IF

    ' Corner junction cell at (112, 84)
    COLOR TUI_THEME_TRACK_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (PL_VSCROLL_X, PL_HSCROLL_Y), __TUI_GLYPH_CORNER_BR

    IF activated > 0 THEN
        pl.currentIndex = activated
        action = UI_ACTION_PLAY_INDEX
    END IF

    ' Right Panel: Lean Queue Manager (columns 117 to 142, rows 10 to 86)
    TUI_Panel QM_PANEL_X, 10, QM_PANEL_W, 77, "Queue Manager", _TRUE

    DIM bY AS LONG: bY = 12
    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, __UI_GLYPH_NOTE + " Add File(s)...") THEN action = UI_ACTION_ADD_FILE
    bY = bY + 4

    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, __UI_GLYPH_NOTE + " Add Folder...") THEN action = UI_ACTION_ADD_FOLDER
    bY = bY + 4

    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, "- Remove Selected") THEN
        IF selectedItem >= 1 _ANDALSO selectedItem <= pl.count THEN
            Playlist_Remove pl, selectedItem
        END IF
    END IF
    bY = bY + 4

    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, "Clear Playlist") THEN
        Playlist_Clear pl
    END IF
    bY = bY + 6

    ' Shuffle toggle
    IF TUI_ToggleButton(QM_BTN_X, bY, QM_BTN_W, _IIF(pl.isShuffle, "Shuffle: ON ", "Shuffle: OFF"), pl.isShuffle) THEN
        Playlist_SetShuffle pl, NOT pl.isShuffle
    END IF
    bY = bY + 4

    ' Repeat mode toggle
    DIM rLabel AS STRING
    SELECT CASE pl.repeatMode
        CASE PLAYLIST_REPEAT_NONE: rLabel = "Loop: None"
        CASE PLAYLIST_REPEAT_ALL: rLabel = "Loop: All "
        CASE PLAYLIST_REPEAT_ONE: rLabel = "Loop: Song"
    END SELECT
    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, rLabel) THEN
        DIM nextR AS _BYTE
        SELECT CASE pl.repeatMode
            CASE PLAYLIST_REPEAT_NONE: nextR = PLAYLIST_REPEAT_ALL
            CASE PLAYLIST_REPEAT_ALL: nextR = PLAYLIST_REPEAT_ONE
            CASE PLAYLIST_REPEAT_ONE: nextR = PLAYLIST_REPEAT_NONE
        END SELECT
        Playlist_SetRepeatMode pl, nextR
    END IF
    bY = bY + 6

    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, "Save M3U Playlist") THEN
        DIM saveM3UPath AS STRING
        saveM3UPath = _OPENFILEDIALOG$("Save Playlist M3U", , "*.m3u|*.m3u8", "M3U Playlist Files", _FALSE)
        IF LEN(saveM3UPath) > 0 THEN Playlist_SaveM3U pl, saveM3UPath
    END IF
    bY = bY + 4

    IF TUI_Button(QM_BTN_X, bY, QM_BTN_W, "Load M3U Playlist") THEN
        DIM loadM3UPath AS STRING
        loadM3UPath = _OPENFILEDIALOG$("Load Playlist M3U", , "*.m3u|*.m3u8", "M3U Playlist Files", _FALSE)
        IF LEN(loadM3UPath) > 0 THEN Playlist_LoadM3U pl, loadM3UPath
    END IF

    ' Queue statistics anchored cleanly near the bottom of the panel (rows 79 to 84)
    COLOR TUI_THEME_MUTED_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (QM_BTN_X, 77), STRING$(QM_BTN_W, __UI_GLYPH_HLINE)
    COLOR TUI_THEME_STATUS_WARN_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (QM_BTN_X, 79), "Queue Statistics:"
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (QM_BTN_X, 81), "Total Tracks:  " + _TOSTR$(pl.count)
    _PRINTSTRING (QM_BTN_X, 83), "Current Index: " + _TOSTR$(pl.currentIndex)

    UI_RenderPlaylist = action
END FUNCTION

''' @brief Prints a muted label paired with a colored value for technical spec grids.
''' @param x Left column.
''' @param y Row.
''' @param label Label text drawn in gray.
''' @param value Value text drawn in valCol.
''' @param valCol Foreground color for the value text.
SUB __UI_PrintSpecKV (x AS LONG, y AS LONG, label AS STRING, value AS STRING, valCol AS _UNSIGNED LONG)
    COLOR TUI_THEME_MUTED_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (x, y), label
    COLOR valCol, TUI_THEME_SURFACE_BG
    _PRINTSTRING (x + LEN(label), y), value
END SUB

''' @brief Prints a hardware/engine flag label with an aligned Yes/No indicator.
''' @param x Left column.
''' @param y Row.
''' @param label Flag label drawn in gray.
''' @param flag Boolean flag state.
''' @param valOffset Column offset from x where "Yes"/"No " begins.
SUB __UI_PrintSpecFlag (x AS LONG, y AS LONG, label AS STRING, flag AS _BYTE, valOffset AS LONG)
    COLOR TUI_THEME_MUTED_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (x, y), label
    IF flag THEN
        COLOR TUI_THEME_STATUS_OK_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (x + valOffset, y), "Yes"
    ELSE
        COLOR TUI_THEME_MUTED_FG, TUI_THEME_SURFACE_BG
        _PRINTSTRING (x + valOffset, y), "No "
    END IF
END SUB

''' @brief Splits song comment/message text into lines dynamically without a fixed row cap.
''' @param commentText Raw song comment string (LF or CRLF separated).
''' @param outLines Output 1-based dynamic array of line strings.
''' @param outNumLines Output count of parsed lines (0 if commentText is empty).
''' @param outMaxLineLen Output length of the longest parsed line.
SUB UI_SplitCommentLines (commentText AS STRING, outLines() AS STRING, outNumLines AS LONG, outMaxLineLen AS LONG)
    outNumLines = 0
    outMaxLineLen = 0

    DIM tL AS LONG: tL = LEN(commentText)
    IF tL = 0 THEN
        REDIM outLines(1 TO 1) AS STRING
        EXIT SUB
    END IF

    DIM cap AS LONG: cap = 128
    REDIM outLines(1 TO cap) AS STRING

    DIM pS AS LONG: pS = 1
    WHILE pS <= tL
        DIM pE AS LONG: pE = INSTR(pS, commentText, _STR_LF)
        DIM lStr AS STRING
        IF pE > 0 THEN
            lStr = MID$(commentText, pS, pE - pS)
            pS = pE + 1
        ELSE
            lStr = MID$(commentText, pS)
            pS = tL + 1
        END IF
        IF RIGHT$(lStr, 1) = _CHR_CR THEN lStr = LEFT$(lStr, LEN(lStr) - 1)

        outNumLines = outNumLines + 1
        IF outNumLines > cap THEN
            cap = cap * 2
            REDIM _PRESERVE outLines(1 TO cap) AS STRING
        END IF
        outLines(outNumLines) = lStr
        IF LEN(lStr) > outMaxLineLen THEN outMaxLineLen = LEN(lStr)
    WEND
END SUB

''' @brief Renders View 6: Song Metadata, Technical Specifications, and Lyrics / Comments.
''' @param player The active MODPlayer instance.
''' @param commentScroll In/Out: Scroll offset for song comment text lines.
SUB UI_RenderSongInfo (player AS MODPlayer, commentScroll AS LONG)
    IF NOT player.song.isPlaying THEN
        EXIT SUB
    END IF

    CONST SI_PANEL_X& = 3&
    CONST SI_PANEL_W& = 140& ' cols 3..142 (usable interior cols 5..140 = 136 chars)
    CONST SI_SPEC_Y& = 10&
    CONST SI_SPEC_H& = 19& ' rows 10..28
    CONST SI_INNER_X& = 5&
    CONST SI_INNER_W& = 136&
    CONST SI_COL1_X& = 5&
    CONST SI_DIV1_X& = 45&
    CONST SI_COL2_X& = 47&
    CONST SI_DIV2_X& = 87&
    CONST SI_COL3A_X& = 89&
    CONST SI_COL3B_X& = 117&
    CONST SI_FLAG_VAL_OFF& = 21&

    CONST SI_MSG_PANEL_Y& = 30&
    CONST SI_MSG_PANEL_H& = 57& ' rows 30..86
    CONST SI_MSG_X& = 5&
    CONST SI_MSG_Y& = 32&
    CONST SI_MSG_VIS_ROWS& = 52& ' rows 32..83
    CONST SI_MSG_TEXT_W& = 135& ' cols 5..139 (v-scroll at col 140, blank margin at col 141)
    CONST SI_MSG_VSCROLL_X& = 140&
    CONST SI_MSG_HSCROLL_Y& = 84&

    ' Top Panel: Technical Specifications (columns 3 to 142, rows 10 to 28)
    TUI_Panel SI_PANEL_X, SI_SPEC_Y, SI_PANEL_W, SI_SPEC_H, "Technical Specifications & Tracker Features", _TRUE

    ' Full-width Song Name row prevents long titles from colliding with adjacent columns
    DIM songTitle AS STRING: songTitle = player.song.caption
    IF LEN(songTitle) > 0 THEN
        __UI_PrintSpecKV SI_INNER_X, 12, "Song Name: ", LEFT$(songTitle, SI_INNER_W - 11), TUI_COLOR_YELLOW
    ELSE
        __UI_PrintSpecKV SI_INNER_X, 12, "Song Name: ", "[Untitled Module]", TUI_COLOR_GRAY
    END IF

    ' Horizontal rule with T-junctions above the 3-column spec grid
    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (SI_INNER_X, 13), STRING$(SI_INNER_W, __UI_GLYPH_HLINE)
    _PRINTSTRING (SI_DIV1_X, 13), __UI_GLYPH_T_DOWN
    _PRINTSTRING (SI_DIV2_X, 13), __UI_GLYPH_T_DOWN

    DIM dY AS LONG
    FOR dY = 14 TO 26
        _PRINTSTRING (SI_DIV1_X, dY), __UI_GLYPH_VLINE
        _PRINTSTRING (SI_DIV2_X, dY), __UI_GLYPH_VLINE
    NEXT dY

    ' Section headers
    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (SI_COL1_X, 14), "Module Details"
    COLOR TUI_COLOR_LIGHT_CYAN, TUI_COLOR_BLACK
    _PRINTSTRING (SI_COL2_X, 14), "Playback & Audio"
    COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
    _PRINTSTRING (SI_COL3A_X, 14), "Engine & Hardware Flags"

    ' Column 1: Module metadata
    DIM subStr AS STRING: subStr = RTRIM$(String_MakePrintable(player.song.subtype))
    __UI_PrintSpecKV SI_COL1_X, 16, "Format:       ", UI_GetFormatName(player.song.format) + " (" + subStr + ")", TUI_COLOR_BRIGHT_WHITE
    __UI_PrintSpecKV SI_COL1_X, 18, "Channels:     ", _TOSTR$(player.song.channels), TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL1_X, 20, "Orders:       ", _TOSTR$(player.song.orders), TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL1_X, 22, "Loop Order:   ", _TOSTR$(player.song.endJumpOrder), TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL1_X, 24, "Patterns:     ", _TOSTR$(player.song.patterns), TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL1_X, 26, "Instruments:  ", _TOSTR$(player.song.instruments), TUI_COLOR_WHITE

    ' Column 2: Playback & mixer specs
    __UI_PrintSpecKV SI_COL2_X, 16, "Default BPM:   ", _TOSTR$(player.song.defaultBPM), TUI_COLOR_LIGHT_CYAN
    __UI_PrintSpecKV SI_COL2_X, 18, "Default Speed: ", _TOSTR$(player.song.defaultSpeed), TUI_COLOR_LIGHT_CYAN
    __UI_PrintSpecKV SI_COL2_X, 20, "Global Volume: ", _TOSTR$(player.song.defaultGlobalVolume) + " / 64", TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL2_X, 22, "Stereo Mode:   ", _IIF(player.song.isStereo, "Stereo Panning", "Mono"), TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL2_X, 24, "Mixer Rate:    ", _TOSTR$(SoftSynth_GetSampleRate(player.synth)) + " Hz", TUI_COLOR_WHITE
    __UI_PrintSpecKV SI_COL2_X, 26, "Mixer Voices:  ", _TOSTR$(SoftSynth_GetTotalVoices(player.synth)), TUI_COLOR_WHITE

    ' Column 3: Engine & hardware flags (two balanced sub-columns)
    __UI_PrintSpecFlag SI_COL3A_X, 16, "Amiga Filter (LPF):", player.song.useAmigaLPF, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3A_X, 18, "Amiga Vol Slides:", player.song.useAmigaSlides, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3A_X, 20, "Amiga Period Limits:", player.song.useAmigaLimits, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3A_X, 22, "ST2 Vibrato Mode:", player.song.useST2Vibrato, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3A_X, 24, "ST2 Tempo Mode:", player.song.useST2Tempo, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3A_X, 26, "MTM Tempo Mode:", player.song.useMTMTempoMode, SI_FLAG_VAL_OFF

    __UI_PrintSpecFlag SI_COL3B_X, 16, "ST3.00 Vol Slides:", player.song.useST300VolumeSlides, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3B_X, 18, "ST3 Arp Portamento:", player.song.useST3PortamentoAfterArpeggio, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3B_X, 20, "AdLib FM Channels:", player.song.hasFMChannels, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3B_X, 22, "OPL3 Waveforms:", player.song.usesOPL3Waveforms, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3B_X, 24, "Volume Optimize:", player.song.useVolumeOptimization, SI_FLAG_VAL_OFF
    __UI_PrintSpecFlag SI_COL3B_X, 26, "SB Filter / SFX:", player.song.useFilterSFX, SI_FLAG_VAL_OFF

    ' Parse song message lines dynamically before drawing the bottom panel title
    DIM commentText AS STRING: commentText = player.song.comment
    REDIM cLines(1 TO 1) AS STRING
    DIM numLines AS LONG
    DIM maxLineLen AS LONG
    UI_SplitCommentLines commentText, cLines(), numLines, maxLineLen

    DIM msgTitle AS STRING
    IF numLines = 1 THEN
        msgTitle = "Song Message / Comments / Lyrics (1 Line)"
    ELSEIF numLines > 1 THEN
        msgTitle = "Song Message / Comments / Lyrics (" + _TOSTR$(numLines) + " Lines)"
    ELSE
        msgTitle = "Song Message / Comments / Lyrics"
    END IF

    ' Bottom Panel: Song Message / Comments / Lyrics (columns 3 to 142, rows 30 to 86)
    TUI_Panel SI_PANEL_X, SI_MSG_PANEL_Y, SI_PANEL_W, SI_MSG_PANEL_H, msgTitle, _TRUE

    STATIC msgHScroll AS LONG
    STATIC lastSongCaption AS STRING
    STATIC lastCommentLen AS LONG
    IF lastSongCaption <> player.song.caption _ORELSE lastCommentLen <> LEN(commentText) THEN
        msgHScroll = 1
        lastSongCaption = player.song.caption
        lastCommentLen = LEN(commentText)
    END IF

    DIM effMaxLineLen AS LONG: effMaxLineLen = _MAX(SI_MSG_TEXT_W, maxLineLen)
    msgHScroll = _CLAMP(msgHScroll, 1, _MAX(1, effMaxLineLen - SI_MSG_TEXT_W + 1))
    commentScroll = _CLAMP(commentScroll, 1, _MAX(1, numLines - SI_MSG_VIS_ROWS + 1))

    IF numLines = 0 THEN
        COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
        _PRINTSTRING (SI_MSG_X, SI_MSG_Y), "No author comments or message embedded in this module."
    ELSE
        DIM li AS LONG
        FOR li = 0 TO SI_MSG_VIS_ROWS - 1
            DIM lineIdx AS LONG: lineIdx = commentScroll + li
            IF lineIdx <= numLines THEN
                DIM rawLine AS STRING: rawLine = cLines(lineIdx)
                DIM visLine AS STRING
                IF msgHScroll > 1 THEN
                    IF LEN(rawLine) >= msgHScroll THEN
                        visLine = MID$(rawLine, msgHScroll, SI_MSG_TEXT_W)
                    ELSE
                        visLine = ""
                    END IF
                ELSE
                    visLine = MID$(rawLine, 1, SI_MSG_TEXT_W)
                END IF
                IF LEN(visLine) < SI_MSG_TEXT_W THEN visLine = visLine + SPACE$(SI_MSG_TEXT_W - LEN(visLine))
                COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
                _PRINTSTRING (SI_MSG_X, SI_MSG_Y + li), visLine
            END IF
        NEXT li
    END IF

    ' Reset surface colors before rendering scrollbars
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG

    ' Standalone Vertical Scrollbar at column 140 (rows 32 to 83, height 52, client columns 5 to 140)
    ' Inherits Up, Down, PageUp, PageDown, Home, End, and mouse wheel
    commentScroll = TUI_ScrollBarVEx(SI_MSG_VSCROLL_X, SI_MSG_Y, SI_MSG_VIS_ROWS, commentScroll, SI_MSG_VIS_ROWS, numLines, SI_MSG_X, SI_MSG_TEXT_W + 1)

    ' Standalone Horizontal Scrollbar spanning full message width at row 84 (columns 5 to 139, width 135)
    ' Inherits Left and Right arrow keys only when a line exceeds 135 columns
    msgHScroll = TUI_ScrollBarHEx(SI_MSG_X, SI_MSG_HSCROLL_Y, SI_MSG_TEXT_W, msgHScroll, SI_MSG_TEXT_W, effMaxLineLen, SI_MSG_Y, SI_MSG_VIS_ROWS + 1)

    ' Corner junction cell at (140, 84)
    COLOR TUI_THEME_TRACK_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (SI_MSG_VSCROLL_X, SI_MSG_HSCROLL_Y), __TUI_GLYPH_CORNER_BR
END SUB

''' @brief Renders one stereo channel section in the oscilloscope panel (header, metrics, scale, and waveform).
''' @param title Channel label caption.
''' @param x Left character column of the trace viewport.
''' @param headerY Character row for channel caption and metrics.
''' @param scopeY Top character row of the waveform trace area.
''' @param w Width in character columns of the trace area.
''' @param h Height in character rows of the trace area.
''' @param samples() Interleaved stereo audio buffer.
''' @param trigFrame Zero-based trigger starting frame index.
''' @param windowFrames Number of audio frames plotted horizontally across w.
''' @param sampleOffset Zero-based channel offset (0 = Left, 1 = Right).
''' @param gain Amplitude scale factor.
''' @param peak Measured peak amplitude.
''' @param rms Measured RMS amplitude.
''' @param chColor Foreground display color for channel header and trace.
SUB __UI_RenderOscilloscopeChannel (title AS STRING, x AS LONG, headerY AS LONG, scopeY AS LONG, w AS LONG, h AS LONG, samples() AS SINGLE, trigFrame AS LONG, windowFrames AS LONG, sampleOffset AS LONG, gain AS SINGLE, peak AS SINGLE, rms AS SINGLE, chColor AS _UNSIGNED LONG)
    COLOR chColor, TUI_COLOR_BLACK
    _PRINTSTRING (x, headerY), title

    DIM pctPeak AS LONG: pctPeak = _CLAMP(CLNG(peak * 100!), 0, 999)
    DIM pctRms AS LONG: pctRms = _CLAMP(CLNG(rms * 100!), 0, 999)
    DIM gTenths AS LONG: gTenths = _CLAMP(CLNG(gain * 10!), 1, 999)
    DIM scaleStr AS STRING: scaleStr = _TOSTR$(gTenths \ 10) + "." + _TOSTR$(gTenths MOD 10) + "x"
    DIM statX AS LONG: statX = x + w - 34

    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (statX, headerY), "Peak:"
    COLOR _IIF(peak >= 1!, TUI_COLOR_LIGHT_RED, TUI_COLOR_WHITE), TUI_COLOR_BLACK
    _PRINTSTRING (statX + 5, headerY), RIGHT$("   " + _TOSTR$(pctPeak) + "%", 5)

    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (statX + 10, headerY), "  RMS:"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (statX + 16, headerY), RIGHT$("   " + _TOSTR$(pctRms) + "%", 5)

    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (statX + 21, headerY), "  Scale:"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (statX + 29, headerY), RIGHT$("  " + scaleStr, 5)

    ' Vertical amplitude scale markers (+ / 0 / -) left of trace viewport
    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (x - 1, scopeY), "+"
    _PRINTSTRING (x - 1, scopeY + h \ 2), "0"
    _PRINTSTRING (x - 1, scopeY + h - 1), "-"

    TUI_WaveformPlot x, scopeY, w, h, samples(), trigFrame, windowFrames, sampleOffset, 2, gain, chColor, TUI_COLOR_GRAY
END SUB

''' @brief Renders View 7: Full-width stereo visualizer (Spectrum Analyzer & Oscilloscope) or demoscene background when idle.
''' @param player The active MODPlayer instance.
''' @param analyzerL Left channel AudioAnalyzer.
''' @param analyzerR Right channel AudioAnalyzer.
''' @param bg Background context for idle demoscene animation.
SUB UI_RenderVisualizer (player AS MODPlayer, analyzerL AS AudioAnalyzer, analyzerR AS AudioAnalyzer, bg AS Background)
    STATIC oscPeakEnv AS SINGLE

    IF NOT player.song.isPlaying THEN
        oscPeakEnv = 0.25!
        Background_UpdateAndDraw bg
        EXIT SUB
    END IF

    ' Top Panel: Stereo FFT Spectrum Analyzer (columns 3 to 142, rows 10 to 47)
    TUI_Panel 3, 10, 140, 38, "Stereo FFT Spectrum Analyzer (Left & Right Channels)", _TRUE

    ' Calculate 64-band FFT for Left and Right channels
    REDIM specL(0 TO 63) AS _UNSIGNED INTEGER
    REDIM specR(0 TO 63) AS _UNSIGNED INTEGER
    AudioAnalyzer_CalculateFFT analyzerL, specL(), player.synth.soundBuffer(), 0, 2, 7
    AudioAnalyzer_CalculateFFT analyzerR, specR(), player.synth.soundBuffer(), 1, 2, 7

    ' Draw 64 bars on Left half (columns 6 to 69) and 64 bars on Right half (columns 76 to 139)
    DIM b AS LONG
    FOR b = 0 TO 63
        DIM valL AS LONG: valL = _CLAMP(CLNG(_SHR(specL(b), 7)), 0, 33)
        DIM valR AS LONG: valR = _CLAMP(CLNG(_SHR(specR(b), 7)), 0, 33)

        ' Left channel vertical bar
        TUI_VUMeter 6 + b, 13, 33, valL / 33!, valL / 33!, _FALSE

        ' Right channel vertical bar
        TUI_VUMeter 76 + b, 13, 33, valR / 33!, valR / 33!, _FALSE
    NEXT b

    ' Bottom Panel: Real-time Oscilloscope (columns 3 to 142, rows 49 to 86; interior rows 50 to 85)
    TUI_Panel 3, 49, 140, 38, "Stereo Real-time Waveform Oscilloscope", _TRUE

    DIM bufFrames AS LONG: bufFrames = player.synth.soundBufferSamples \ 2
    DIM peakL AS SINGLE, rmsL AS SINGLE
    DIM peakR AS SINGLE, rmsR AS SINGLE
    TUI_WaveformMeasure player.synth.soundBuffer(), 0, bufFrames, 0, 2, peakL, rmsL
    TUI_WaveformMeasure player.synth.soundBuffer(), 0, bufFrames, 1, 2, peakR, rmsR

    ' Stereo-linked envelope keeps Left vs Right amplitude balance intact while maximizing vertical resolution
    DIM stereoPeak AS SINGLE: stereoPeak = _MAX(peakL, peakR)
    IF oscPeakEnv <= 0! THEN oscPeakEnv = 0.25!
    IF NOT player.song.isPaused THEN
        IF stereoPeak > oscPeakEnv THEN
            oscPeakEnv = stereoPeak
        ELSE
            oscPeakEnv = _MAX(0.15!, oscPeakEnv * 0.975! + stereoPeak * 0.025!)
        END IF
    END IF
    DIM oscGain AS SINGLE: oscGain = 1! / oscPeakEnv

    DIM scopeW AS LONG: scopeW = 134

    ' Plot full sound buffer untriggered across all 36 interior rows (50..85): 18 rows per channel
    __UI_RenderOscilloscopeChannel "Left Audio Channel", 6, 50, 51, scopeW, 17, player.synth.soundBuffer(), 0, bufFrames, 0, oscGain, peakL, rmsL, TUI_COLOR_LIGHT_CYAN
    __UI_RenderOscilloscopeChannel "Right Audio Channel", 6, 68, 69, scopeW, 17, player.synth.soundBuffer(), 0, bufFrames, 1, oscGain, peakR, rmsR, TUI_COLOR_LIGHT_MAGENTA
END SUB

''' @brief Renders the pop-up Help & Controls Reference modal dialog.
''' @param showHelpModal In/Out: Flag indicating if modal is visible.
SUB UI_RenderHelpModal (showHelpModal AS _BYTE)
    TUI_ModalBegin

    ' Centered on screen (144x90): x=15 (margin 14 left/right), y=25 (margin 24 top/bottom), w=116, h=41
    TUI_Panel 15, 25, 116, 41, "Help & About Reference", _TRUE

    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (98, 27), "QB64 MOD Player by Samuel Gomes"

    COLOR TUI_COLOR_LIGHT_GREEN, TUI_COLOR_BLACK
    DIM promptMsg AS STRING
    promptMsg = __UI_GLYPH_DOWN_ARROW + " Drag & Drop: Drag any module, folder, or M3U playlist file into the window to play! " + __UI_GLYPH_DOWN_ARROW
    _PRINTSTRING (27, 29), promptMsg

    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (18, 31), "View Navigation (Function Keys & Tabs):"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (20, 32), "F1 / ? Help           Help & Reference dialog"
    _PRINTSTRING (74, 32), "F5: Playlist View     Queue manager, search & M3U"
    _PRINTSTRING (20, 33), "F2: Tracker View      Pattern matrix & solo/mute"
    _PRINTSTRING (74, 33), "F6: Song Info View    Header specs, message & lyrics"
    _PRINTSTRING (20, 34), "F3: Mixer View        32-ch console & VU meters"
    _PRINTSTRING (74, 34), "F7: Visualizer View   Stereo 64-band FFT & scope"
    _PRINTSTRING (20, 35), "F4: Instruments View  Samples & synth parameters"
    _PRINTSTRING (74, 35), "Tabs 1 - 6            Click tabs to switch views"

    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (18, 37), "Playback & Transport Controls:"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (20, 38), "F8 / Space / Pad X    Play / Pause playback"
    _PRINTSTRING (74, 38), "Left / Right / DPad   Jump previous / next order"
    _PRINTSTRING (20, 39), "F9                    Previous track in playlist"
    _PRINTSTRING (74, 39), "+ / - / Pad Triggers  Master volume up / down"
    _PRINTSTRING (20, 40), "F10                   Next track in playlist"
    _PRINTSTRING (74, 40), "S / M                 Solo / Mute channel"
    _PRINTSTRING (20, 41), "F11 / L               Toggle song loop mode"
    _PRINTSTRING (74, 41), "Home / End            Top / bottom of active list"
    _PRINTSTRING (20, 42), "F12                   Quit MOD Player"
    _PRINTSTRING (74, 42), "PageUp / PageDown     Fast scroll pattern / lists"
    _PRINTSTRING (20, 43), "Esc                   Close Help / Stop / Quit"
    _PRINTSTRING (74, 43), "B                     Cycle background effect"

    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (18, 45), "Loading Files & Command Line:"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (20, 46), "File... / Folder...   Browse files or recursive folder via toolbar or Playlist (F5)"
    _PRINTSTRING (20, 47), "ModArchive Random     Click 'ModArch...' on toolbar to stream a random module online"
    _PRINTSTRING (20, 48), "Command Line (CLI)    Launch from terminal: QB64MODPlayer.exe [file/folder/URL]"

    COLOR TUI_COLOR_YELLOW, TUI_COLOR_BLACK
    _PRINTSTRING (18, 50), "Mouse, Keyboard & Controller Navigation:"
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLACK
    _PRINTSTRING (20, 51), "Tab / Shift+Tab       Cycle focus between buttons and tabs (double border shows focus)"
    _PRINTSTRING (20, 52), "Enter / Space / Pad A Activate focused button, tab stop, or select list item"
    _PRINTSTRING (20, 53), "Left Click / Drag     Click buttons/tabs, drag volume slider, seek bar, scrollbars"
    _PRINTSTRING (20, 54), "Right Click           Quick-solo channel in Tracker and Mixer views"
    _PRINTSTRING (20, 55), "Mouse Wheel           Scroll pattern rows, channels, playlist, or instruments"

    COLOR TUI_COLOR_GRAY, TUI_COLOR_BLACK
    _PRINTSTRING (25, 57), "Background Effects (8 Modes): Stars, Snakes, Fireworks, Fire, Plasma, Balls, Matrix, Fish Tank"

    IF TUI_Button(59, 60, 28, "Close Help (F1 / Esc)") THEN
        showHelpModal = _FALSE
    END IF

    ' Absorb any unhandled mouse click while modal dialog is active
    SHARED __TUI AS __TUI_Context
    IF __TUI.mouseClickedL THEN
        TUI_ConsumeClick
    END IF

    TUI_ModalEnd
END SUB
