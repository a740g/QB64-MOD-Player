'-----------------------------------------------------------------------------------------------------------------------
' Digital Sound Interface Kit (DSIK RIFF/DSMF) and Dynamic Studio (DSm) Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __DSMLOADER_MAX_CHANNELS = 16
CONST __DSMLOADER_MAX_PATTERNS = 256
CONST __DSMLOADER_MAX_SAMPLES = 255

''' @brief Loads a DSIK RIFF/DSMF module from a memory buffer.
FUNCTION __DSMLoader_LoadDSIK (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 20 THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    DIM fileSize AS _UNSIGNED LONG: fileSize = StringFile_GetSize(memFile)

    DIM hdr0 AS STRING: hdr0 = StringFile_ReadString(memFile, 4)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' file size
    DIM hdr2 AS STRING: hdr2 = StringFile_ReadString(memFile, 4)

    IF hdr0 = "RIFF" _ANDALSO hdr2 = "DSMF" THEN
        ' Standard header
    ELSEIF hdr0 = "DSMF" THEN
        ' Alternative DSMF header skips 4 extra bytes
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4
    ELSE
        EXIT FUNCTION
    END IF

    IF StringFile_GetPosition(memFile) + 8 > fileSize THEN EXIT FUNCTION
    DIM songId AS STRING: songId = StringFile_ReadString(memFile, 4)
    DIM songLen AS _UNSIGNED LONG: songLen = StringFile_ReadLong(memFile)
    IF songId <> "SONG" THEN EXIT FUNCTION
    DIM songStart AS _UNSIGNED LONG: songStart = StringFile_GetPosition(memFile)
    DIM songEnd AS _UNSIGNED LONG: songEnd = _MIN(songStart + songLen, fileSize)

    DIM songTitle AS STRING: songTitle = StringFile_ReadString(memFile, 28)
    DIM nulPos AS LONG: nulPos = INSTR(songTitle, CHR$(0))
    IF nulPos > 0 THEN songTitle = LEFT$(songTitle, nulPos - 1)
    songTitle = _TRIM$(songTitle)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 6 ' fileVersion, flags, orderPos
    DIM restartPos AS _UNSIGNED INTEGER: restartPos = StringFile_ReadInteger(memFile)
    DIM numOrders AS _UNSIGNED INTEGER: numOrders = StringFile_ReadInteger(memFile)
    DIM numSamples AS _UNSIGNED INTEGER: numSamples = StringFile_ReadInteger(memFile)
    DIM numPatterns AS _UNSIGNED INTEGER: numPatterns = StringFile_ReadInteger(memFile)
    DIM numChannels AS _UNSIGNED INTEGER: numChannels = StringFile_ReadInteger(memFile)
    DIM gVol AS _UNSIGNED _BYTE: gVol = StringFile_ReadByte(memFile)
    DIM masterVol AS _UNSIGNED _BYTE: masterVol = StringFile_ReadByte(memFile)
    DIM initSpd AS _UNSIGNED _BYTE: initSpd = StringFile_ReadByte(memFile)
    DIM initBPM AS _UNSIGNED _BYTE: initBPM = StringFile_ReadByte(memFile)

    IF numOrders > 128 _ORELSE numChannels > __DSMLOADER_MAX_CHANNELS _ORELSE numPatterns > __DSMLOADER_MAX_PATTERNS _ORELSE numSamples > __DSMLOADER_MAX_SAMPLES _ORELSE restartPos > 128 THEN EXIT FUNCTION
    IF numChannels = 0 THEN numChannels = 1
    IF initSpd = 0 THEN initSpd = __MODPLAYER_SONG_SPEED_DEFAULT
    IF initBPM < 32 THEN initBPM = __MODPLAYER_SONG_BPM_DEFAULT

    DIM panPos(0 TO 15) AS _UNSIGNED _BYTE
    DIM ch AS LONG
    FOR ch = 0 TO 15
        IF StringFile_GetPosition(memFile) < songEnd THEN
            panPos(ch) = StringFile_ReadByte(memFile)
        ELSE
            panPos(ch) = &H40
        END IF
    NEXT ch

    DIM orders(0 TO 127) AS _UNSIGNED _BYTE
    DIM oIdx AS LONG
    FOR oIdx = 0 TO _MIN(CLNG(numOrders), 128) - 1
        IF StringFile_GetPosition(memFile) < songEnd THEN
            orders(oIdx) = StringFile_ReadByte(memFile)
        END IF
    NEXT oIdx

    StringFile_Seek memFile, songEnd

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songTitle
    player.song.format = MODPLAYER_FORMAT_DSM
    player.song.subtype = "DSMF"
    player.song.hasVolumeColumn = _TRUE
    player.song.channels = numChannels
    player.song.isStereo = _TRUE
    player.song.defaultSpeed = initSpd
    player.song.speed = initSpd
    player.song.defaultBPM = initBPM
    player.song.BPM = initBPM

    DIM gv AS LONG: gv = _MIN(CLNG(gVol), __MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    IF gv = 0 THEN gv = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = gv
    player.song.globalVolume = gv
    SoftSynth_SetGlobalVolume player.synth, CSNG(gv) / CSNG(__MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    IF masterVol = &H80 _ORELSE masterVol = 0 THEN
        player.song.pcmMasterGain = CSNG(_CLAMP(256 \ numChannels, 32, 64)) / 128.0!
    ELSE
        player.song.pcmMasterGain = CSNG(masterVol AND &H7F) / 128.0!
    END IF

    SoftSynth_SetTotalVoices player.synth, numChannels
    REDIM player.channel(0 TO numChannels - 1) AS __MODPLAYERCHANNEL
    FOR ch = 0 TO numChannels - 1
        IF panPos(ch) <= &H80 THEN
            player.channel(ch).defaultPanning = _CLAMP(CLNG(panPos(ch)) * 2, 0, 255)
        ELSE
            player.channel(ch).defaultPanning = 128
        END IF
        player.channel(ch).panning = player.channel(ch).defaultPanning
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        __MODPlayer_SetChannelPanning player, ch, player.channel(ch).panning
    NEXT ch

    IF numOrders = 0 THEN numOrders = 1
    player.song.orders = numOrders
    IF restartPos < numOrders THEN player.song.endJumpOrder = restartPos
    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    FOR oIdx = 0 TO numOrders - 1
        player.order(oIdx) = orders(oIdx)
    NEXT oIdx

    ' Unpadded RIFF chunks: scan PATT and INST
    DIM maxPats AS LONG: maxPats = _MAX(CLNG(numPatterns), 1)
    DIM maxIns AS LONG: maxIns = _MAX(CLNG(numSamples), 1)
    REDIM player.pattern(0 TO maxPats - 1) AS __MODPLAYERPATTERN
    REDIM player.instrument(0 TO maxIns - 1) AS __MODPLAYERINSTRUMENT

    DIM patNum AS LONG: patNum = 0
    DIM insNum AS LONG: insNum = 0

    DO WHILE StringFile_GetPosition(memFile) + 8 <= fileSize
        DIM chkId AS STRING: chkId = StringFile_ReadString(memFile, 4)
        DIM chkLen AS _UNSIGNED LONG: chkLen = StringFile_ReadLong(memFile)
        DIM chkStart AS _UNSIGNED LONG: chkStart = StringFile_GetPosition(memFile)
        DIM chkEnd AS _UNSIGNED LONG: chkEnd = _MIN(chkStart + chkLen, fileSize)

        IF chkId = "PATT" _ANDALSO patNum < __DSMLOADER_MAX_PATTERNS THEN
            IF patNum > UBOUND(player.pattern) THEN
                REDIM _PRESERVE player.pattern(0 TO patNum) AS __MODPLAYERPATTERN
            END IF
            player.pattern(patNum).rows = __MODPLAYER_MOD_S3M_ROWS
            REDIM player.pattern(patNum).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO numChannels - 1) AS __MODPLAYERNOTE
            DIM r AS LONG, c AS LONG
            FOR r = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
                FOR c = 0 TO numChannels - 1
                    player.pattern(patNum).note(r, c).note = __MODPLAYER_NOTE_NONE
                    player.pattern(patNum).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
                NEXT c
            NEXT r

            IF chkEnd - chkStart >= 2 THEN
                StringFile_Seek memFile, chkStart + 2 ' skip packed length word
                r = 0
                DO WHILE StringFile_GetPosition(memFile) < chkEnd _ANDALSO r < __MODPLAYER_MOD_S3M_ROWS
                    DIM flg AS _UNSIGNED _BYTE: flg = StringFile_ReadByte(memFile)
                    IF flg = 0 THEN
                        r = r + 1
                        _CONTINUE
                    END IF
                    c = flg AND &H0F
                    DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
                    DIM nIns AS _UNSIGNED _BYTE: nIns = 0
                    DIM nVol AS _UNSIGNED _BYTE: nVol = __MODPLAYER_NOTE_NO_VOLUME
                    DIM nFx AS _UNSIGNED _BYTE: nFx = 0
                    DIM nOp AS _UNSIGNED _BYTE: nOp = 0

                    IF (flg AND &H80) <> 0 _ANDALSO StringFile_GetPosition(memFile) < chkEnd THEN
                        DIM rawN AS _UNSIGNED _BYTE: rawN = StringFile_ReadByte(memFile)
                        IF rawN > 0 _ANDALSO rawN <= 108 THEN nNote = _CLAMP(CLNG(rawN) - 1, 0, __MODPLAYER_NOTE_NONE - 1)
                    END IF
                    IF (flg AND &H40) <> 0 _ANDALSO StringFile_GetPosition(memFile) < chkEnd THEN
                        nIns = StringFile_ReadByte(memFile)
                    END IF
                    IF (flg AND &H20) <> 0 _ANDALSO StringFile_GetPosition(memFile) < chkEnd THEN
                        nVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                    END IF
                    IF (flg AND &H10) <> 0 _ANDALSO StringFile_GetPosition(memFile) + 2 <= chkEnd THEN
                        nFx = StringFile_ReadByte(memFile)
                        nOp = StringFile_ReadByte(memFile)
                        IF nFx = 8 THEN
                            IF nOp = &HA4 THEN
                                nFx = __MODPLAYER_FX_SOUND_CONTROL
                                nOp = 1
                            ELSEIF nOp <= &H80 THEN
                                nFx = __MODPLAYER_FX_PANNING_8
                                nOp = _CLAMP(CLNG(nOp) * 2, 0, 255)
                            ELSE
                                nFx = 0: nOp = 0
                            END IF
                        ELSEIF nFx > 15 THEN
                            nFx = 0: nOp = 0
                        END IF
                    END IF

                    IF c < numChannels THEN
                        player.pattern(patNum).note(r, c).note = nNote
                        player.pattern(patNum).note(r, c).instrument = nIns
                        player.pattern(patNum).note(r, c).volume = nVol
                        player.pattern(patNum).note(r, c).effect(0) = nFx
                        player.pattern(patNum).note(r, c).operand(0) = nOp
                    END IF
                LOOP
            END IF
            patNum = patNum + 1
        ELSEIF chkId = "INST" _ANDALSO chkEnd - chkStart >= 64 _ANDALSO insNum < __DSMLOADER_MAX_SAMPLES THEN
            IF insNum > UBOUND(player.instrument) THEN
                REDIM _PRESERVE player.instrument(0 TO insNum) AS __MODPLAYERINSTRUMENT
            END IF
            StringFile_Seek memFile, chkStart + 13 ' skip filename
            DIM sFlags AS _UNSIGNED INTEGER: sFlags = StringFile_ReadInteger(memFile)
            DIM sVol AS _UNSIGNED _BYTE: sVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
            DIM sLen AS _UNSIGNED LONG: sLen = StringFile_ReadLong(memFile)
            DIM sLps AS _UNSIGNED LONG: sLps = StringFile_ReadLong(memFile)
            DIM sLpe AS _UNSIGNED LONG: sLpe = StringFile_ReadLong(memFile)
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' dataPtr
            DIM sRate AS _UNSIGNED LONG: sRate = StringFile_ReadLong(memFile)
            DIM sName AS STRING: sName = StringFile_ReadString(memFile, 28)
            nulPos = INSTR(sName, CHR$(0))
            IF nulPos > 0 THEN sName = LEFT$(sName, nulPos - 1)
            sName = _TRIM$(sName)
            IF sRate = 0 THEN sRate = 8363

            DIM bps AS _UNSIGNED _BYTE: bps = _IIF((sFlags AND 4) <> 0, 2, 1)
            DIM byteLen AS _UNSIGNED LONG: byteLen = sLen * bps
            DIM avail AS _UNSIGNED LONG: avail = chkEnd - StringFile_GetPosition(memFile)
            IF byteLen > avail THEN byteLen = avail
            IF bps = 2 THEN byteLen = byteLen AND &HFFFFFFFE~&

            player.instrument(insNum).caption = sName
            player.instrument(insNum).subtype = __MODPLAYER_INSTRUMENT_PCM
            player.instrument(insNum).c2Spd = sRate
            player.instrument(insNum).volume = sVol
            player.instrument(insNum).length = byteLen
            player.instrument(insNum).bytesPerSample = bps
            player.instrument(insNum).channels = 1

            DIM lStartB AS _UNSIGNED LONG: lStartB = sLps * bps
            DIM lEndB AS _UNSIGNED LONG: lEndB = _MIN(sLpe * bps, byteLen)
            IF (sFlags AND 1) <> 0 _ANDALSO lEndB > lStartB THEN
                player.instrument(insNum).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
                player.instrument(insNum).loopStart = lStartB
                player.instrument(insNum).loopEnd = lEndB
            ELSE
                player.instrument(insNum).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                player.instrument(insNum).loopStart = 0
                player.instrument(insNum).loopEnd = byteLen
            END IF

            IF byteLen > 0 THEN
                DIM sBuf AS STRING: sBuf = StringFile_ReadString(memFile, byteLen)
                IF (sFlags AND &H40) <> 0 THEN
                    IF bps = 2 THEN AudioConv_DecodeDeltaS16 sBuf ELSE AudioConv_DecodeDeltaS8 sBuf
                ELSEIF (sFlags AND 2) = 0 THEN
                    IF bps = 2 THEN AudioConv_ConvertU16ToS16 sBuf ELSE AudioConv_ConvertU8ToS8 sBuf
                END IF
                SoftSynth_LoadSound player.synth, insNum, sBuf, bps, 1
            END IF
            insNum = insNum + 1
        END IF

        StringFile_Seek memFile, chkEnd
    LOOP

    player.song.patterns = _MAX(patNum, 1)
    player.song.instruments = _MAX(insNum, 1)
    __MODPlayer_LoadTables
    player.initialized = _TRUE
    __DSMLoader_LoadDSIK = _TRUE
END FUNCTION

''' @brief Loads a Dynamic Studio (DSm\x1A v0x20) module from a memory buffer.
FUNCTION __DSMLoader_LoadDynamicStudio (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 64 THEN EXIT FUNCTION
    IF LEFT$(buffer, 4) <> "DSm" + CHR$(&H1A) THEN EXIT FUNCTION
    IF ASC(buffer, 5) <> &H20 THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    DIM fileSize AS _UNSIGNED LONG: fileSize = StringFile_GetSize(memFile)
    StringFile_Seek memFile, 5

    DIM songTitle AS STRING: songTitle = StringFile_ReadString(memFile, 20)
    DIM nulPos AS LONG: nulPos = INSTR(songTitle, CHR$(0))
    IF nulPos > 0 THEN songTitle = LEFT$(songTitle, nulPos - 1)
    songTitle = _TRIM$(songTitle)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 20 ' composer
    DIM numChannels AS _UNSIGNED _BYTE: numChannels = StringFile_ReadByte(memFile)
    DIM numSamples AS _UNSIGNED _BYTE: numSamples = StringFile_ReadByte(memFile)
    DIM numOrders AS _UNSIGNED _BYTE: numOrders = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' packInfo
    DIM globalVolPct AS _UNSIGNED _BYTE: globalVolPct = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, 64

    IF numChannels < 1 _ORELSE numChannels > __DSMLOADER_MAX_CHANNELS _ORELSE numSamples = 0 _ORELSE numOrders = 0 _ORELSE globalVolPct > 100 THEN EXIT FUNCTION
    IF 64 + CLNG(numChannels) + CLNG(numOrders) + CLNG(numSamples) * 32 > fileSize THEN EXIT FUNCTION

    DIM pan(0 TO 15) AS _UNSIGNED _BYTE
    DIM ch AS LONG
    FOR ch = 0 TO numChannels - 1
        pan(ch) = (StringFile_ReadByte(memFile) AND &H0F) * &H11
    NEXT ch

    DIM orders(0 TO 255) AS _UNSIGNED _BYTE
    DIM numPatterns AS LONG: numPatterns = 0
    DIM oIdx AS LONG
    FOR oIdx = 0 TO numOrders - 1
        orders(oIdx) = StringFile_ReadByte(memFile)
        IF orders(oIdx) > numPatterns THEN numPatterns = orders(oIdx)
    NEXT oIdx
    numPatterns = numPatterns + 1

    DIM trackNamesLen AS _UNSIGNED LONG: trackNamesLen = CLNG(numPatterns) * CLNG(numChannels) * 8
    DIM patDataLen AS _UNSIGNED LONG: patDataLen = CLNG(numPatterns) * CLNG(numChannels) * 64 * 4
    IF StringFile_GetPosition(memFile) + trackNamesLen + CLNG(numSamples) * 32 + patDataLen > fileSize THEN EXIT FUNCTION

    StringFile_Seek memFile, StringFile_GetPosition(memFile) + trackNamesLen

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songTitle
    player.song.format = MODPLAYER_FORMAT_DSM
    player.song.subtype = "DSm!"
    player.song.hasVolumeColumn = _TRUE
    player.song.channels = numChannels
    player.song.isStereo = _TRUE
    player.song.instruments = numSamples
    player.song.patterns = numPatterns
    player.song.orders = numOrders
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.BPM = __MODPLAYER_SONG_BPM_DEFAULT

    DIM gv AS LONG: gv = (CLNG(globalVolPct) * __MODPLAYER_S3M_GLOBAL_VOLUME_MAX + 50) \ 100
    player.song.defaultGlobalVolume = gv
    player.song.globalVolume = gv
    SoftSynth_SetGlobalVolume player.synth, CSNG(gv) / CSNG(__MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
    player.song.pcmMasterGain = 48.0! / 128.0!

    SoftSynth_SetTotalVoices player.synth, numChannels
    REDIM player.channel(0 TO numChannels - 1) AS __MODPLAYERCHANNEL
    FOR ch = 0 TO numChannels - 1
        player.channel(ch).defaultPanning = pan(ch)
        player.channel(ch).panning = pan(ch)
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        __MODPlayer_SetChannelPanning player, ch, pan(ch)
    NEXT ch

    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    FOR oIdx = 0 TO numOrders - 1
        player.order(oIdx) = orders(oIdx)
    NEXT oIdx

    REDIM player.instrument(0 TO numSamples - 1) AS __MODPLAYERINSTRUMENT
    DIM s AS LONG
    FOR s = 0 TO numSamples - 1
        DIM sName AS STRING: sName = StringFile_ReadString(memFile, 22)
        nulPos = INSTR(sName, CHR$(0))
        IF nulPos > 0 THEN sName = LEFT$(sName, nulPos - 1)
        sName = _TRIM$(sName)
        DIM sType AS _UNSIGNED _BYTE: sType = StringFile_ReadByte(memFile)
        DIM sLen AS _UNSIGNED INTEGER: sLen = StringFile_ReadInteger(memFile)
        DIM sFt AS _UNSIGNED _BYTE: sFt = StringFile_ReadByte(memFile)
        DIM sVol AS _UNSIGNED _BYTE: sVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        DIM sLpStart AS _UNSIGNED INTEGER: sLpStart = StringFile_ReadInteger(memFile)
        DIM sLpLen AS _UNSIGNED INTEGER: sLpLen = StringFile_ReadInteger(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' reserved

        DIM bps AS _UNSIGNED _BYTE: bps = _IIF(sType = 16, 2, 1)
        DIM lenBytes AS _UNSIGNED LONG: lenBytes = CLNG(sLen) * bps
        player.instrument(s).caption = sName
        player.instrument(s).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(s).volume = sVol
        player.instrument(s).c2Spd = __MODPlayer_GetC2Spd(sFt AND &H0F)
        player.instrument(s).length = lenBytes
        player.instrument(s).bytesPerSample = bps
        player.instrument(s).channels = 1

        IF sLpLen > 2 _ANDALSO (CLNG(sLpStart) + CLNG(sLpLen)) * bps <= lenBytes THEN
            player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(s).loopStart = CLNG(sLpStart) * bps
            player.instrument(s).loopEnd = (CLNG(sLpStart) + CLNG(sLpLen)) * bps
        ELSE
            player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(s).loopStart = 0
            player.instrument(s).loopEnd = lenBytes
        END IF
    NEXT s

    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO numPatterns - 1
        player.pattern(p).rows = __MODPLAYER_MOD_S3M_ROWS
        REDIM player.pattern(p).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO numChannels - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
            FOR ch = 0 TO numChannels - 1
                DIM d0 AS _UNSIGNED _BYTE: d0 = StringFile_ReadByte(memFile) ' inst
                DIM d1 AS _UNSIGNED _BYTE: d1 = StringFile_ReadByte(memFile) ' note * 2
                DIM d2 AS _UNSIGNED _BYTE: d2 = StringFile_ReadByte(memFile) ' cmd
                DIM d3 AS _UNSIGNED _BYTE: d3 = StringFile_ReadByte(memFile) ' param

                DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
                IF d1 > 0 _ANDALSO d1 <= 168 THEN
                    nNote = _CLAMP(_SHR(d1, 1) + 23, 0, __MODPLAYER_NOTE_NONE - 1)
                END IF
                DIM nVol AS _UNSIGNED _BYTE: nVol = __MODPLAYER_NOTE_NO_VOLUME
                DIM nFx AS _UNSIGNED _BYTE: nFx = 0
                DIM nOp AS _UNSIGNED _BYTE: nOp = d3

                IF d2 = &H08 THEN
                    SELECT CASE d3 AND &HF0
                        CASE &H00: nFx = __MODPLAYER_FX_EXT: nOp = &H80 OR (d3 AND &H0F)
                        CASE &H10: nFx = __MODPLAYER_FX_VOLUME_SLIDE: nOp = _SHL(d3 AND &H0F, 4)
                        CASE &H20: nFx = __MODPLAYER_FX_EXT: nOp = &HA0 OR (d3 AND &H0F)
                        CASE &H30: nFx = __MODPLAYER_FX_EXT: nOp = &H10 OR (d3 AND &H0F)
                        CASE &H40: nFx = __MODPLAYER_FX_EXT: nOp = &H20 OR (d3 AND &H0F)
                    END SELECT
                ELSEIF d2 = &H13 THEN
                    ' 3D Simulate pan angle (00 front -> 40 right -> 80 back -> C0 left -> FF front)
                    nFx = __MODPLAYER_FX_PANNING_8
                    DIM ang AS LONG: ang = CLNG(d3 AND &H7F) * 2
                    IF d3 <= &H40 THEN
                        ang = ang + &H80
                    ELSEIF d3 < &H80 THEN
                        ang = &H180 - ang
                    ELSEIF d3 < &HC0 THEN
                        ang = &H80 - ang
                    ELSE
                        ang = ang - &H80
                    END IF
                    nOp = _CLAMP(ang, 0, 255)
                ELSEIF (d2 AND &HF0) = &H20 THEN
                    nFx = __MODPLAYER_FX_SAMPLE_OFFSET
                    nVol = _MIN((d2 AND &H0F) * 4 + 4, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                ELSEIF d2 <= &H0F _ORELSE d2 = &H11 _ORELSE d2 = &H12 THEN
                    nFx = d2 AND &H0F
                END IF

                player.pattern(p).note(r, ch).note = nNote
                player.pattern(p).note(r, ch).instrument = d0
                player.pattern(p).note(r, ch).volume = nVol
                player.pattern(p).note(r, ch).effect(0) = nFx
                player.pattern(p).note(r, ch).operand(0) = nOp
            NEXT ch
        NEXT r
    NEXT p

    ' Load raw signed sample payloads
    FOR s = 0 TO numSamples - 1
        DIM reqBytes AS _UNSIGNED LONG: reqBytes = player.instrument(s).length
        IF reqBytes > 0 _ANDALSO StringFile_GetPosition(memFile) < fileSize THEN
            DIM readB AS _UNSIGNED LONG: readB = _MIN(reqBytes, fileSize - StringFile_GetPosition(memFile))
            IF player.instrument(s).bytesPerSample = 2 THEN readB = readB AND &HFFFFFFFE~&
            IF readB > 0 THEN
                DIM rawPcm AS STRING: rawPcm = StringFile_ReadString(memFile, readB)
                SoftSynth_LoadSound player.synth, s, rawPcm, player.instrument(s).bytesPerSample, 1
                player.instrument(s).length = readB
                IF player.instrument(s).loopEnd > readB THEN player.instrument(s).loopEnd = readB
            END IF
        END IF
    NEXT s

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    __DSMLoader_LoadDynamicStudio = _TRUE
END FUNCTION

''' @brief Parses and loads a DSIK (RIFF/DSMF) or Dynamic Studio (DSm) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the DSM file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION DSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF __DSMLoader_LoadDSIK(player, buffer) THEN
        DSMLoader_LoadFromMemory = _TRUE
        EXIT FUNCTION
    END IF
    DSMLoader_LoadFromMemory = __DSMLoader_LoadDynamicStudio(player, buffer)
END FUNCTION

''' @brief Parses and loads a DSM module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the DSM module.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION DSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buf AS STRING: buf = File_Load(fileName)
    IF LEN(buf) = 0 THEN EXIT FUNCTION
    DSMLoader_LoadFromDisk = DSMLoader_LoadFromMemory(player, buf)
END FUNCTION
