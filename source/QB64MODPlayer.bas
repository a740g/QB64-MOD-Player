'-----------------------------------------------------------------------------------------------------------------------
' QB64 MOD Player
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$IF VERSION < 4.8.1 THEN
    $ERROR 'This requires the latest version of QB64-PE from https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest'
$END IF

$VERSIONINFO:CompanyName='Samuel Gomes'
$VERSIONINFO:FileDescription='QB64 MOD Player executable'
$VERSIONINFO:InternalName='QB64MODPlayer'
$VERSIONINFO:LegalCopyright='Copyright (c) 2026 Samuel Gomes'
$VERSIONINFO:LegalTrademarks='All trademarks are property of their respective owners'
$VERSIONINFO:OriginalFilename='QB64MODPlayer.exe'
$VERSIONINFO:ProductName='QB64 MOD Player'
$VERSIONINFO:Web='https://github.com/a740g'
$VERSIONINFO:Comments='https://github.com/a740g'
$VERSIONINFO:FILEVERSION#=3,0,0,0
$VERSIONINFO:PRODUCTVERSION#=3,0,0,0
$EXEICON:'./QB64MODPlayer.ico'

_DEFINE A-Z AS LONG
OPTION _EXPLICIT
OPTION BASE 1
'$STATIC

$RESIZE:SMOOTH

$COLOR:0

'$INCLUDE:'Asc.bi'
'$INCLUDE:'String.bi'
'$INCLUDE:'Math.bi'
'$INCLUDE:'Pathname.bi'
'$INCLUDE:'File.bi'
'$INCLUDE:'Vector2f.bi'
'$INCLUDE:'Bounds2f.bi'
'$INCLUDE:'Vector3f.bi'
'$INCLUDE:'Background.bi'
'$INCLUDE:'AudioAnalyzer.bi'
'$INCLUDE:'MODPlayer.bm'
'$INCLUDE:'Input.bi'
'$INCLUDE:'TUI.bi'
'$INCLUDE:'Playlist.bi'
'$INCLUDE:'UI_Views.bi'

CONST APP_NAME = "QB64 MOD Player"
CONST APP_FRAME_RATE& = 60&
CONST APP_VOLUME_STEP! = 0.02!
CONST APP_TRACKER_FILE_PATTERNS = "*.mod|*.MOD|*.Mod|*.mtm|*.MTM|*.Mtm|*.s3m|*.S3M|*.S3m|*.far|*.FAR|*.Far|*.stm|*.STM|*.Stm|*.669|*.rad|*.RAD|*.Rad|*.ult|*.ULT|*.Ult|*.mdl|*.MDL|*.Mdl|*.amf|*.AMF|*.Amf|*.stk|*.STK|*.Stk|*.m15|*.M15"

' Global state variables
DIM GlobalPlaylist AS Playlist
DIM CurrentView AS INTEGER
DIM ResumeView AS INTEGER
DIM TrackerChanOffset AS LONG
DIM MixerChanOffset AS LONG
DIM SelectedInstrument AS LONG
DIM InstrumentScrollOffset AS LONG
DIM SelectedPlaylistItem AS LONG
DIM PlaylistScrollOffset AS LONG
DIM CommentScrollOffset AS LONG
DIM ShowHelpModal AS _BYTE
DIM QuitRequested AS _BYTE
DIM Bg AS Background
DIM Player AS MODPlayer
DIM AnalyzerL AS AudioAnalyzer, AnalyzerR AS AudioAnalyzer

''' @brief Derives a sanitized local filename from a Mod Archive URL.
''' @param url Download URL string.
''' @return Sanitized filename string.
FUNCTION App_GetSaveFileName$ (url AS STRING)
    DIM saveFileName AS STRING: saveFileName = Pathname_GetFileName(url)
    App_GetSaveFileName = Pathname_Sanitize(MID$(saveFileName, INSTR(saveFileName, "=") + 1))
END FUNCTION

''' @brief Scrapes modarchive.org for a random module download URL.
''' @return Direct module download URL string.
FUNCTION ModArchive_GetRandomFileName$
    DIM buffer AS STRING: buffer = File_LoadFromURL("https://modarchive.org/index.php?request=view_random")
    DIM bufPos AS LONG: bufPos = INSTR(buffer, "https://api.modarchive.org/downloads.php?moduleid=")

    IF bufPos > 0 THEN
        ModArchive_GetRandomFileName = MID$(buffer, bufPos, INSTR(bufPos, buffer, _CHR_QUOTE) - bufPos)
    END IF
END FUNCTION

''' @brief Attempts to load and start playback of a single playlist track without stopping or alerting on failure.
''' @param trackIdx 1-based index in GlobalPlaylist.
''' @return _TRUE if the track loaded and started playing, _FALSE otherwise.
FUNCTION App_LoadAndPlayTrack%% (trackIdx AS LONG)
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER
    SHARED TrackerChanOffset AS LONG
    SHARED MixerChanOffset AS LONG
    SHARED SelectedInstrument AS LONG
    SHARED InstrumentScrollOffset AS LONG
    SHARED CommentScrollOffset AS LONG

    IF trackIdx < 1 _ORELSE trackIdx > GlobalPlaylist.count THEN EXIT FUNCTION

    GlobalPlaylist.currentIndex = trackIdx
    DIM filePath AS STRING: filePath = GlobalPlaylist.entries(trackIdx).filePath

    UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView
    IF Player.song.isPlaying THEN MODPlayer_Stop Player

    DIM success AS _BYTE
    IF _FILEEXISTS(filePath) THEN
        success = MODPlayer_LoadFromDisk(Player, filePath)
    ELSE
        DIM buffer AS STRING: buffer = File_Load(filePath)
        success = MODPlayer_LoadFromMemory(Player, buffer)
    END IF

    IF success THEN
        MODPlayer_Play Player
        Player.song.isLooping = (GlobalPlaylist.repeatMode = PLAYLIST_REPEAT_ONE)

        TrackerChanOffset = 0
        MixerChanOffset = 0
        SelectedInstrument = 1
        InstrumentScrollOffset = 1
        CommentScrollOffset = 1
        UI_ApplyPlaybackView _TRUE, CurrentView, ResumeView

        DIM winTitle AS STRING
        IF LEN(Pathname_GetDriveOrScheme(filePath)) > 2 THEN
            winTitle = App_GetSaveFileName(filePath) + " - " + APP_NAME
        ELSE
            winTitle = Pathname_GetFileName(filePath) + " - " + APP_NAME
        END IF
        _TITLE winTitle
        App_LoadAndPlayTrack = _TRUE
    END IF
END FUNCTION

''' @brief Attempts to load and play a track, skipping forward past unloadable entries.
''' @param trackIdx 1-based starting index in GlobalPlaylist.
SUB App_PlayTrack (trackIdx AS LONG)
    SHARED GlobalPlaylist AS Playlist

    IF trackIdx < 1 _ORELSE trackIdx > GlobalPlaylist.count THEN EXIT SUB

    DIM curIdx AS LONG: curIdx = trackIdx
    DIM attempts AS LONG
    DIM lastFailedPath AS STRING

    DO
        IF App_LoadAndPlayTrack(curIdx) THEN EXIT SUB

        attempts = attempts + 1
        lastFailedPath = GlobalPlaylist.entries(curIdx).filePath
        IF attempts >= GlobalPlaylist.count _ORELSE GlobalPlaylist.repeatMode = PLAYLIST_REPEAT_ONE THEN EXIT DO

        DIM nextIdx AS LONG: nextIdx = Playlist_GetNext(GlobalPlaylist)
        IF nextIdx < 1 _ORELSE nextIdx = curIdx THEN EXIT DO
        curIdx = nextIdx
    LOOP

    App_StopPlayback
    IF attempts = 1 THEN
        _MESSAGEBOX APP_NAME, "Failed to load music module: " + lastFailedPath, "error"
    ELSE
        _MESSAGEBOX APP_NAME, "Failed to load " + _TOSTR$(attempts) + " music module(s). Last failed: " + lastFailedPath, "error"
    END IF
END SUB

''' @brief Advances to next track in the playlist.
SUB App_PlayNextTrack
    SHARED GlobalPlaylist AS Playlist

    DIM nextIdx AS LONG: nextIdx = Playlist_GetNext(GlobalPlaylist)
    IF nextIdx > 0 THEN
        App_PlayTrack nextIdx
    ELSE
        App_StopPlayback
    END IF
END SUB

''' @brief Retreats to previous track in the playlist, skipping backward past unloadable entries.
SUB App_PlayPrevTrack
    SHARED GlobalPlaylist AS Playlist

    DIM prevIdx AS LONG: prevIdx = Playlist_GetPrevious(GlobalPlaylist)
    IF prevIdx < 1 THEN EXIT SUB

    DIM curIdx AS LONG: curIdx = prevIdx
    DIM attempts AS LONG
    DIM lastFailedPath AS STRING

    DO
        IF App_LoadAndPlayTrack(curIdx) THEN EXIT SUB

        attempts = attempts + 1
        lastFailedPath = GlobalPlaylist.entries(curIdx).filePath
        IF attempts >= GlobalPlaylist.count _ORELSE GlobalPlaylist.repeatMode = PLAYLIST_REPEAT_ONE THEN EXIT DO

        prevIdx = Playlist_GetPrevious(GlobalPlaylist)
        IF prevIdx < 1 _ORELSE prevIdx = curIdx THEN EXIT DO
        curIdx = prevIdx
    LOOP

    App_StopPlayback
    IF attempts = 1 THEN
        _MESSAGEBOX APP_NAME, "Failed to load music module: " + lastFailedPath, "error"
    ELSE
        _MESSAGEBOX APP_NAME, "Failed to load " + _TOSTR$(attempts) + " music module(s). Last failed: " + lastFailedPath, "error"
    END IF
END SUB

''' @brief Stops playback and resets title.
SUB App_StopPlayback
    SHARED Player AS MODPlayer
    SHARED Bg AS Background
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER

    UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView
    IF Player.song.isPlaying THEN MODPlayer_Stop Player
    Background_SetRandomMode Bg
    UI_ApplyPlaybackView _FALSE, CurrentView, ResumeView
    _TITLE APP_NAME + _CHR_SPACE + _OS$
END SUB

''' @brief Handles F1-F12 hotkey events and status bar mouse clicks.
''' @param k Key index: 1-10 (F1-F10), 30 (F11), 31 (F12).
''' @brief Cycles playlist repeat mode (None -> All -> Song -> None).
SUB App_CycleRepeatMode
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer

    DIM nextRep AS _BYTE
    SELECT CASE GlobalPlaylist.repeatMode
        CASE PLAYLIST_REPEAT_NONE: nextRep = PLAYLIST_REPEAT_ALL
        CASE PLAYLIST_REPEAT_ALL: nextRep = PLAYLIST_REPEAT_ONE
        CASE PLAYLIST_REPEAT_ONE: nextRep = PLAYLIST_REPEAT_NONE
    END SELECT
    Playlist_SetRepeatMode GlobalPlaylist, nextRep
    Player.song.isLooping = (nextRep = PLAYLIST_REPEAT_ONE)
END SUB

SUB App_HandleFKey (k AS INTEGER)
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER
    SHARED ShowHelpModal AS _BYTE
    SHARED Player AS MODPlayer
    SHARED GlobalPlaylist AS Playlist
    SHARED QuitRequested AS _BYTE

    IF ShowHelpModal THEN
        IF k = 1 THEN ShowHelpModal = _FALSE
        EXIT SUB
    END IF

    SELECT CASE k
        CASE 1 ' F1: Help
            ShowHelpModal = NOT ShowHelpModal

        CASE 2 ' F2: Tracker
            IF Player.song.isPlaying THEN CurrentView = UI_VIEW_MODE_TRACKER

        CASE 3 ' F3: Mixer
            IF Player.song.isPlaying THEN CurrentView = UI_VIEW_MODE_MIXER

        CASE 4 ' F4: Instruments
            IF Player.song.isPlaying THEN CurrentView = UI_VIEW_MODE_INSTRUMENTS

        CASE 5 ' F5: Playlist
            CurrentView = UI_VIEW_MODE_PLAYLIST

        CASE 6 ' F6: Song Info
            IF Player.song.isPlaying THEN CurrentView = UI_VIEW_MODE_SONGINFO

        CASE 7 ' F7: Visualizer
            CurrentView = UI_VIEW_MODE_VISUALIZER

        CASE 8 ' F8: Play / Pause
            IF Player.song.isPlaying THEN
                Player.song.isPaused = NOT Player.song.isPaused
            ELSEIF GlobalPlaylist.count > 0 THEN
                DIM pIdx AS LONG: pIdx = GlobalPlaylist.currentIndex
                IF pIdx < 1 THEN pIdx = 1
                App_PlayTrack pIdx
            END IF

        CASE 9 ' F9: Prev Track
            App_PlayPrevTrack

        CASE 10 ' F10: Next Track
            App_PlayNextTrack

        CASE 30 ' F11: Loop Mode
            App_CycleRepeatMode

        CASE 31 ' F12: Quit
            QuitRequested = _TRUE
    END SELECT

    IF k >= 2 _ANDALSO k <= 7 THEN
        UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView
    END IF
END SUB

''' @brief Recursively scans a directory for supported tracker files and adds them to the playlist.
''' @param folderPath Path to folder.
SUB App_AddFolderToPlaylist (folderPath AS STRING)
    SHARED GlobalPlaylist AS Playlist
    IF NOT _DIREXISTS(folderPath) THEN EXIT SUB

    REDIM matchedFiles(0 TO 0) AS STRING
    DIM count AS _UNSIGNED LONG
    count = Pathname_BuildFileList(folderPath, APP_TRACKER_FILE_PATTERNS, matchedFiles())

    IF count > 0 THEN
        DIM i AS _UNSIGNED LONG
        FOR i = 0 TO count - 1
            Playlist_Add GlobalPlaylist, matchedFiles(i)
        NEXT i
    END IF
END SUB

''' @brief Displays native file open dialog and queues or replaces/plays selected files.
''' @param clearAndPlay If _TRUE, clears playlist and immediately plays track 1; if _FALSE, appends to playlist.
SUB App_OpenFileDialog (clearAndPlay AS _BYTE)
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer
    SHARED SelectedPlaylistItem AS LONG
    SHARED PlaylistScrollOffset AS LONG

    DIM ofdList AS STRING
    ofdList = _OPENFILEDIALOG$(APP_NAME, , APP_TRACKER_FILE_PATTERNS, "Music Tracker Files", _TRUE)
    IF LEN(ofdList) = 0 THEN EXIT SUB

    REDIM fileNames(0 TO 0) AS STRING
    DIM j AS LONG: j = String_Tokenize(ofdList, "|", _STR_LF, _FALSE, fileNames())
    IF j <= 0 THEN EXIT SUB

    DIM validCount AS LONG
    DIM i AS LONG
    FOR i = 0 TO j - 1
        IF LEN(fileNames(i)) > 0 THEN validCount = validCount + 1
    NEXT i
    IF validCount = 0 THEN EXIT SUB

    IF clearAndPlay THEN
        Playlist_Clear GlobalPlaylist
        SelectedPlaylistItem = 1
        PlaylistScrollOffset = 1
    END IF

    DIM firstAdded AS LONG: firstAdded = GlobalPlaylist.count + 1
    FOR i = 0 TO j - 1
        IF LEN(fileNames(i)) > 0 THEN
            Playlist_Add GlobalPlaylist, fileNames(i)
        END IF
    NEXT i

    IF clearAndPlay THEN
        IF GlobalPlaylist.count > 0 THEN
            App_PlayTrack 1
        END IF
    ELSE
        IF NOT Player.song.isPlaying _ANDALSO firstAdded <= GlobalPlaylist.count THEN
            App_PlayTrack firstAdded
        END IF
    END IF
END SUB

''' @brief Displays native folder selection dialog and queues or replaces/plays music files.
''' @param clearAndPlay If _TRUE, clears playlist and immediately plays track 1; if _FALSE, appends to playlist.
SUB App_OpenFolderDialog (clearAndPlay AS _BYTE)
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer
    SHARED SelectedPlaylistItem AS LONG
    SHARED PlaylistScrollOffset AS LONG

    DIM folderPath AS STRING
    folderPath = _SELECTFOLDERDIALOG$("Select folder containing module music:")
    IF LEN(folderPath) = 0 THEN EXIT SUB
    IF NOT _DIREXISTS(folderPath) THEN EXIT SUB

    REDIM matchedFiles(0 TO 0) AS STRING
    DIM count AS _UNSIGNED LONG
    count = Pathname_BuildFileList(folderPath, APP_TRACKER_FILE_PATTERNS, matchedFiles())
    IF count = 0 THEN EXIT SUB

    IF clearAndPlay THEN
        Playlist_Clear GlobalPlaylist
        SelectedPlaylistItem = 1
        PlaylistScrollOffset = 1
    END IF

    DIM firstAdded AS LONG: firstAdded = GlobalPlaylist.count + 1
    DIM fi AS _UNSIGNED LONG
    FOR fi = 0 TO count - 1
        Playlist_Add GlobalPlaylist, matchedFiles(fi)
    NEXT fi

    IF clearAndPlay THEN
        IF GlobalPlaylist.count > 0 THEN
            App_PlayTrack 1
        END IF
    ELSE
        IF NOT Player.song.isPlaying _ANDALSO firstAdded <= GlobalPlaylist.count THEN
            App_PlayTrack firstAdded
        END IF
    END IF
END SUB

''' @brief Fetches and streams a random tune from modarchive.org.
SUB App_PlayModArchiveRandom
    SHARED GlobalPlaylist AS Playlist
    _TITLE "Contacting ModArchive for random module..."
    DIM url AS STRING: url = ModArchive_GetRandomFileName$
    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(url))

    IF ext = ".mod" _ORELSE ext = ".mtm" _ORELSE ext = ".s3m" _ORELSE ext = ".far" _ORELSE ext = ".stm" _ORELSE ext = ".669" _ORELSE ext = ".rad" _ORELSE ext = ".ult" _ORELSE ext = ".mdl" _ORELSE ext = ".amf" _ORELSE ext = ".stk" _ORELSE ext = ".m15" THEN
        Playlist_Add GlobalPlaylist, url
        App_PlayTrack GlobalPlaylist.count
    ELSE
        _MESSAGEBOX APP_NAME, "Failed to retrieve module from ModArchive.", "warning"
        _TITLE APP_NAME + _CHR_SPACE + _OS$
    END IF
END SUB

''' @brief Processes files dropped onto the window via drag & drop.
SUB App_ProcessDroppedFiles
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer

    IF _TOTALDROPPEDFILES <= 0 THEN EXIT SUB

    REDIM dropFiles(1 TO _TOTALDROPPEDFILES) AS STRING
    DIM count AS LONG: count = _TOTALDROPPEDFILES
    DIM i AS LONG
    FOR i = 1 TO count
        dropFiles(i) = _DROPPEDFILE$(i)
    NEXT i
    _FINISHDROP

    DIM firstAdded AS LONG: firstAdded = GlobalPlaylist.count + 1
    FOR i = 1 TO count
        IF _DIREXISTS(dropFiles(i)) THEN
            App_AddFolderToPlaylist dropFiles(i)
        ELSE
            Playlist_Add GlobalPlaylist, dropFiles(i)
        END IF
    NEXT i

    IF firstAdded <= GlobalPlaylist.count THEN
        App_PlayTrack firstAdded
    END IF
END SUB

''' @brief Steps a 0-based channel page offset forward or backward clamped to module channels.
''' @param offset In/Out: 0-based channel viewport offset.
''' @param pageSize Visible channel count per page.
''' @param stepDir Negative to scroll left/earlier, positive to scroll right/later.
SUB App_ScrollChannelPage (offset AS LONG, pageSize AS LONG, stepDir AS LONG)
    SHARED Player AS MODPlayer
    IF Player.song.channels <= pageSize THEN
        offset = 0
        EXIT SUB
    END IF
    IF stepDir < 0 THEN
        offset = _MAX(0, offset - pageSize)
    ELSEIF stepDir > 0 THEN
        offset = _MIN(((Player.song.channels - 1) \ pageSize) * pageSize, offset + pageSize)
    END IF
END SUB

''' @brief Processes initial command-line arguments.
SUB App_ProcessCommandLine
    SHARED GlobalPlaylist AS Playlist
    IF _COMMANDCOUNT > 0 THEN
        IF COMMAND$(1) = "/?" _ORELSE COMMAND$(1) = "-?" THEN
            _MESSAGEBOX APP_NAME, APP_NAME + _STR_LF + "Syntax: " + Pathname_GetFileName(COMMAND$(0)) + " [file1.mod file2.s3m ...]" + _STR_LF + "    /?: Shows this message" + _STR_LF + _STR_LF + "Copyright (c) 2026, Samuel Gomes" + _STR_LF + "https://github.com/a740g/", "info"
            SYSTEM
        END IF

        DIM i AS LONG
        FOR i = 1 TO _COMMANDCOUNT
            Playlist_Add GlobalPlaylist, COMMAND$(i)
        NEXT i

        IF GlobalPlaylist.count > 0 THEN
            App_PlayTrack 1
        END IF
    END IF
END SUB

''' @brief Initializes application state, UI, and event handlers.
SUB App_Initialize
    SHARED GlobalPlaylist AS Playlist
    SHARED Bg AS Background
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER
    SHARED TrackerChanOffset AS LONG
    SHARED MixerChanOffset AS LONG
    SHARED SelectedInstrument AS LONG
    SHARED InstrumentScrollOffset AS LONG
    SHARED SelectedPlaylistItem AS LONG
    SHARED PlaylistScrollOffset AS LONG
    SHARED CommentScrollOffset AS LONG
    SHARED ShowHelpModal AS _BYTE
    SHARED QuitRequested AS _BYTE

    WIDTH UI_SCREEN_WIDTH, UI_SCREEN_HEIGHT
    _CONTROLCHR OFF
    _FONT 8
    _BLINK OFF
    LOCATE , , _FALSE
    CLS

    _TITLE APP_NAME + _CHR_SPACE + _OS$
    CHDIR _STARTDIR$
    _ACCEPTFILEDROP
    _ALLOWFULLSCREEN _SQUAREPIXELS , _SMOOTH
    RANDOMIZE TIMER

    Playlist_Initialize GlobalPlaylist
    DIM bgViewport AS Bounds2f
    Bounds2f_Initialize 2, 9, UI_SCREEN_WIDTH - 1, UI_SCREEN_HEIGHT - 3, bgViewport
    Background_InitializeEx Bg, bgViewport
    CurrentView = UI_VIEW_MODE_VISUALIZER
    ResumeView = UI_VIEW_MODE_TRACKER
    TrackerChanOffset = 0
    MixerChanOffset = 0
    SelectedInstrument = 1
    InstrumentScrollOffset = 1
    SelectedPlaylistItem = 1
    PlaylistScrollOffset = 1
    CommentScrollOffset = 1
    ShowHelpModal = _FALSE
    QuitRequested = _FALSE

    ' Initialize retro softkeys on row 90 and event trapping
    KEY 1, " HELP"
    KEY 2, " TRACKER"
    KEY 3, " MIXER"
    KEY 4, " INSTRS"
    KEY 5, " PLAYLIST"
    KEY 6, " INFO"
    KEY 7, " VIS"
    KEY 8, " PLAY"
    KEY 9, " PREV"
    KEY 10, " NEXT"
    KEY 30, " LP:NONE"
    KEY 31, " QUIT"
    KEY ON

    ON KEY(1) App_HandleFKey 1
    ON KEY(2) App_HandleFKey 2
    ON KEY(3) App_HandleFKey 3
    ON KEY(4) App_HandleFKey 4
    ON KEY(5) App_HandleFKey 5
    ON KEY(6) App_HandleFKey 6
    ON KEY(7) App_HandleFKey 7
    ON KEY(8) App_HandleFKey 8
    ON KEY(9) App_HandleFKey 9
    ON KEY(10) App_HandleFKey 10
    ON KEY(30) App_HandleFKey 30
    ON KEY(31) App_HandleFKey 31

    KEY(1) ON
    KEY(2) ON
    KEY(3) ON
    KEY(4) ON
    KEY(5) ON
    KEY(6) ON
    KEY(7) ON
    KEY(8) ON
    KEY(9) ON
    KEY(10) ON
    KEY(30) ON
    KEY(31) ON
END SUB

'-----------------------------------------------------------------------------------------------------------------------
' APPLICATION INITIALIZATION & MAIN LOOP
'-----------------------------------------------------------------------------------------------------------------------

App_Initialize
App_ProcessCommandLine

DIM lastPlayKeyText AS STRING: lastPlayKeyText = " PLAY"
DIM lastLoopKeyText AS STRING: lastLoopKeyText = " LP:NONE"

DO
    ' Audio synthesis & playback update
    IF Player.song.isPlaying THEN
        MODPlayer_Update Player, SOFTSYNTH_SOUND_BUFFER_TIME_DEFAULT

        ' Auto-advance when song finishes
        IF NOT MODPlayer_IsPlaying(Player) THEN
            App_PlayNextTrack
        END IF
    END IF

    ' Input polling
    Input_Update

    IF Input_WindowShouldClose _ORELSE QuitRequested THEN EXIT DO
    IF _TOTALDROPPEDFILES > 0 _ANDALSO NOT ShowHelpModal THEN App_ProcessDroppedFiles

    ' Clear framebuffer
    CLS , Black

    ' Dynamic softkey label updates
    DIM curPlayKeyText AS STRING
    IF Player.song.isPlaying _ANDALSO NOT Player.song.isPaused THEN
        curPlayKeyText = " PAUSE"
    ELSE
        curPlayKeyText = " PLAY"
    END IF
    IF curPlayKeyText <> lastPlayKeyText THEN
        KEY 8, curPlayKeyText
        lastPlayKeyText = curPlayKeyText
    END IF

    Player.song.isLooping = (GlobalPlaylist.repeatMode = PLAYLIST_REPEAT_ONE)

    DIM curLoopKeyText AS STRING
    SELECT CASE GlobalPlaylist.repeatMode
        CASE PLAYLIST_REPEAT_NONE: curLoopKeyText = " LP:NONE"
        CASE PLAYLIST_REPEAT_ALL: curLoopKeyText = " LP:ALL "
        CASE PLAYLIST_REPEAT_ONE: curLoopKeyText = " LP:SONG"
    END SELECT
    IF curLoopKeyText <> lastLoopKeyText THEN
        KEY 30, curLoopKeyText
        lastLoopKeyText = curLoopKeyText
    END IF

    ' Begin TUI frame
    TUI_Begin

    IF ShowHelpModal THEN
        TUI_SetModalState _TRUE, 15, 25, 116, 41
    ELSE
        TUI_SetModalState _FALSE, 0, 0, 0, 0
    END IF

    DIM topAction AS _BYTE
    topAction = UI_DrawHeader(Player, GlobalPlaylist, CurrentView, ShowHelpModal)
    UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView

    SELECT CASE CurrentView
        CASE UI_VIEW_MODE_TRACKER
            UI_RenderTracker Player, TrackerChanOffset

        CASE UI_VIEW_MODE_MIXER
            UI_RenderMixer Player, MixerChanOffset

        CASE UI_VIEW_MODE_INSTRUMENTS
            UI_RenderInstruments Player, SelectedInstrument, InstrumentScrollOffset

        CASE UI_VIEW_MODE_PLAYLIST
            DIM plAction AS _BYTE: plAction = UI_RenderPlaylist(GlobalPlaylist, SelectedPlaylistItem, PlaylistScrollOffset)
            IF NOT ShowHelpModal THEN
                IF plAction = UI_ACTION_ADD_FILE THEN App_OpenFileDialog _FALSE
                IF plAction = UI_ACTION_ADD_FOLDER THEN App_OpenFolderDialog _FALSE
                IF plAction = UI_ACTION_PLAY_INDEX THEN App_PlayTrack SelectedPlaylistItem
            END IF

        CASE UI_VIEW_MODE_SONGINFO
            UI_RenderSongInfo Player, CommentScrollOffset

        CASE UI_VIEW_MODE_VISUALIZER
            UI_RenderVisualizer Player, AnalyzerL, AnalyzerR, Bg
    END SELECT

    DIM footerKey AS INTEGER: footerKey = UI_DrawFooter(Player)
    IF footerKey > 0 _ANDALSO NOT ShowHelpModal THEN App_HandleFKey footerKey

    IF ShowHelpModal THEN
        UI_RenderHelpModal ShowHelpModal
    END IF

    TUI_End

    ' Process transport actions triggered from header
    IF NOT ShowHelpModal THEN
        SELECT CASE topAction
            CASE UI_ACTION_QUIT: EXIT DO
            CASE UI_ACTION_OPEN_FILE: App_OpenFileDialog _TRUE
            CASE UI_ACTION_OPEN_FOLDER: App_OpenFolderDialog _TRUE
            CASE UI_ACTION_MODARCHIVE: App_PlayModArchiveRandom
            CASE UI_ACTION_PREV_TRACK: App_PlayPrevTrack
            CASE UI_ACTION_NEXT_TRACK: App_PlayNextTrack
            CASE UI_ACTION_STOP: App_StopPlayback
            CASE UI_ACTION_PLAY_INDEX
                IF GlobalPlaylist.currentIndex >= 1 _ANDALSO GlobalPlaylist.currentIndex <= GlobalPlaylist.count THEN
                    App_PlayTrack GlobalPlaylist.currentIndex
                END IF
        END SELECT
    END IF

    ' Mouse wheel handling based on active view
    DIM mWheel AS SINGLE: mWheel = Input_GetMouseScrollWheelValue
    IF mWheel <> 0! _ANDALSO NOT ShowHelpModal THEN
        SELECT CASE CurrentView
            CASE UI_VIEW_MODE_TRACKER
                App_ScrollChannelPage TrackerChanOffset, UI_TRACKER_VISIBLE_CHANNELS, _IIF(mWheel > 0!, -1, 1)
            CASE UI_VIEW_MODE_MIXER
                App_ScrollChannelPage MixerChanOffset, UI_MIXER_VISIBLE_CHANNELS, _IIF(mWheel > 0!, -1, 1)
            CASE UI_VIEW_MODE_INSTRUMENTS
                InstrumentScrollOffset = _CLAMP(InstrumentScrollOffset - CLNG(mWheel * 3!), 1, _MAX(1, Player.song.instruments))
            CASE UI_VIEW_MODE_SONGINFO
                CommentScrollOffset = _MAX(1, CommentScrollOffset - CLNG(mWheel * 3!))
        END SELECT
    END IF

    ' Gamepad navigation
    IF NOT ShowHelpModal THEN
        IF Input_GetGamepadButtonPressed(GAMEPAD_BUTTON_X, 1) THEN
            IF Player.song.isPlaying THEN Player.song.isPaused = NOT Player.song.isPaused
        END IF

        IF Input_IsGamepadButtonDown(GAMEPAD_BUTTON_RT, 1) THEN
            SoftSynth_SetMasterVolume Player.synth, _CLAMP(SoftSynth_GetMasterVolume(Player.synth) + APP_VOLUME_STEP, 0!, SOFTSYNTH_MASTER_VOLUME_MAX)
        END IF

        IF Input_IsGamepadButtonDown(GAMEPAD_BUTTON_LT, 1) THEN
            SoftSynth_SetMasterVolume Player.synth, _CLAMP(SoftSynth_GetMasterVolume(Player.synth) - APP_VOLUME_STEP, 0!, SOFTSYNTH_MASTER_VOLUME_MAX)
        END IF
    END IF

    ' Keyboard navigation & shortcuts
    DIM k AS LONG: k = Input_PeekKeyboardKey
    SELECT CASE k
        CASE _KEY_ESC
            Input_ConsumeKeyboardKey
            IF ShowHelpModal THEN
                ShowHelpModal = _FALSE
            ELSEIF Player.song.isPlaying THEN
                App_StopPlayback
            ELSE
                EXIT DO
            END IF

        CASE ELSE
            IF NOT ShowHelpModal THEN
                SELECT CASE k
                    CASE _KEY_LEFT
                        Input_ConsumeKeyboardKey
                        IF Player.song.isPlaying THEN
                            MODPlayer_GoToPreviousPosition Player
                        END IF

                    CASE _KEY_RIGHT
                        Input_ConsumeKeyboardKey
                        IF Player.song.isPlaying THEN
                            MODPlayer_GoToNextPosition Player
                        END IF

                    CASE KEY_SPACE
                        Input_ConsumeKeyboardKey
                        IF Player.song.isPlaying THEN
                            Player.song.isPaused = NOT Player.song.isPaused
                        END IF

                    CASE KEY_PLUS, KEY_EQUAL
                        Input_ConsumeKeyboardKey
                        SoftSynth_SetMasterVolume Player.synth, _CLAMP(SoftSynth_GetMasterVolume(Player.synth) + APP_VOLUME_STEP, 0!, SOFTSYNTH_MASTER_VOLUME_MAX)

                    CASE KEY_MINUS, KEY_UNDERSCORE
                        Input_ConsumeKeyboardKey
                        SoftSynth_SetMasterVolume Player.synth, _CLAMP(SoftSynth_GetMasterVolume(Player.synth) - APP_VOLUME_STEP, 0!, SOFTSYNTH_MASTER_VOLUME_MAX)

                    CASE KEY_UPPER_L, KEY_LOWER_L
                        Input_ConsumeKeyboardKey
                        App_CycleRepeatMode

                    CASE KEY_UPPER_B, KEY_LOWER_B
                        Input_ConsumeKeyboardKey
                        IF NOT Player.song.isPlaying THEN
                            Background_CycleMode Bg
                            CurrentView = UI_VIEW_MODE_VISUALIZER
                        END IF

                    CASE _KEY_PAGEUP
                        Input_ConsumeKeyboardKey
                        IF CurrentView = UI_VIEW_MODE_TRACKER THEN
                            App_ScrollChannelPage TrackerChanOffset, UI_TRACKER_VISIBLE_CHANNELS, -1
                        ELSEIF CurrentView = UI_VIEW_MODE_MIXER THEN
                            App_ScrollChannelPage MixerChanOffset, UI_MIXER_VISIBLE_CHANNELS, -1
                        ELSEIF CurrentView = UI_VIEW_MODE_INSTRUMENTS THEN
                            InstrumentScrollOffset = _MAX(1, InstrumentScrollOffset - 10)
                        ELSEIF CurrentView = UI_VIEW_MODE_SONGINFO THEN
                            CommentScrollOffset = _MAX(1, CommentScrollOffset - 10)
                        END IF

                    CASE _KEY_PAGEDOWN
                        Input_ConsumeKeyboardKey
                        IF CurrentView = UI_VIEW_MODE_TRACKER THEN
                            App_ScrollChannelPage TrackerChanOffset, UI_TRACKER_VISIBLE_CHANNELS, 1
                        ELSEIF CurrentView = UI_VIEW_MODE_MIXER THEN
                            App_ScrollChannelPage MixerChanOffset, UI_MIXER_VISIBLE_CHANNELS, 1
                        ELSEIF CurrentView = UI_VIEW_MODE_INSTRUMENTS THEN
                            InstrumentScrollOffset = _MIN(_MAX(1, Player.song.instruments), InstrumentScrollOffset + 10)
                        ELSEIF CurrentView = UI_VIEW_MODE_SONGINFO THEN
                            CommentScrollOffset = _MAX(1, CommentScrollOffset + 10)
                        END IF

                END SELECT
            END IF
    END SELECT

    COLOR White, Black ' This is needed so that the softkey labels are drawn in white on black and do not inherit the last color set by the view renderers
    _DISPLAY
    _LIMIT APP_FRAME_RATE
LOOP

SYSTEM
