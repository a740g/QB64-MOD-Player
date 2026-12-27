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
$VERSIONINFO:FILEVERSION#=3,8,4,0
$VERSIONINFO:PRODUCTVERSION#=3,8,4,0
$EXEICON:'./QB64MODPlayer.ico'

_DEFINE A-Z AS LONG
OPTION _EXPLICIT
OPTION BASE 1
'$STATIC

$RESIZE:SMOOTH

$COLOR:0

'$INCLUDE:'audio/AudioAnalyzer.bm'
'$INCLUDE:'audio/AudioConv.bm'
'$INCLUDE:'audio/MODPlayer.bm'
'$INCLUDE:'audio/Opal.bm'
'$INCLUDE:'audio/SoftSynth.bm'
'$INCLUDE:'common/Asc.bm'
'$INCLUDE:'common/Bounds2f.bm'
'$INCLUDE:'common/File.bm'
'$INCLUDE:'common/Math.bm'
'$INCLUDE:'common/Pathname.bm'
'$INCLUDE:'common/String.bm'
'$INCLUDE:'common/StringFile.bm'
'$INCLUDE:'common/Time.bm'
'$INCLUDE:'common/Vector2f.bm'
'$INCLUDE:'common/Vector3f.bm'
'$INCLUDE:'loaders/AMDLoader.bm'
'$INCLUDE:'loaders/AMFLoader.bm'
'$INCLUDE:'loaders/C669Loader.bm'
'$INCLUDE:'loaders/DSMLoader.bm'
'$INCLUDE:'loaders/FARLoader.bm'
'$INCLUDE:'loaders/GDMLoader.bm'
'$INCLUDE:'loaders/HSCLoader.bm'
'$INCLUDE:'loaders/MDLLoader.bm'
'$INCLUDE:'loaders/MODLoader.bm'
'$INCLUDE:'loaders/MTMLoader.bm'
'$INCLUDE:'loaders/OKTLoader.bm'
'$INCLUDE:'loaders/PSMLoader.bm'
'$INCLUDE:'loaders/PTMLoader.bm'
'$INCLUDE:'loaders/RADLoader.bm'
'$INCLUDE:'loaders/S3MLoader.bm'
'$INCLUDE:'loaders/SA2Loader.bm'
'$INCLUDE:'loaders/SFXLoader.bm'
'$INCLUDE:'loaders/ST26Loader.bm'
'$INCLUDE:'loaders/STMLoader.bm'
'$INCLUDE:'loaders/STXLoader.bm'
'$INCLUDE:'loaders/ULTLoader.bm'
'$INCLUDE:'online/ModArchive.bm'
'$INCLUDE:'online/ModLand.bm'
'$INCLUDE:'online/Online.bm'
'$INCLUDE:'ui/Background.bm'
'$INCLUDE:'ui/Input.bm'
'$INCLUDE:'ui/Playlist.bm'
'$INCLUDE:'ui/TUI.bm'
'$INCLUDE:'ui/UI_Views.bm'

CONST APP_NAME = "QB64 MOD Player"
CONST APP_FRAME_RATE& = 60&
CONST APP_TRACKER_FILE_PATTERNS = "*.mod|*.MOD|*.Mod|*.mtm|*.MTM|*.Mtm|*.s3m|*.S3M|*.S3m|*.far|*.FAR|*.Far|*.stm|*.STM|*.Stm|*.669|*.rad|*.RAD|*.Rad|*.ult|*.ULT|*.Ult|*.mdl|*.MDL|*.Mdl|*.amf|*.AMF|*.Amf|*.stk|*.STK|*.Stk|*.m15|*.M15|*.stx|*.STX|*.Stx|*.okt|*.OKT|*.Okt|*.okta|*.OKTA|*.Okta|*.dsm|*.DSM|*.Dsm|*.ptm|*.PTM|*.Ptm|*.hsc|*.HSC|*.Hsc|*.amd|*.AMD|*.Amd|*.gdm|*.GDM|*.Gdm|*.psm|*.PSM|*.Psm|*.st26|*.ST26|*.ice|*.ICE|*.Ice|*.wow|*.WOW|*.Wow|*.sfx|*.SFX|*.Sfx|*.sa2|*.SA2|*.Sa2|*.sat|*.SAT|*.Sat"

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
DIM OnlineMode AS _BYTE
DIM OnlineModLand AS ModLandCache
DIM QuitRequested AS _BYTE
DIM Bg AS Background
DIM Player AS MODPlayer
DIM AnalyzerL AS AudioAnalyzer, AnalyzerR AS AudioAnalyzer

''' @brief Derives a sanitized local filename from a Mod Archive URL.
''' @param url Download URL string.
''' @return Sanitized filename string.
FUNCTION App_GetSaveFileName (url AS STRING) AS STRING
    App_GetSaveFileName = Online_GetDisplayName(url)
END FUNCTION

''' @brief Scrapes modarchive.org for a random module download URL.
''' @return Direct module download URL string.
FUNCTION App_GetModArchiveRandomFileName () AS STRING
    DIM buffer AS STRING: buffer = File_LoadFromURL(MODARCHIVE_RANDOM_URL)
    App_GetModArchiveRandomFileName = ModArchive_ExtractDownloadURL(buffer)
END FUNCTION

''' @brief Checks whether a file path or URL is already present in GlobalPlaylist.
''' @param filePath Path or URL string to search for.
''' @return _TRUE if already present, _FALSE otherwise.
FUNCTION App_PlaylistContainsPath (filePath AS STRING) AS _BYTE
    SHARED GlobalPlaylist AS Playlist
    DIM i AS LONG
    FOR i = 1 TO GlobalPlaylist.count
        IF GlobalPlaylist.entries(i).filePath = filePath THEN
            App_PlaylistContainsPath = _TRUE
            EXIT FUNCTION
        END IF
    NEXT i
END FUNCTION

''' @brief Attempts to load and start playback of a single playlist track without stopping or alerting on failure.
''' @param trackIdx 1-based index in GlobalPlaylist.
''' @return _TRUE if the track loaded and started playing, _FALSE otherwise.
FUNCTION App_LoadAndPlayTrack (trackIdx AS LONG) AS _BYTE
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
        IF LEN(buffer) > 0 THEN
            DIM compBuf AS STRING
            IF ModLand_NeedsCompanion(filePath) THEN
                compBuf = ModLand_FetchCompanionBuffer(filePath)
            END IF
            success = MODPlayer_LoadWithCompanion(Player, buffer, compBuf)
        END IF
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

''' @brief Advances to next track in the playlist, or fetches the next random online module when Online mode is active.
SUB App_PlayNextTrack ()
    SHARED GlobalPlaylist AS Playlist
    SHARED OnlineMode AS _BYTE

    DIM nextIdx AS LONG: nextIdx = Playlist_GetNext(GlobalPlaylist)
    IF nextIdx > 0 THEN
        App_PlayTrack nextIdx
    ELSEIF OnlineMode THEN
        DIM ignored AS _BYTE: ignored = App_PlayOnlineRandom
    ELSE
        App_StopPlayback
    END IF
END SUB

''' @brief Retreats to previous track in the playlist, skipping backward past unloadable entries.
SUB App_PlayPrevTrack ()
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
SUB App_StopPlayback ()
    SHARED Player AS MODPlayer
    SHARED Bg AS Background
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER
    SHARED OnlineMode AS _BYTE

    OnlineMode = _FALSE
    UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView
    IF Player.song.isPlaying THEN MODPlayer_Stop Player
    Background_SetRandomMode Bg
    UI_ApplyPlaybackView _FALSE, CurrentView, ResumeView
    _TITLE APP_NAME + _CHR_SPACE + _OS$
END SUB

''' @brief Cycles playlist repeat mode (None -> All -> Song -> None).
SUB App_CycleRepeatMode ()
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

''' @brief Handles bottom function-bar hotkeys (F1-F10) and modal help toggling.
''' @param k Function key number (1 through 10).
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
        DIM addedOk AS _BYTE
        FOR i = 0 TO count - 1
            addedOk = Playlist_Add(GlobalPlaylist, matchedFiles(i))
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
    SHARED OnlineMode AS _BYTE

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
        OnlineMode = _FALSE
        Playlist_Initialize GlobalPlaylist
        SelectedPlaylistItem = 1
        PlaylistScrollOffset = 1
    END IF

    DIM firstAdded AS LONG: firstAdded = GlobalPlaylist.count + 1
    DIM addedOk AS _BYTE
    FOR i = 0 TO j - 1
        IF LEN(fileNames(i)) > 0 THEN
            addedOk = Playlist_Add(GlobalPlaylist, fileNames(i))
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
    SHARED OnlineMode AS _BYTE

    DIM folderPath AS STRING
    folderPath = _SELECTFOLDERDIALOG$("Select folder containing module music:")
    IF LEN(folderPath) = 0 THEN EXIT SUB
    IF NOT _DIREXISTS(folderPath) THEN EXIT SUB

    REDIM matchedFiles(0 TO 0) AS STRING
    DIM count AS _UNSIGNED LONG
    count = Pathname_BuildFileList(folderPath, APP_TRACKER_FILE_PATTERNS, matchedFiles())
    IF count = 0 THEN EXIT SUB

    IF clearAndPlay THEN
        OnlineMode = _FALSE
        Playlist_Initialize GlobalPlaylist
        SelectedPlaylistItem = 1
        PlaylistScrollOffset = 1
    END IF

    DIM firstAdded AS LONG: firstAdded = GlobalPlaylist.count + 1
    DIM fi AS _UNSIGNED LONG
    DIM addedOk AS _BYTE
    FOR fi = 0 TO count - 1
        addedOk = Playlist_Add(GlobalPlaylist, matchedFiles(fi))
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

''' @brief Picks a random supported module URL from ModLand, caching each format's artist list in RAM.
''' @param attempt Current 1-based retry number for window title progress display.
''' @return Direct download URL string, or empty string if fetch failed.
FUNCTION App_GetModLandRandomURL (attempt AS LONG) AS STRING
    SHARED OnlineModLand AS ModLandCache

    DIM fmtIdx AS LONG: fmtIdx = 1 + INT(RND * MODLAND_FORMAT_COUNT)
    DIM fmtDir AS STRING: fmtDir = ModLand_GetFormatDir(fmtIdx)
    IF LEN(fmtDir) = 0 THEN EXIT FUNCTION

    DIM fmtLabel AS STRING: fmtLabel = _DECODEURL$(LEFT$(fmtDir, LEN(fmtDir) - 1))

    IF NOT OnlineModLand.loaded(fmtIdx) THEN
        _TITLE "Online [ModLand] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Indexing " + fmtLabel + "..."
        DIM idxHtml AS STRING: idxHtml = File_LoadFromURL(MODLAND_BASE_URL + fmtDir)
        IF LEN(idxHtml) = 0 THEN EXIT FUNCTION

        DIM aCount AS LONG
        DIM aList AS STRING: aList = ModLand_ExtractDirectoryLinks(idxHtml, aCount)
        IF aCount <= 0 THEN EXIT FUNCTION

        OnlineModLand.artistLinks(fmtIdx) = aList
        OnlineModLand.artistCount(fmtIdx) = aCount
        OnlineModLand.loaded(fmtIdx) = _TRUE
    END IF

    IF OnlineModLand.artistCount(fmtIdx) <= 0 THEN EXIT FUNCTION

    DIM artistIdx AS LONG: artistIdx = 1 + INT(RND * OnlineModLand.artistCount(fmtIdx))
    DIM artistDir AS STRING: artistDir = ModLand_GetListEntry(OnlineModLand.artistLinks(fmtIdx), artistIdx)
    IF LEN(artistDir) = 0 THEN EXIT FUNCTION

    DIM dirUrl AS STRING: dirUrl = MODLAND_BASE_URL + fmtDir + artistDir
    _TITLE "Online [ModLand] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Browsing " + fmtLabel + "..."
    DIM dirHtml AS STRING: dirHtml = File_LoadFromURL(dirUrl)
    IF LEN(dirHtml) = 0 THEN EXIT FUNCTION

    DIM fCount AS LONG
    DIM fList AS STRING: fList = ModLand_ExtractFileLinks(dirHtml, fCount)

    ' Handle an occasional extra nesting level (capped at depth 2)
    IF fCount = 0 THEN
        DIM subCount AS LONG
        DIM subList AS STRING: subList = ModLand_ExtractDirectoryLinks(dirHtml, subCount)
        IF subCount > 0 THEN
            DIM subDir AS STRING: subDir = ModLand_GetListEntry(subList, 1 + INT(RND * subCount))
            IF LEN(subDir) > 0 THEN
                dirUrl = dirUrl + subDir
                dirHtml = File_LoadFromURL(dirUrl)
                IF LEN(dirHtml) > 0 THEN
                    fList = ModLand_ExtractFileLinks(dirHtml, fCount)
                END IF
            END IF
        END IF
    END IF

    IF fCount <= 0 THEN EXIT FUNCTION

    DIM startFile AS LONG: startFile = 1 + INT(RND * fCount)
    DIM offsetIdx AS LONG
    FOR offsetIdx = 0 TO fCount - 1
        DIM pickIdx AS LONG: pickIdx = 1 + ((startFile - 1 + offsetIdx) MOD fCount)
        DIM fName AS STRING: fName = ModLand_GetListEntry(fList, pickIdx)
        IF LEN(fName) = 0 THEN _CONTINUE

        DIM candUrl AS STRING: candUrl = dirUrl + fName
        IF Online_IsSupportedURL(candUrl) _ANDALSO NOT App_PlaylistContainsPath(candUrl) THEN
            App_GetModLandRandomURL = candUrl
            EXIT FUNCTION
        END IF
    NEXT offsetIdx
END FUNCTION

''' @brief Fetches, validates, queues, and plays a random supported module from ModArchive or ModLand entirely in memory.
''' @return _TRUE if a supported module was loaded and playback started, _FALSE otherwise.
FUNCTION App_PlayOnlineRandom () AS _BYTE
    SHARED GlobalPlaylist AS Playlist
    SHARED Player AS MODPlayer
    SHARED CurrentView AS INTEGER
    SHARED ResumeView AS INTEGER
    SHARED TrackerChanOffset AS LONG
    SHARED MixerChanOffset AS LONG
    SHARED SelectedInstrument AS LONG
    SHARED InstrumentScrollOffset AS LONG
    SHARED CommentScrollOffset AS LONG
    SHARED OnlineMode AS _BYTE
    SHARED QuitRequested AS _BYTE

    OnlineMode = _TRUE

    DIM attempt AS LONG
    DIM skippedUnsupported AS LONG
    DIM failedLoads AS LONG
    DIM modArchErrors AS LONG
    DIM modLandErrors AS LONG

    FOR attempt = 1 TO ONLINE_MAX_RETRIES
        IF _EXIT THEN
            QuitRequested = _TRUE
            EXIT FUNCTION
        END IF
        IF _KEYHIT = _KEY_ESC THEN
            OnlineMode = _FALSE
            IF NOT Player.song.isPlaying THEN _TITLE APP_NAME + _CHR_SPACE + _OS$
            EXIT FUNCTION
        END IF

        ' Randomize between ModArchive (0) and ModLand (1), falling back if one repeatedly fails
        DIM sourceIdx AS LONG: sourceIdx = INT(RND * 2)
        IF modArchErrors >= 3 _ANDALSO modLandErrors < 3 THEN
            sourceIdx = 1
        ELSEIF modLandErrors >= 3 _ANDALSO modArchErrors < 3 THEN
            sourceIdx = 0
        END IF

        DIM srcName AS STRING
        DIM url AS STRING
        IF sourceIdx = 0 THEN
            srcName = "ModArchive"
            _TITLE "Online [" + srcName + "] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Fetching random module..."
            url = App_GetModArchiveRandomFileName
        ELSE
            srcName = "ModLand"
            url = App_GetModLandRandomURL(attempt)
        END IF

        IF LEN(url) = 0 THEN
            failedLoads = failedLoads + 1
            IF sourceIdx = 0 THEN modArchErrors = modArchErrors + 1 ELSE modLandErrors = modLandErrors + 1
            _CONTINUE
        END IF

        IF App_PlaylistContainsPath(url) THEN _CONTINUE

        IF NOT Online_IsSupportedURL(url) THEN
            skippedUnsupported = skippedUnsupported + 1
            _TITLE "Online [" + srcName + "] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Skipping " + Pathname_GetFileExtension(url) + "..."
            _CONTINUE
        END IF

        DIM dispName AS STRING: dispName = Online_GetDisplayName(url)
        _TITLE "Online [" + srcName + "] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Downloading " + dispName + "..."
        DIM buffer AS STRING: buffer = File_LoadFromURL(url)
        IF LEN(buffer) = 0 THEN
            failedLoads = failedLoads + 1
            IF sourceIdx = 0 THEN modArchErrors = modArchErrors + 1 ELSE modLandErrors = modLandErrors + 1
            _CONTINUE
        END IF

        DIM compBuf AS STRING: compBuf = _STR_EMPTY
        IF ModLand_NeedsCompanion(url) THEN
            _TITLE "Online [" + srcName + "] (" + _TOSTR$(attempt) + "/" + _TOSTR$(ONLINE_MAX_RETRIES) + "): Fetching companion for " + dispName + "..."
            compBuf = ModLand_FetchCompanionBuffer(url)
        END IF

        UI_RecordResumeView Player.song.isPlaying, CurrentView, ResumeView
        IF Player.song.isPlaying THEN MODPlayer_Stop Player

        IF MODPlayer_LoadWithCompanion(Player, buffer, compBuf) THEN
            DIM onlineAdded AS _BYTE: onlineAdded = Playlist_Add(GlobalPlaylist, url)
            GlobalPlaylist.entries(GlobalPlaylist.count).fileName = dispName
            GlobalPlaylist.currentIndex = GlobalPlaylist.count

            MODPlayer_Play Player
            Player.song.isLooping = (GlobalPlaylist.repeatMode = PLAYLIST_REPEAT_ONE)

            TrackerChanOffset = 0
            MixerChanOffset = 0
            SelectedInstrument = 1
            InstrumentScrollOffset = 1
            CommentScrollOffset = 1
            UI_ApplyPlaybackView _TRUE, CurrentView, ResumeView

            _TITLE dispName + " - " + APP_NAME
            App_PlayOnlineRandom = _TRUE
            EXIT FUNCTION
        END IF

        failedLoads = failedLoads + 1
        IF sourceIdx = 0 THEN modArchErrors = modArchErrors + 1 ELSE modLandErrors = modLandErrors + 1
    NEXT attempt

    App_StopPlayback
    _MESSAGEBOX APP_NAME, "Could not load a supported module online after " + _TOSTR$(ONLINE_MAX_RETRIES) + " attempts (unsupported: " + _TOSTR$(skippedUnsupported) + ", errors: " + _TOSTR$(failedLoads) + ").", "warning"
END FUNCTION

''' @brief Processes files dropped onto the window via drag & drop.
SUB App_ProcessDroppedFiles ()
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
    DIM dropAdded AS _BYTE
    FOR i = 1 TO count
        IF _DIREXISTS(dropFiles(i)) THEN
            App_AddFolderToPlaylist dropFiles(i)
        ELSE
            dropAdded = Playlist_Add(GlobalPlaylist, dropFiles(i))
        END IF
    NEXT i

    IF firstAdded <= GlobalPlaylist.count THEN
        App_PlayTrack firstAdded
    END IF
END SUB

''' @brief Processes initial command-line arguments.
SUB App_ProcessCommandLine ()
    SHARED GlobalPlaylist AS Playlist
    IF _COMMANDCOUNT > 0 THEN
        IF COMMAND$(1) = "/?" _ORELSE COMMAND$(1) = "-?" THEN
            _MESSAGEBOX APP_NAME, APP_NAME + _STR_LF + "Syntax: " + Pathname_GetFileName(COMMAND$(0)) + " [file1.mod file2.s3m ...]" + _STR_LF + "    /?: Shows this message" + _STR_LF + _STR_LF + "Copyright (c) 2026, Samuel Gomes" + _STR_LF + "https://github.com/a740g/", "info"
            SYSTEM
        END IF

        DIM i AS LONG
        DIM cmdAdded AS _BYTE
        FOR i = 1 TO _COMMANDCOUNT
            cmdAdded = Playlist_Add(GlobalPlaylist, COMMAND$(i))
        NEXT i

        IF GlobalPlaylist.count > 0 THEN
            App_PlayTrack 1
        END IF
    END IF
END SUB

''' @brief Initializes application state, UI, and event handlers.
SUB App_Initialize ()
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
    SHARED OnlineMode AS _BYTE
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
    Background_Initialize Bg, bgViewport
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
    OnlineMode = _FALSE
    QuitRequested = _FALSE
    File_SetDownloaderProperties 120, 30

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
            CASE UI_ACTION_ONLINE
                DIM onlineOk AS _BYTE: onlineOk = App_PlayOnlineRandom
            CASE UI_ACTION_PREV_TRACK: App_PlayPrevTrack
            CASE UI_ACTION_NEXT_TRACK: App_PlayNextTrack
            CASE UI_ACTION_STOP: App_StopPlayback
            CASE UI_ACTION_PLAY_INDEX
                IF GlobalPlaylist.currentIndex >= 1 _ANDALSO GlobalPlaylist.currentIndex <= GlobalPlaylist.count THEN
                    App_PlayTrack GlobalPlaylist.currentIndex
                END IF
        END SELECT
    END IF

    ' Global Escape / Gamepad B handling (B closes Help modal; Escape closes Help, stops playback, or exits)
    IF ShowHelpModal _ANDALSO Input_GetGamepadButtonPressed(INPUT_GAMEPAD_BUTTON_B, 1) THEN
        ShowHelpModal = _FALSE
    ELSEIF Input_PeekKeyboardKey = _KEY_ESC THEN
        Input_ConsumeKeyboardKey
        IF ShowHelpModal THEN
            ShowHelpModal = _FALSE
        ELSEIF Player.song.isPlaying THEN
            App_StopPlayback
        ELSE
            EXIT DO
        END IF
    END IF

    COLOR White, Black ' This is needed so that the softkey labels are drawn in white on black and do not inherit the last color set by the view renderers
    _DISPLAY
    _LIMIT APP_FRAME_RATE
LOOP

SYSTEM
