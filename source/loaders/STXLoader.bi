'-----------------------------------------------------------------------------------------------------------------------
' Scream Tracker Music Interface Kit (STX) Module Loader
' Supports STMIK 0.2 (STM2STX 1.0 / 1.1) and BMOD2STM STX modules
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __STXLOADER_MAGIC_SCREAM = "!Scream!"
CONST __STXLOADER_MAGIC_BMOD = "BMOD2STM"
CONST __STXLOADER_MAGIC_SCRM = "SCRM"
CONST __STXLOADER_MAX_PATTERNS = 254
CONST __STXLOADER_MAX_INSTRUMENTS = 99
CONST __STXLOADER_MAX_ORDERS = 256
CONST __STXLOADER_CHANNELS = 4

''' @brief Parses and loads a STMIK (.STX) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the STX file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION STXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 64 THEN EXIT FUNCTION

    DIM magic1 AS STRING: magic1 = MID$(buffer, 21, 8)
    DIM magic2 AS STRING: magic2 = MID$(buffer, 61, 4)
    IF (magic1 <> __STXLOADER_MAGIC_SCREAM _ANDALSO magic1 <> __STXLOADER_MAGIC_BMOD) _ORELSE magic2 <> __STXLOADER_MAGIC_SCRM THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    DIM songName AS STRING: songName = StringFile_ReadString(memFile, 20)
    DIM nulPos AS LONG: nulPos = INSTR(songName, CHR$(0))
    IF nulPos > 0 THEN songName = LEFT$(songName, nulPos - 1)
    songName = _TRIM$(songName)
    StringFile_Seek memFile, 28 ' skip magic1 (8 bytes)

    DIM pat0Size AS _UNSIGNED INTEGER: pat0Size = StringFile_ReadInteger(memFile)
    DIM unknown1 AS _UNSIGNED INTEGER: unknown1 = StringFile_ReadInteger(memFile)
    DIM ppPat AS _UNSIGNED INTEGER: ppPat = StringFile_ReadInteger(memFile)
    DIM ppIns AS _UNSIGNED INTEGER: ppIns = StringFile_ReadInteger(memFile)
    DIM ppChn AS _UNSIGNED INTEGER: ppChn = StringFile_ReadInteger(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' unknown2, unknown3

    DIM gVol AS _UNSIGNED _BYTE: gVol = StringFile_ReadByte(memFile)
    DIM tempoByte AS _UNSIGNED _BYTE: tempoByte = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' unknown4, unknown5

    DIM patNum AS _UNSIGNED INTEGER: patNum = StringFile_ReadInteger(memFile)
    DIM insNum AS _UNSIGNED INTEGER: insNum = StringFile_ReadInteger(memFile)
    DIM ordNum AS _UNSIGNED INTEGER: ordNum = StringFile_ReadInteger(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 10 ' unknown6..8 + SCRM

    IF patNum = 0 _ORELSE patNum > __STXLOADER_MAX_PATTERNS THEN EXIT FUNCTION
    IF insNum > __STXLOADER_MAX_INSTRUMENTS THEN EXIT FUNCTION
    IF ordNum = 0 _ORELSE ordNum > __STXLOADER_MAX_ORDERS THEN EXIT FUNCTION

    DIM fileSize AS _UNSIGNED LONG: fileSize = StringFile_GetSize(memFile)
    IF _SHL(CLNG(ppPat), 4) + CLNG(patNum) * 2 > fileSize THEN EXIT FUNCTION
    IF _SHL(CLNG(ppIns), 4) + CLNG(insNum) * 2 > fileSize THEN EXIT FUNCTION
    IF _SHL(CLNG(ppChn), 4) + 32 + CLNG(ordNum) * 5 > fileSize THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    DIM isBMod AS _BYTE: isBMod = (magic1 = __STXLOADER_MAGIC_BMOD)

    ' Detect STM2STX 1.0 (pattern starts with 2-byte size matching header pat0Size) vs 1.1
    DIM brokenPatLen AS _BYTE: brokenPatLen = _FALSE
    StringFile_Seek memFile, _SHL(CLNG(ppPat), 4)
    DIM firstPatSeg AS _UNSIGNED INTEGER: firstPatSeg = StringFile_ReadInteger(memFile)
    DIM firstPatOfs AS _UNSIGNED LONG: firstPatOfs = _SHL(CLNG(firstPatSeg), 4)
    IF firstPatSeg > 0 _ANDALSO firstPatOfs + 2 <= fileSize THEN
        StringFile_Seek memFile, firstPatOfs
        IF StringFile_ReadInteger(memFile) = pat0Size THEN brokenPatLen = _TRUE
    END IF

    player.song.caption = songName
    player.song.format = MODPLAYER_FORMAT_STX
    player.song.hasVolumeColumn = _TRUE
    IF isBMod THEN
        player.song.subtype = "STXB"
    ELSEIF brokenPatLen THEN
        player.song.subtype = "STX0"
    ELSE
        player.song.subtype = "STX1"
    END IF

    player.song.channels = __STXLOADER_CHANNELS
    player.song.isStereo = _TRUE
    player.song.instruments = insNum
    player.song.patterns = patNum
    player.song.orders = ordNum
    player.song.useST300VolumeSlides = _TRUE

    DIM initSpd AS _UNSIGNED _BYTE: initSpd = _SHR(tempoByte, 4)
    IF initSpd = 0 THEN initSpd = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultSpeed = initSpd
    player.song.speed = initSpd
    player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.BPM = __MODPLAYER_SONG_BPM_DEFAULT

    DIM gv AS LONG: gv = _MIN(CLNG(gVol), __MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    IF gv = 0 THEN gv = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = gv
    player.song.globalVolume = gv
    SoftSynth_SetGlobalVolume player.synth, CSNG(gv) / CSNG(__MODPLAYER_S3M_GLOBAL_VOLUME_MAX)

    player.song.pcmMasterGain = 0.5!
    SoftSynth_SetTotalVoices player.synth, __STXLOADER_CHANNELS

    REDIM player.channel(0 TO __STXLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    DIM ch AS LONG
    FOR ch = 0 TO __STXLOADER_CHANNELS - 1
        ' Classic Amiga/STM LRRL panning
        IF ch = 0 _ORELSE ch = 3 THEN
            player.channel(ch).defaultPanning = 64
        ELSE
            player.channel(ch).defaultPanning = 192
        END IF
        player.channel(ch).panning = player.channel(ch).defaultPanning
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        __MODPlayer_SetChannelPanning player, ch, player.channel(ch).panning
    NEXT ch

    ' Read pattern and instrument parapointers
    DIM patPtr(0 TO 253) AS _UNSIGNED INTEGER
    StringFile_Seek memFile, _SHL(CLNG(ppPat), 4)
    DIM i AS LONG
    FOR i = 0 TO patNum - 1
        patPtr(i) = StringFile_ReadInteger(memFile)
    NEXT i

    DIM insPtr(0 TO 98) AS _UNSIGNED INTEGER
    StringFile_Seek memFile, _SHL(CLNG(ppIns), 4)
    FOR i = 0 TO insNum - 1
        insPtr(i) = StringFile_ReadInteger(memFile)
    NEXT i

    ' Read order list (skip 32-byte channel table, 5 bytes per order entry)
    REDIM player.order(0 TO ordNum - 1) AS _UNSIGNED INTEGER
    StringFile_Seek memFile, _SHL(CLNG(ppChn), 4) + 32
    FOR i = 0 TO ordNum - 1
        player.order(i) = StringFile_ReadByte(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4
    NEXT i

    ' Read instruments and samples
    DIM smpMemSeg(0 TO 98) AS _UNSIGNED LONG
    IF insNum > 0 THEN
        REDIM player.instrument(0 TO insNum - 1) AS __MODPLAYERINSTRUMENT
        FOR i = 0 TO insNum - 1
            DIM insOfs AS _UNSIGNED LONG: insOfs = _SHL(CLNG(insPtr(i)), 4)
            IF insPtr(i) = 0 _ORELSE insOfs + 80 > fileSize THEN _CONTINUE

            StringFile_Seek memFile, insOfs
            DIM sType AS _UNSIGNED _BYTE: sType = StringFile_ReadByte(memFile)
            StringFile_Seek memFile, insOfs + 14 ' skip dosname (13)
            smpMemSeg(i) = StringFile_ReadInteger(memFile)
            DIM sLen AS _UNSIGNED LONG: sLen = StringFile_ReadLong(memFile)
            DIM sLps AS _UNSIGNED LONG: sLps = StringFile_ReadLong(memFile)
            DIM sLpe AS _UNSIGNED LONG: sLpe = StringFile_ReadLong(memFile)
            DIM sVol AS _UNSIGNED _BYTE: sVol = StringFile_ReadByte(memFile)
            StringFile_Seek memFile, insOfs + 32 ' skip rsvd1, pack, flags
            DIM sC2 AS _UNSIGNED INTEGER: sC2 = StringFile_ReadInteger(memFile)
            StringFile_Seek memFile, insOfs + 48 ' skip reserved + internal fields
            DIM sName AS STRING: sName = StringFile_ReadString(memFile, 28)
            nulPos = INSTR(sName, CHR$(0))
            IF nulPos > 0 THEN sName = LEFT$(sName, nulPos - 1)
            sName = _TRIM$(sName)

            IF sLpe = &HFFFF& THEN sLpe = 0
            IF sC2 = 0 THEN sC2 = 8363
            IF sVol > __MODPLAYER_INSTRUMENT_VOLUME_MAX THEN sVol = __MODPLAYER_INSTRUMENT_VOLUME_MAX

            player.instrument(i).caption = sName
            player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
            player.instrument(i).length = sLen
            player.instrument(i).volume = sVol
            player.instrument(i).c2Spd = sC2
            player.instrument(i).bytesPerSample = 1
            player.instrument(i).channels = 1

            IF sLpe > sLps _ANDALSO sLpe <= sLen THEN
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
                player.instrument(i).loopStart = sLps
                player.instrument(i).loopEnd = sLpe
            ELSE
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                player.instrument(i).loopStart = 0
                player.instrument(i).loopEnd = sLen
            END IF

            IF sType = 1 _ANDALSO sLen > 0 _ANDALSO smpMemSeg(i) > 0 THEN
                DIM sOfs AS _UNSIGNED LONG: sOfs = _SHL(smpMemSeg(i), 4)
                IF sOfs < fileSize THEN
                    DIM readLen AS _UNSIGNED LONG: readLen = sLen
                    IF sOfs + readLen > fileSize THEN readLen = fileSize - sOfs
                    StringFile_Seek memFile, sOfs
                    DIM smpData AS STRING: smpData = StringFile_ReadString(memFile, readLen)
                    ' STX samples are signed 8-bit PCM (inherited from STM)
                    SoftSynth_LoadSound player.synth, i, smpData, 1, 1
                    player.instrument(i).length = readLen
                    IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
                END IF
            END IF
        NEXT i
    ELSE
        REDIM player.instrument(0 TO 0) AS __MODPLAYERINSTRUMENT
    END IF

    ' Read patterns
    REDIM player.pattern(0 TO patNum - 1) AS __MODPLAYERPATTERN
    DIM r AS LONG, c AS LONG
    FOR i = 0 TO patNum - 1
        player.pattern(i).rows = __MODPLAYER_MOD_S3M_ROWS
        REDIM player.pattern(i).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO __STXLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
            FOR c = 0 TO __STXLOADER_CHANNELS - 1
                player.pattern(i).note(r, c).note = __MODPLAYER_NOTE_NONE
                player.pattern(i).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT c
        NEXT r

        IF patPtr(i) = 0 THEN _CONTINUE
        DIM pOfs AS _UNSIGNED LONG: pOfs = _SHL(CLNG(patPtr(i)), 4)
        IF pOfs >= fileSize THEN _CONTINUE
        StringFile_Seek memFile, pOfs
        IF brokenPatLen THEN
            IF StringFile_GetPosition(memFile) + 2 > fileSize THEN _CONTINUE
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2
        END IF

        r = 0
        DO WHILE r < __MODPLAYER_MOD_S3M_ROWS _ANDALSO NOT StringFile_IsEOF(memFile)
            DIM pByte AS _UNSIGNED _BYTE: pByte = StringFile_ReadByte(memFile)
            IF pByte = 0 THEN
                r = r + 1
                _CONTINUE
            END IF

            c = pByte AND &H1F
            DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
            DIM nIns AS _UNSIGNED _BYTE: nIns = 0
            DIM nVol AS _UNSIGNED _BYTE: nVol = __MODPLAYER_NOTE_NO_VOLUME
            DIM nFx AS _UNSIGNED _BYTE: nFx = 0
            DIM nOp AS _UNSIGNED _BYTE: nOp = 0

            IF (pByte AND &H20) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT DO
                DIM rawN AS _UNSIGNED _BYTE: rawN = StringFile_ReadByte(memFile)
                nIns = StringFile_ReadByte(memFile)
                IF rawN = 254 THEN
                    nNote = __MODPLAYER_NOTE_KEY_OFF
                ELSEIF rawN = 255 THEN
                    nNote = __MODPLAYER_NOTE_NONE
                ELSE
                    nNote = _CLAMP(24 + _SHR(rawN, 4) * 12 + (rawN AND &HF), 0, __MODPLAYER_NOTE_NONE - 1)
                END IF
            END IF

            IF (pByte AND &H40) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 1 > fileSize THEN EXIT DO
                nVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
            END IF

            IF (pByte AND &H80) <> 0 THEN
                IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT DO
                DIM stxCmd AS _UNSIGNED _BYTE: stxCmd = StringFile_ReadByte(memFile)
                DIM stxPar AS _UNSIGNED _BYTE: stxPar = StringFile_ReadByte(memFile)
                SELECT CASE stxCmd
                    CASE 1 ' Axx Set speed (high nibble)
                        nFx = __MODPLAYER_FX_SPEED
                        nOp = _SHR(stxPar, 4)
                    CASE 2 ' Bxx Position jump
                        nFx = __MODPLAYER_FX_POSITION_JUMP
                        nOp = stxPar
                    CASE 3 ' Cxx Pattern break
                        nFx = __MODPLAYER_FX_PATTERN_BREAK
                        nOp = stxPar
                    CASE 4 ' Dxy Volume slide
                        nFx = __MODPLAYER_FX_VOLUME_FINE_SLIDE
                        nOp = stxPar
                    CASE 5 ' Exx Portamento down
                        nFx = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN
                        nOp = stxPar
                    CASE 6 ' Fxx Portamento up
                        nFx = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP
                        nOp = stxPar
                    CASE 7 ' Gxx Tone portamento
                        nFx = __MODPLAYER_FX_PORTAMENTO
                        nOp = stxPar
                    CASE 8 ' Hxy Vibrato
                        nFx = __MODPLAYER_FX_VIBRATO
                        nOp = stxPar
                    CASE 9 ' Ixy Tremor
                        nFx = __MODPLAYER_FX_TREMOR
                        nOp = stxPar
                    CASE 10 ' Jxy Arpeggio
                        IF stxPar = 0 THEN nFx = __MODPLAYER_FX_ARPEGGIO_MEMORY ELSE nFx = __MODPLAYER_FX_ARPEGGIO
                        nOp = stxPar
                END SELECT
            END IF

            IF c < __STXLOADER_CHANNELS THEN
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
    STXLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Parses and loads a STMIK (.STX) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the STX module.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION STXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buf AS STRING: buf = File_Load(fileName)
    IF LEN(buf) = 0 THEN EXIT FUNCTION
    STXLoader_LoadFromDisk = STXLoader_LoadFromMemory(player, buf)
END FUNCTION
