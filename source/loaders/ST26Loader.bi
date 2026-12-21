'-----------------------------------------------------------------------------------------------------------------------
' Soundtracker v2.6 / Ice Tracker (ST26 / ICE) Module Loader
' Supports MTN\0 and IT10 4-channel modules with independent per-channel track orders and Ice Speed
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/String.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __ST26LOADER_HEADER_SIZE = 1468
CONST __ST26LOADER_CHANNELS = 4
CONST __ST26LOADER_INSTRUMENTS = 31
CONST __ST26LOADER_ROWS = 64

''' @brief Parses and loads a Soundtracker v2.6 ("MTN\0") or Ice Tracker ("IT10") module from memory.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the ST26/ICE file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION ST26Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    SHARED __MODPlayer_PeriodTable() AS _UNSIGNED INTEGER
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < __ST26LOADER_HEADER_SIZE THEN EXIT FUNCTION

    DIM magic AS STRING: magic = MID$(buffer, 1465, 4)
    DIM isIce AS _BYTE
    IF magic = "IT10" THEN
        isIce = _TRUE
    ELSEIF magic = "MTN" + CHR$(0) THEN
        isIce = _FALSE
    ELSE
        EXIT FUNCTION
    END IF

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    DIM songTitle AS STRING: songTitle = String_MakePrintable(StringFile_ReadString(memFile, 20))

    DIM smpName(0 TO __ST26LOADER_INSTRUMENTS - 1) AS STRING
    DIM smpLen(0 TO __ST26LOADER_INSTRUMENTS - 1) AS _UNSIGNED LONG
    DIM smpFt(0 TO __ST26LOADER_INSTRUMENTS - 1) AS _UNSIGNED _BYTE
    DIM smpVol(0 TO __ST26LOADER_INSTRUMENTS - 1) AS _UNSIGNED _BYTE
    DIM smpLoopStart(0 TO __ST26LOADER_INSTRUMENTS - 1) AS _UNSIGNED LONG
    DIM smpLoopLen(0 TO __ST26LOADER_INSTRUMENTS - 1) AS _UNSIGNED LONG
    DIM i AS LONG, b1 AS _UNSIGNED _BYTE, b2 AS _UNSIGNED _BYTE

    FOR i = 0 TO __ST26LOADER_INSTRUMENTS - 1
        smpName(i) = String_MakePrintable(StringFile_ReadString(memFile, 22))
        b1 = StringFile_ReadByte(memFile)
        b2 = StringFile_ReadByte(memFile)
        smpLen(i) = (CLNG(b1) * &H100& + CLNG(b2)) * 2
        smpFt(i) = StringFile_ReadByte(memFile)
        smpVol(i) = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        b1 = StringFile_ReadByte(memFile)
        b2 = StringFile_ReadByte(memFile)
        smpLoopStart(i) = (CLNG(b1) * &H100& + CLNG(b2)) * 2
        b1 = StringFile_ReadByte(memFile)
        b2 = StringFile_ReadByte(memFile)
        smpLoopLen(i) = (CLNG(b1) * &H100& + CLNG(b2)) * 2
    NEXT i

    DIM songLen AS _UNSIGNED _BYTE: songLen = StringFile_ReadByte(memFile)
    DIM numTrk AS _UNSIGNED _BYTE: numTrk = StringFile_ReadByte(memFile)
    IF songLen = 0 _ORELSE songLen > 128 _ORELSE numTrk = 0 THEN EXIT FUNCTION

    DIM ordTrk(0 TO 127, 0 TO 3) AS _UNSIGNED _BYTE
    DIM j AS LONG
    FOR i = 0 TO 127
        FOR j = 0 TO 3
            ordTrk(i, j) = StringFile_ReadByte(memFile)
        NEXT j
    NEXT i

    ' Validate order track indices
    FOR i = 0 TO CLNG(songLen) - 1
        FOR j = 0 TO 3
            IF ordTrk(i, j) >= numTrk THEN EXIT FUNCTION
        NEXT j
    NEXT i

    ' Seek past 4-byte signature to start of track data
    StringFile_Seek memFile, __ST26LOADER_HEADER_SIZE
    IF __ST26LOADER_HEADER_SIZE + CLNG(numTrk) * 256& > fileSize THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player
    __MODPlayer_LoadTables

    player.song.caption = songTitle
    player.song.format = MODPLAYER_FORMAT_ST26
    IF isIce THEN player.song.subtype = "IT10" ELSE player.song.subtype = "ST26"
    player.song.channels = __ST26LOADER_CHANNELS
    player.song.isStereo = _TRUE
    player.song.instruments = __ST26LOADER_INSTRUMENTS
    player.song.patterns = songLen
    player.song.orders = songLen
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.BPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.useAmigaLimits = _TRUE
    player.song.pcmMasterGain = 0.5!

    SoftSynth_SetTotalVoices player.synth, __ST26LOADER_CHANNELS
    REDIM player.channel(0 TO __ST26LOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    FOR j = 0 TO __ST26LOADER_CHANNELS - 1
        player.channel(j).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(j).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        IF j = 0 _ORELSE j = 3 THEN
            player.channel(j).defaultPanning = 64
        ELSE
            player.channel(j).defaultPanning = 192
        END IF
        player.channel(j).panning = player.channel(j).defaultPanning
        __MODPlayer_SetChannelPanning player, j, player.channel(j).panning
    NEXT j

    ' Decode unique 64-row tracks
    REDIM tracks(0 TO CLNG(numTrk) - 1, 0 TO __ST26LOADER_ROWS - 1) AS __MODPLAYERNOTE
    DIM r AS LONG, c AS LONG, period AS _UNSIGNED INTEGER
    DIM e0 AS _UNSIGNED _BYTE, e1 AS _UNSIGNED _BYTE, e2 AS _UNSIGNED _BYTE, e3 AS _UNSIGNED _BYTE
    FOR i = 0 TO CLNG(numTrk) - 1
        FOR r = 0 TO __ST26LOADER_ROWS - 1
            e0 = StringFile_ReadByte(memFile)
            e1 = StringFile_ReadByte(memFile)
            e2 = StringFile_ReadByte(memFile)
            e3 = StringFile_ReadByte(memFile)

            tracks(i, r).instrument = (e0 AND &HF0) OR _SHR(e2, 4)
            IF tracks(i, r).instrument > __ST26LOADER_INSTRUMENTS THEN tracks(i, r).instrument = 0
            tracks(i, r).volume = __MODPLAYER_NOTE_NO_VOLUME

            period = _SHL(CLNG(e0 AND &H0F), 8) OR e1
            tracks(i, r).note = __MODPLAYER_NOTE_NONE
            IF period > 0 THEN
                FOR c = 0 TO 107
                    IF period >= __MODPlayer_PeriodTable(c + 24) THEN
                        tracks(i, r).note = c
                        EXIT FOR
                    END IF
                NEXT c
            END IF

            DIM fx AS _UNSIGNED _BYTE: fx = e2 AND &H0F
            DIM op AS _UNSIGNED _BYTE: op = e3
            IF fx = &H0F _ANDALSO op > 0 THEN
                IF _SHR(op, 4) > 0 _ANDALSO (op AND &H0F) > 0 THEN
                    fx = __MODPLAYER_FX_ICE_SPEED
                ELSEIF (op AND &H0F) = 0 THEN
                    fx = __MODPLAYER_FX_SPEED
                    op = _SHR(op, 4)
                ELSE
                    fx = __MODPLAYER_FX_SPEED
                END IF
            END IF
            tracks(i, r).effect(0) = fx
            tracks(i, r).operand(0) = op
        NEXT r
    NEXT i

    ' Build order list and patterns from track table
    REDIM player.order(0 TO CLNG(songLen) - 1) AS _UNSIGNED INTEGER
    REDIM player.pattern(0 TO CLNG(songLen) - 1) AS __MODPLAYERPATTERN
    FOR i = 0 TO CLNG(songLen) - 1
        player.order(i) = i
        player.pattern(i).rows = __ST26LOADER_ROWS
        REDIM player.pattern(i).note(0 TO __ST26LOADER_ROWS - 1, 0 TO __ST26LOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __ST26LOADER_ROWS - 1
            FOR j = 0 TO __ST26LOADER_CHANNELS - 1
                player.pattern(i).note(r, j) = tracks(ordTrk(i, j), r)
            NEXT j
        NEXT r
    NEXT i

    ' Configure instruments and load signed 8-bit PCM samples (skip length <= 4 per ice_load.c)
    REDIM player.instrument(0 TO __ST26LOADER_INSTRUMENTS - 1) AS __MODPLAYERINSTRUMENT
    FOR i = 0 TO __ST26LOADER_INSTRUMENTS - 1
        player.instrument(i).caption = smpName(i)
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(i).c2Spd = 8363 ' ST2.6/IceTracker do not use PT finetune
        player.instrument(i).volume = smpVol(i)
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).channels = 1
        player.instrument(i).length = smpLen(i)

        IF smpLoopLen(i) > 2 _ANDALSO smpLoopStart(i) + smpLoopLen(i) <= smpLen(i) THEN
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(i).loopStart = smpLoopStart(i)
            player.instrument(i).loopEnd = smpLoopStart(i) + smpLoopLen(i)
        ELSE
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = smpLen(i)
        END IF

        IF smpLen(i) > 4 _ANDALSO StringFile_GetPosition(memFile) < fileSize THEN
            DIM readLen AS _UNSIGNED LONG: readLen = _MIN(smpLen(i), fileSize - StringFile_GetPosition(memFile))
            DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
            SoftSynth_LoadSound player.synth, i, rawSmp, 1, 1
            player.instrument(i).length = readLen
            IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
        ELSE
            player.instrument(i).length = 0
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = 0
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
        END IF
    NEXT i

    player.initialized = _TRUE
    ST26Loader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads a Soundtracker v2.6 / Ice Tracker module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION ST26Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    ST26Loader_LoadFromDisk = ST26Loader_LoadFromMemory(player, buffer)
END FUNCTION
