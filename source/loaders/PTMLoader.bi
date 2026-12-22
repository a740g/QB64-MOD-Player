'-----------------------------------------------------------------------------------------------------------------------
' PolyTracker 2.03 (PTM) Module Loader
' Supports 1 to 32 channels, 8/16-bit delta-encoded PCM, bidirectional loops, volume column, and PTM note-slides/reversals
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __PTMLOADER_MAGIC = "PTMF"
CONST __PTMLOADER_MAX_CHANNELS = 32
CONST __PTMLOADER_MAX_PATTERNS = 128
CONST __PTMLOADER_MAX_ORDERS = 256
CONST __PTMLOADER_MAX_INSTRUMENTS = 255

''' @brief Parses and loads a PolyTracker (.PTM) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the PTM file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION PTMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 608 THEN EXIT FUNCTION
    IF MID$(buffer, 45, 4) <> __PTMLOADER_MAGIC THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    DIM fileSize AS _UNSIGNED LONG: fileSize = StringFile_GetSize(memFile)

    DIM songName AS STRING: songName = StringFile_ReadString(memFile, 28)
    DIM nulPos AS LONG: nulPos = INSTR(songName, CHR$(0))
    IF nulPos > 0 THEN songName = LEFT$(songName, nulPos - 1)
    songName = _TRIM$(songName)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' DOS EOF 0x1A
    DIM verMin AS _UNSIGNED _BYTE: verMin = StringFile_ReadByte(memFile)
    DIM verMaj AS _UNSIGNED _BYTE: verMaj = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' reserved
    DIM ordNum AS _UNSIGNED INTEGER: ordNum = StringFile_ReadInteger(memFile)
    DIM insNum AS _UNSIGNED INTEGER: insNum = StringFile_ReadInteger(memFile)
    DIM patNum AS _UNSIGNED INTEGER: patNum = StringFile_ReadInteger(memFile)
    DIM chnNum AS _UNSIGNED INTEGER: chnNum = StringFile_ReadInteger(memFile)
    StringFile_Seek memFile, 64 ' flags, rsvd2, magic, rsvd3

    IF ordNum = 0 _ORELSE ordNum > __PTMLOADER_MAX_ORDERS THEN EXIT FUNCTION
    IF insNum > __PTMLOADER_MAX_INSTRUMENTS THEN EXIT FUNCTION
    IF patNum = 0 _ORELSE patNum > __PTMLOADER_MAX_PATTERNS THEN EXIT FUNCTION
    IF chnNum = 0 _ORELSE chnNum > __PTMLOADER_MAX_CHANNELS THEN EXIT FUNCTION

    DIM chSet(0 TO 31) AS _UNSIGNED _BYTE
    DIM i AS LONG
    FOR i = 0 TO 31
        chSet(i) = StringFile_ReadByte(memFile)
    NEXT i

    DIM orders(0 TO 255) AS _UNSIGNED _BYTE
    FOR i = 0 TO 255
        orders(i) = StringFile_ReadByte(memFile)
    NEXT i

    DIM patSeg(0 TO 127) AS _UNSIGNED INTEGER
    FOR i = 0 TO 127
        patSeg(i) = StringFile_ReadInteger(memFile)
    NEXT i

    IF 608 + CLNG(insNum) * 80 > fileSize THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songName
    player.song.format = MODPLAYER_FORMAT_PTM
    player.song.hasVolumeColumn = _TRUE
    player.song.subtype = "PTM" + _TOSTR$(verMaj)
    player.song.channels = chnNum
    player.song.isStereo = _TRUE
    player.song.instruments = _MAX(CLNG(insNum), 1)
    player.song.patterns = patNum
    player.song.orders = ordNum
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.BPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.usePTMVolTable = _TRUE
    player.song.pcmMasterGain = 48.0! / 128.0! ' Matches OpenMPT CompatibleFT2 preamp (48)

    SoftSynth_SetTotalVoices player.synth, chnNum
    REDIM player.channel(0 TO chnNum - 1) AS __MODPLAYERCHANNEL
    DIM c AS LONG
    FOR c = 0 TO chnNum - 1
        player.channel(c).defaultPanning = _CLAMP(CLNG(chSet(c) AND &H0F) * 17, 0, 255)
        player.channel(c).panning = player.channel(c).defaultPanning
        player.channel(c).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(c).subtype = __MODPLAYER_INSTRUMENT_PCM
        __MODPlayer_SetChannelPanning player, c, player.channel(c).panning
    NEXT c

    REDIM player.order(0 TO ordNum - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO ordNum - 1
        player.order(i) = orders(i)
    NEXT i

    ' Read instruments and samples
    REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    DIM smpOfs(0 TO 254) AS _UNSIGNED LONG
    DIM smpTypeArr(0 TO 254) AS _UNSIGNED _BYTE

    FOR i = 0 TO insNum - 1
        DIM sType AS _UNSIGNED _BYTE: sType = StringFile_ReadByte(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 12 ' dosname
        DIM sVol AS _UNSIGNED _BYTE: sVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        DIM sC4 AS _UNSIGNED INTEGER: sC4 = StringFile_ReadInteger(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' smpseg
        DIM sFileOfs AS _UNSIGNED LONG: sFileOfs = StringFile_ReadLong(memFile)
        DIM sLen AS _UNSIGNED LONG: sLen = StringFile_ReadLong(memFile)
        DIM sLps AS _UNSIGNED LONG: sLps = StringFile_ReadLong(memFile)
        DIM sLpe AS _UNSIGNED LONG: sLpe = StringFile_ReadLong(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 14 ' gus fields + rsvd
        DIM sName AS STRING: sName = StringFile_ReadString(memFile, 28)
        nulPos = INSTR(sName, CHR$(0))
        IF nulPos > 0 THEN sName = LEFT$(sName, nulPos - 1)
        sName = _TRIM$(sName)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' 'PTMS'

        IF sC4 = 0 THEN sC4 = 8363
        smpOfs(i) = sFileOfs
        smpTypeArr(i) = sType

        IF sLpe > sLps THEN sLpe = sLpe - 1
        DIM bps AS _UNSIGNED _BYTE: bps = _IIF((sType AND 16) <> 0, 2, 1)
        IF bps = 2 THEN
            sLen = sLen AND &HFFFFFFFE~&
            sLps = sLps AND &HFFFFFFFE~&
            sLpe = sLpe AND &HFFFFFFFE~&
        END IF

        player.instrument(i).caption = sName
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(i).c2Spd = sC4
        player.instrument(i).volume = sVol
        player.instrument(i).length = sLen
        player.instrument(i).bytesPerSample = bps
        player.instrument(i).channels = 1

        IF ((sType AND 4) <> 0 _ORELSE (sType AND 8) <> 0) _ANDALSO sLpe > sLps _ANDALSO sLpe <= sLen THEN
            IF (sType AND 8) <> 0 THEN
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP
            ELSE
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            END IF
            player.instrument(i).loopStart = sLps
            player.instrument(i).loopEnd = sLpe
        ELSE
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = sLen
        END IF
    NEXT i

    ' Decode samples (PTM uses 8-bit byte-delta encoding even for 16-bit samples)
    FOR i = 0 TO insNum - 1
        IF (smpTypeArr(i) AND 3) <> 1 THEN _CONTINUE
        DIM reqLen AS _UNSIGNED LONG: reqLen = player.instrument(i).length
        IF reqLen = 0 _ORELSE smpOfs(i) >= fileSize THEN _CONTINUE
        DIM readLen AS _UNSIGNED LONG: readLen = _MIN(reqLen, fileSize - smpOfs(i))
        IF player.instrument(i).bytesPerSample = 2 THEN readLen = readLen AND &HFFFFFFFE~&
        IF readLen > 0 THEN
            StringFile_Seek memFile, smpOfs(i)
            DIM sBuf AS STRING: sBuf = StringFile_ReadString(memFile, readLen)
            AudioConv_DecodeDeltaS8 sBuf
            SoftSynth_LoadSound player.synth, i, sBuf, player.instrument(i).bytesPerSample, 1
            player.instrument(i).length = readLen
            IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
        END IF
    NEXT i

    ' Read patterns
    REDIM player.pattern(0 TO patNum - 1) AS __MODPLAYERPATTERN
    DIM chSeen(0 TO 31) AS _BYTE
    DIM r AS LONG
    FOR i = 0 TO patNum - 1
        player.pattern(i).rows = __MODPLAYER_MOD_S3M_ROWS
        REDIM player.pattern(i).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO chnNum - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
            FOR c = 0 TO chnNum - 1
                player.pattern(i).note(r, c).note = __MODPLAYER_NOTE_NONE
                player.pattern(i).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT c
        NEXT r

        IF patSeg(i) = 0 THEN _CONTINUE
        DIM pOfs AS _UNSIGNED LONG: pOfs = _SHL(CLNG(patSeg(i)), 4)
        IF pOfs >= fileSize THEN _CONTINUE
        StringFile_Seek memFile, pOfs

        r = 0
        FOR c = 0 TO 31: chSeen(c) = _FALSE: NEXT c
        DO WHILE r < __MODPLAYER_MOD_S3M_ROWS _ANDALSO NOT StringFile_IsEOF(memFile)
            DIM b AS _UNSIGNED _BYTE: b = StringFile_ReadByte(memFile)
            IF b = 0 THEN
                r = r + 1
                FOR c = 0 TO 31: chSeen(c) = _FALSE: NEXT c
                _CONTINUE
            END IF

            c = b AND &H1F
            IF chSeen(c) THEN EXIT DO
            chSeen(c) = _TRUE

            DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
            DIM nIns AS _UNSIGNED _BYTE: nIns = 0
            DIM nFx AS _UNSIGNED _BYTE: nFx = 0
            DIM nOp AS _UNSIGNED _BYTE: nOp = 0
            DIM nVol AS _UNSIGNED _BYTE: nVol = __MODPLAYER_NOTE_NO_VOLUME

            IF (b AND &H20) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT DO
                DIM rawN AS _UNSIGNED _BYTE: rawN = StringFile_ReadByte(memFile)
                nIns = StringFile_ReadByte(memFile)
                IF rawN = 254 THEN
                    nNote = __MODPLAYER_NOTE_KEY_OFF
                ELSEIF rawN = 255 THEN
                    nNote = __MODPLAYER_NOTE_NONE
                ELSE
                    nNote = _CLAMP(CLNG(rawN) - 1, 0, __MODPLAYER_NOTE_NONE - 1)
                END IF
            END IF

            IF (b AND &H40) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT DO
                DIM ptmCmd AS _UNSIGNED _BYTE: ptmCmd = StringFile_ReadByte(memFile)
                DIM ptmPar AS _UNSIGNED _BYTE: ptmPar = StringFile_ReadByte(memFile)
                SELECT CASE ptmCmd
                    CASE &H00 TO &H0C
                        nFx = ptmCmd
                        nOp = ptmPar
                    CASE &H0D ' Hex pattern break
                        nFx = __MODPLAYER_FX_PATTERN_BREAK
                        nOp = ((ptmPar \ 10) * 16) OR (ptmPar MOD 10)
                        IF ptmPar >= 64 THEN nOp = 0
                    CASE &H0E
                        IF _SHR(ptmPar, 4) = 8 THEN
                            nFx = __MODPLAYER_FX_PANNING_8
                            nOp = _CLAMP(CLNG(ptmPar AND &H0F) * 16, 0, 255)
                        ELSE
                            nFx = __MODPLAYER_FX_EXT
                            nOp = ptmPar
                        END IF
                    CASE &H0F
                        nFx = __MODPLAYER_FX_SPEED_TEMPO
                        nOp = ptmPar
                    CASE &H10 ' Global volume
                        nFx = __MODPLAYER_FX_GLOBAL_VOLUME
                        nOp = ptmPar
                    CASE &H11 ' Multi retrig
                        nFx = __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE
                        nOp = ptmPar
                    CASE &H12 ' Fine vibrato
                        nFx = __MODPLAYER_FX_VIBRATO_FINE
                        nOp = ptmPar
                    CASE &H13 ' Note slide up
                        nFx = __MODPLAYER_FX_NOTE_SLIDE_UP
                        nOp = ptmPar
                    CASE &H14 ' Note slide down
                        nFx = __MODPLAYER_FX_NOTE_SLIDE_DOWN
                        nOp = ptmPar
                    CASE &H15 ' Note slide up + retrig
                        nFx = __MODPLAYER_FX_NOTE_SLIDE_UP_RETRIG
                        nOp = ptmPar
                    CASE &H16 ' Note slide down + retrig
                        nFx = __MODPLAYER_FX_NOTE_SLIDE_DOWN_RETRIG
                        nOp = ptmPar
                    CASE &H17 ' Reverse sample
                        nFx = __MODPLAYER_FX_MDL_SAMPLE_STATUS
                        nOp = 2
                END SELECT
            END IF

            IF (b AND &H80) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 1 > fileSize THEN EXIT DO
                nVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
            END IF

            IF c < chnNum THEN
                player.pattern(i).note(r, c).note = nNote
                player.pattern(i).note(r, c).instrument = nIns
                player.pattern(i).note(r, c).volume = nVol
                player.pattern(i).note(r, c).effect(0) = nFx
                player.pattern(i).note(r, c).operand(0) = nOp
            END IF
        LOOP
    NEXT i

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    PTMLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Parses and loads a PolyTracker (.PTM) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the PTM module.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION PTMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buf AS STRING: buf = File_Load(fileName)
    IF LEN(buf) = 0 THEN EXIT FUNCTION
    PTMLoader_LoadFromDisk = PTMLoader_LoadFromMemory(player, buf)
END FUNCTION
