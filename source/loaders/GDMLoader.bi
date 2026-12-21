'-----------------------------------------------------------------------------------------------------------------------
' General Digital Music (GDM) Module Loader
' Supports GDM v1.0 (GDM\xFE / GMFS) with dual effects and unsigned 8/16-bit PCM samples
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __GDMLOADER_MAGIC1 = "GDM"
CONST __GDMLOADER_MAGIC2 = "GMFS"
CONST __GDMLOADER_HEADER_SIZE = 137
CONST __GDMLOADER_MAX_CHANNELS = 32
CONST __GDMLOADER_ROWS = 64

''' @brief Translates a 2GDM/GDM effect command and operand into MODPlayer representation.
SUB __GDMLoader_TranslateEffect (fxt AS _UNSIGNED _BYTE, fxp AS _UNSIGNED _BYTE, outFx AS _UNSIGNED _BYTE, outOp AS _UNSIGNED _BYTE)
    DIM h AS _UNSIGNED _BYTE: h = _SHR(fxp, 4)
    DIM l AS _UNSIGNED _BYTE: l = fxp AND &H0F
    outFx = 0
    outOp = 0

    SELECT CASE fxt
        CASE 0
            ' No effect
        CASE 1 TO 7
            outFx = fxt
            outOp = fxp
        CASE 8
            outFx = __MODPLAYER_FX_TREMOR
            outOp = fxp
        CASE 9 TO &HD
            outFx = fxt
            outOp = fxp
        CASE &HE
            SELECT CASE h
                CASE 1 ' Fine portamento up -> S3M Fxl
                    outFx = __MODPLAYER_FX_PORTAMENTO_UP
                    outOp = &HF0 OR l
                CASE 2 ' Fine portamento down -> S3M Exl
                    outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
                    outOp = &HF0 OR l
                CASE 8 ' Extra fine portamento up -> S3M Exl
                    outFx = __MODPLAYER_FX_PORTAMENTO_UP
                    outOp = &HE0 OR l
                CASE 9 ' Extra fine portamento down -> S3M Exl
                    outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
                    outOp = &HE0 OR l
                CASE &HA ' Fine volume slide up -> S3M DxF
                    IF l > 0 THEN
                        outFx = __MODPLAYER_FX_VOLUME_SLIDE
                        outOp = _SHL(l, 4) OR &H0F
                    ELSE
                        outFx = __MODPLAYER_FX_EXT
                        outOp = fxp
                    END IF
                CASE &HB ' Fine volume slide down -> S3M DFx
                    IF l > 0 THEN
                        outFx = __MODPLAYER_FX_VOLUME_SLIDE
                        outOp = &HF0 OR l
                    ELSE
                        outFx = __MODPLAYER_FX_EXT
                        outOp = fxp
                    END IF
                CASE ELSE
                    outFx = __MODPLAYER_FX_EXT
                    outOp = fxp
            END SELECT
        CASE &HF
            outFx = __MODPLAYER_FX_SPEED
            outOp = fxp
        CASE &H10
            IF fxp = 0 THEN
                outFx = __MODPLAYER_FX_ARPEGGIO_MEMORY
                outOp = 0
            ELSE
                outFx = __MODPLAYER_FX_ARPEGGIO
                outOp = fxp
            END IF
        CASE &H12
            outFx = __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE
            outOp = fxp
        CASE &H13
            outFx = __MODPLAYER_FX_GLOBAL_VOLUME
            outOp = _MIN(fxp, __MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
        CASE &H14
            outFx = __MODPLAYER_FX_VIBRATO_FINE
            outOp = fxp
        CASE &H1E
            SELECT CASE h
                CASE 0
                    IF l = 1 THEN
                        outFx = __MODPLAYER_FX_PANNING_8
                        outOp = &HA4 ' Surround
                    END IF
                CASE 8
                    outFx = __MODPLAYER_FX_EXT
                    outOp = &H80 OR l
            END SELECT
        CASE &H1F
            outFx = __MODPLAYER_FX_TEMPO
            outOp = fxp
    END SELECT
END SUB

''' @brief Parses and loads a General Digital Music (.GDM) v1.0 module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the GDM file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION GDMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < __GDMLOADER_HEADER_SIZE THEN EXIT FUNCTION
    IF LEFT$(buffer, 3) <> __GDMLOADER_MAGIC1 _ORELSE ASC(buffer, 4) <> &HFE THEN EXIT FUNCTION
    IF MID$(buffer, &H48, 4) <> __GDMLOADER_MAGIC2 THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    StringFile_Seek memFile, 4

    DIM songTitle AS STRING: songTitle = _TRIM$(StringFile_ReadString(memFile, 32))
    DIM songAuthor AS STRING: songAuthor = _TRIM$(StringFile_ReadString(memFile, 32))
    DIM nulPos AS LONG
    nulPos = INSTR(songTitle, CHR$(0)): IF nulPos > 0 THEN songTitle = LEFT$(songTitle, nulPos - 1)
    nulPos = INSTR(songAuthor, CHR$(0)): IF nulPos > 0 THEN songAuthor = LEFT$(songAuthor, nulPos - 1)
    songTitle = _TRIM$(songTitle)
    songAuthor = _TRIM$(songAuthor)

    ' Skip 3-byte CRLF/EOF + 4-byte GMFS + version/tracker fields
    StringFile_Seek memFile, &H4B
    DIM verMaj AS _UNSIGNED _BYTE: verMaj = StringFile_ReadByte(memFile)
    DIM verMin AS _UNSIGNED _BYTE: verMin = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' tracker ID, major, minor

    DIM panMap(0 TO 31) AS _UNSIGNED _BYTE
    DIM chMuted(0 TO 31) AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO 31
        DIM pm AS _UNSIGNED _BYTE: pm = StringFile_ReadByte(memFile)
        IF pm = 255 THEN
            chMuted(i) = _TRUE
            panMap(i) = 128
        ELSEIF pm = 16 THEN
            panMap(i) = 128
        ELSE
            panMap(i) = _CLAMP(128 + (CLNG(pm) - 8) * 16, 0, 255)
        END IF
    NEXT i

    DIM globalVol AS _UNSIGNED _BYTE: globalVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    DIM initSpeed AS _UNSIGNED _BYTE: initSpeed = StringFile_ReadByte(memFile)
    DIM initBPM AS _UNSIGNED _BYTE: initBPM = StringFile_ReadByte(memFile)
    IF initSpeed = 0 THEN initSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    IF initBPM = 0 THEN initBPM = __MODPLAYER_SONG_BPM_DEFAULT
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' origFmt

    DIM ordOfs AS _UNSIGNED LONG: ordOfs = StringFile_ReadLong(memFile)
    DIM numOrders AS LONG: numOrders = CLNG(StringFile_ReadByte(memFile)) + 1
    DIM patOfs AS _UNSIGNED LONG: patOfs = StringFile_ReadLong(memFile)
    DIM numPatterns AS LONG: numPatterns = CLNG(StringFile_ReadByte(memFile)) + 1
    DIM insOfs AS _UNSIGNED LONG: insOfs = StringFile_ReadLong(memFile)
    DIM smpOfs AS _UNSIGNED LONG: smpOfs = StringFile_ReadLong(memFile)
    DIM numInstruments AS LONG: numInstruments = CLNG(StringFile_ReadByte(memFile)) + 1

    IF ordOfs + numOrders > fileSize _ORELSE insOfs + numInstruments * 62 > fileSize _ORELSE patOfs + numPatterns * 2 > fileSize THEN EXIT FUNCTION
    IF smpOfs > fileSize THEN EXIT FUNCTION

    ' Pass 1: scan patterns to determine actual active channel count
    DIM numChans AS LONG: numChans = 0
    StringFile_Seek memFile, patOfs
    DIM p AS LONG, r AS LONG, c AS _UNSIGNED _BYTE, k AS _UNSIGNED _BYTE, patLen AS LONG
    FOR p = 0 TO numPatterns - 1
        IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT FUNCTION
        patLen = CLNG(StringFile_ReadInteger(memFile)) - 2
        IF patLen < 0 _ORELSE StringFile_GetPosition(memFile) + patLen > fileSize THEN EXIT FUNCTION

        r = 0
        DO WHILE patLen > 0
            c = StringFile_ReadByte(memFile)
            patLen = patLen - 1
            IF c = 0 THEN
                r = r + 1
                IF patLen = 0 THEN
                    IF r > __GDMLOADER_ROWS THEN EXIT FUNCTION
                ELSE
                    IF r >= __GDMLOADER_ROWS THEN EXIT FUNCTION
                END IF
                _CONTINUE
            END IF

            DIM chIdx AS LONG: chIdx = c AND &H1F
            IF chIdx + 1 > numChans THEN numChans = chIdx + 1

            IF (c AND &H20) <> 0 THEN
                IF patLen < 2 THEN EXIT FUNCTION
                StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2
                patLen = patLen - 2
            END IF

            IF (c AND &H40) <> 0 THEN
                DO
                    IF patLen < 1 THEN EXIT FUNCTION
                    k = StringFile_ReadByte(memFile)
                    patLen = patLen - 1
                    IF (k AND &HC0) <> &HC0 THEN
                        IF patLen < 1 THEN EXIT FUNCTION
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                        patLen = patLen - 1
                    END IF
                LOOP WHILE (k AND &H20) <> 0
            END IF
        LOOP
    NEXT p

    IF numChans = 0 THEN numChans = 1
    IF numChans > __GDMLOADER_MAX_CHANNELS THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songTitle
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled GDM"
    IF LEN(songAuthor) > 0 THEN player.song.comment = "Author: " + songAuthor
    player.song.format = MODPLAYER_FORMAT_GDM
    player.song.hasSecondaryEffect = _TRUE
    player.song.subtype = "GDM" + _TRIM$(STR$(verMaj))
    player.song.channels = numChans
    player.song.isStereo = _TRUE
    player.song.instruments = numInstruments
    player.song.patterns = numPatterns
    player.song.orders = numOrders
    player.song.defaultSpeed = initSpeed
    player.song.speed = initSpeed
    player.song.defaultBPM = initBPM
    player.song.BPM = initBPM
    player.song.defaultGlobalVolume = globalVol
    player.song.globalVolume = globalVol
    SoftSynth_SetGlobalVolume player.synth, CSNG(globalVol) / CSNG(__MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    player.song.pcmMasterGain = CSNG(_CLAMP(256 \ numChans, 32, 64)) / 128.0!

    SoftSynth_SetTotalVoices player.synth, numChans
    REDIM player.channel(0 TO numChans - 1) AS __MODPLAYERCHANNEL
    DIM ch AS LONG
    FOR ch = 0 TO numChans - 1
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(ch).defaultPanning = panMap(ch)
        player.channel(ch).panning = panMap(ch)
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(ch).isMuted = chMuted(ch)
        __MODPlayer_SetChannelPanning player, ch, panMap(ch)
    NEXT ch

    ' Read orders
    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    StringFile_Seek memFile, ordOfs
    FOR i = 0 TO numOrders - 1
        player.order(i) = StringFile_ReadByte(memFile)
    NEXT i

    ' Read instruments
    REDIM player.instrument(0 TO numInstruments - 1) AS __MODPLAYERINSTRUMENT
    StringFile_Seek memFile, insOfs
    FOR i = 0 TO numInstruments - 1
        DIM iName AS STRING: iName = StringFile_ReadString(memFile, 32)
        nulPos = INSTR(iName, CHR$(0)): IF nulPos > 0 THEN iName = LEFT$(iName, nulPos - 1)
        player.instrument(i).caption = _TRIM$(iName)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 13 ' 12-byte filename + 1-byte EMS handle

        DIM sLen AS _UNSIGNED LONG: sLen = StringFile_ReadLong(memFile)
        DIM sLps AS _UNSIGNED LONG: sLps = StringFile_ReadLong(memFile)
        DIM sLpe AS _UNSIGNED LONG: sLpe = StringFile_ReadLong(memFile)
        DIM sFlg AS _UNSIGNED _BYTE: sFlg = StringFile_ReadByte(memFile)
        DIM sC4 AS _UNSIGNED INTEGER: sC4 = StringFile_ReadInteger(memFile)
        DIM sVol AS _UNSIGNED _BYTE: sVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' default pan (unused in MODPlayer instrument struct)

        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(i).length = sLen
        player.instrument(i).c2Spd = sC4
        IF player.instrument(i).c2Spd = 0 THEN player.instrument(i).c2Spd = 8363
        player.instrument(i).volume = sVol
        player.instrument(i).channels = 1
        IF (sFlg AND &H02) <> 0 THEN
            player.instrument(i).bytesPerSample = 2
            sLps = sLps AND &HFFFFFFFE~&
            sLpe = sLpe AND &HFFFFFFFE~&
        ELSE
            player.instrument(i).bytesPerSample = 1
        END IF

        IF (sFlg AND &H01) <> 0 _ANDALSO sLpe > sLps _ANDALSO sLps < sLen THEN
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(i).loopStart = sLps
            player.instrument(i).loopEnd = _MIN(sLpe, sLen)
        ELSE
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = sLen
        END IF
    NEXT i

    ' Pass 2: decode patterns
    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    StringFile_Seek memFile, patOfs
    FOR p = 0 TO numPatterns - 1
        player.pattern(p).rows = __GDMLOADER_ROWS
        REDIM player.pattern(p).note(0 TO __GDMLOADER_ROWS - 1, 0 TO numChans - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __GDMLOADER_ROWS - 1
            FOR ch = 0 TO numChans - 1
                player.pattern(p).note(r, ch).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, ch).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT ch
        NEXT r

        patLen = CLNG(StringFile_ReadInteger(memFile)) - 2
        r = 0
        DO WHILE patLen > 0
            c = StringFile_ReadByte(memFile)
            patLen = patLen - 1
            IF c = 0 THEN
                r = r + 1
                _CONTINUE
            END IF

            chIdx = c AND &H1F
            IF (c AND &H20) <> 0 THEN
                DIM rawNote AS _UNSIGNED _BYTE: rawNote = StringFile_ReadByte(memFile)
                DIM rawIns AS _UNSIGNED _BYTE: rawIns = StringFile_ReadByte(memFile)
                patLen = patLen - 2
                IF rawNote > 0 THEN
                    DIM nVal AS LONG: nVal = 12 * CLNG(_SHR(rawNote AND &H7F, 4)) + CLNG(rawNote AND &H0F)
                    player.pattern(p).note(r, chIdx).note = _CLAMP(nVal, 0, __MODPLAYER_NOTE_NONE - 1)
                END IF
                player.pattern(p).note(r, chIdx).instrument = rawIns
            END IF

            IF (c AND &H40) <> 0 THEN
                DO
                    k = StringFile_ReadByte(memFile)
                    patLen = patLen - 1
                    DIM slot AS _UNSIGNED _BYTE: slot = _SHR(k AND &HC0, 6)
                    IF slot <> 3 THEN
                        DIM fxp AS _UNSIGNED _BYTE: fxp = StringFile_ReadByte(memFile)
                        patLen = patLen - 1
                        DIM trFx AS _UNSIGNED _BYTE, trOp AS _UNSIGNED _BYTE
                        __GDMLoader_TranslateEffect (k AND &H1F), fxp, trFx, trOp
                        IF slot = 0 THEN
                            player.pattern(p).note(r, chIdx).effect(0) = trFx
                            player.pattern(p).note(r, chIdx).operand(0) = trOp
                        ELSEIF slot = 1 THEN
                            player.pattern(p).note(r, chIdx).effect(1) = trFx
                            player.pattern(p).note(r, chIdx).operand(1) = trOp
                        END IF
                    END IF
                LOOP WHILE (k AND &H20) <> 0
            END IF
        LOOP
    NEXT p

    ' Load unsigned 8-bit or 16-bit PCM sample data
    StringFile_Seek memFile, smpOfs
    FOR i = 0 TO numInstruments - 1
        DIM readLen AS _UNSIGNED LONG: readLen = player.instrument(i).length
        IF readLen > 0 THEN
            DIM posNow AS _UNSIGNED LONG: posNow = StringFile_GetPosition(memFile)
            IF posNow + readLen > fileSize THEN readLen = fileSize - posNow
            IF readLen > 0 THEN
                DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
                IF player.instrument(i).bytesPerSample = 2 THEN
                    AudioConv_ConvertU16ToS16 rawSmp
                ELSE
                    AudioConv_ConvertU8ToS8 rawSmp
                END IF
                SoftSynth_LoadSound player.synth, i, rawSmp, player.instrument(i).bytesPerSample, 1
                player.instrument(i).length = readLen
                IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
            END IF
        END IF
    NEXT i

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    GDMLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads a General Digital Music (.GDM) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION GDMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    GDMLoader_LoadFromDisk = GDMLoader_LoadFromMemory(player, buffer)
END FUNCTION
