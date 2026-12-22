'-----------------------------------------------------------------------------------------------------------------------
' Epic MegaGames MASI / Protracker Studio Module (PSM) Loader
' Supports both IFF "PSM " (Epic MASI & Sinaria) and classic "PSM\xFE" (MASI 16)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __PSMLOADER_MAX_CHANNELS = 32
CONST __PSMLOADER_MAX_PATTERNS = 256
CONST __PSMLOADER_MAX_ORDERS = 256
CONST __PSMLOADER_MAX_INSTRUMENTS = 255

''' @brief Converts Epic MASI portamento parameter (4x scale unless Sinaria).
FUNCTION __PSMLoader_ConvertPorta (param AS _UNSIGNED _BYTE, isSinaria AS _BYTE) AS _UNSIGNED _BYTE
    IF isSinaria THEN
        __PSMLoader_ConvertPorta = param
    ELSEIF param < 4 THEN
        __PSMLoader_ConvertPorta = param OR &HF0
    ELSE
        __PSMLoader_ConvertPorta = _SHR(param, 2)
    END IF
END FUNCTION

''' @brief Translates an Epic MASI IFF PSM effect into MODPlayer representation.
SUB __PSMLoader_TranslateEffectIFF (fxt AS _UNSIGNED _BYTE, fxp AS _UNSIGNED _BYTE, isSinaria AS _BYTE, outFx AS _UNSIGNED _BYTE, outOp AS _UNSIGNED _BYTE)
    outFx = 0
    outOp = 0

    SELECT CASE fxt
        CASE &H01 ' Fine volslide up
            outFx = __MODPLAYER_FX_EXT
            IF isSinaria THEN
                outOp = &HA0 OR (fxp AND &H0F)
            ELSE
                outOp = &HA0 OR ((fxp \ 2) AND &H0F)
            END IF
        CASE &H02 ' Volslide up
            outFx = __MODPLAYER_FX_VOLUME_SLIDE
            IF isSinaria THEN
                outOp = _SHL(_CLAMP(fxp, 0, 15), 4)
            ELSE
                outOp = _SHL(_CLAMP(fxp \ 2, 0, 15), 4)
            END IF
        CASE &H03 ' Fine volslide down
            outFx = __MODPLAYER_FX_EXT
            IF isSinaria THEN
                outOp = &HB0 OR (fxp AND &H0F)
            ELSE
                outOp = &HB0 OR ((fxp \ 2) AND &H0F)
            END IF
        CASE &H04 ' Volslide down
            outFx = __MODPLAYER_FX_VOLUME_SLIDE
            IF isSinaria THEN
                outOp = _CLAMP(fxp, 0, 15)
            ELSE
                outOp = _CLAMP(fxp \ 2, 0, 15)
            END IF
        CASE &H0B ' Fine portamento up
            outFx = __MODPLAYER_FX_PORTAMENTO_UP
            outOp = &HF0 OR (__PSMLoader_ConvertPorta(fxp, isSinaria) AND &H0F)
        CASE &H0C ' Portamento up
            outFx = __MODPLAYER_FX_PORTAMENTO_UP
            outOp = __PSMLoader_ConvertPorta(fxp, isSinaria)
        CASE &H0D ' Fine portamento down
            outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOp = &HF0 OR (__PSMLoader_ConvertPorta(fxp, isSinaria) AND &H0F)
        CASE &H0E ' Portamento down
            outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOp = __PSMLoader_ConvertPorta(fxp, isSinaria)
        CASE &H0F ' Tone portamento
            outFx = __MODPLAYER_FX_PORTAMENTO
            IF isSinaria THEN outOp = fxp ELSE outOp = _SHR(fxp, 2)
        CASE &H10 ' Tone portamento + vslide up (fix libxmp typo: use fxp >> 4, not fxt & 0xf0)
            outFx = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE
            outOp = fxp AND &HF0
        CASE &H11 ' Glissando
            outFx = __MODPLAYER_FX_EXT
            outOp = &H30 OR (fxp AND &H0F)
        CASE &H12 ' Tone portamento + vslide down
            outFx = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE
            outOp = _SHR(fxp, 4)
        CASE &H15 ' Vibrato
            IF isSinaria THEN
                outFx = __MODPLAYER_FX_VIBRATO
            ELSE
                outFx = __MODPLAYER_FX_VIBRATO_FINE
            END IF
            outOp = fxp
        CASE &H16 ' Vibrato waveform
            outFx = __MODPLAYER_FX_EXT
            outOp = &H40 OR (fxp AND &H0F)
        CASE &H17 ' Vibrato + vslide up
            outFx = __MODPLAYER_FX_VIBRATO_VOLUME_SLIDE
            outOp = fxp AND &HF0
        CASE &H18 ' Vibrato + vslide down
            outFx = __MODPLAYER_FX_VIBRATO_VOLUME_SLIDE
            outOp = fxp AND &H0F
        CASE &H1F ' Tremolo
            outFx = __MODPLAYER_FX_TREMOLO
            outOp = fxp
        CASE &H20 ' Tremolo waveform
            outFx = __MODPLAYER_FX_EXT
            outOp = &H70 OR (fxp AND &H0F)
        CASE &H2A ' Retrigger note
            outFx = __MODPLAYER_FX_EXT
            outOp = &H90 OR (fxp AND &H0F)
        CASE &H2B ' Note cut
            outFx = __MODPLAYER_FX_EXT
            outOp = &HC0 OR (fxp AND &H0F)
        CASE &H2C ' Note delay
            outFx = __MODPLAYER_FX_EXT
            outOp = &HD0 OR (fxp AND &H0F)
        CASE &H34 ' Pattern break
            outFx = __MODPLAYER_FX_PATTERN_BREAK
            outOp = fxp
        CASE &H35 ' Pattern loop
            outFx = __MODPLAYER_FX_EXT
            outOp = &H60 OR (fxp AND &H0F)
        CASE &H36 ' Pattern delay
            outFx = __MODPLAYER_FX_EXT
            outOp = &HE0 OR (fxp AND &H0F)
        CASE &H3D ' Speed
            outFx = __MODPLAYER_FX_SPEED
            outOp = fxp
        CASE &H3E ' Tempo
            outFx = __MODPLAYER_FX_TEMPO
            outOp = fxp
        CASE &H47 ' Arpeggio
            IF fxp = 0 THEN
                outFx = __MODPLAYER_FX_ARPEGGIO_MEMORY
            ELSE
                outFx = __MODPLAYER_FX_ARPEGGIO
                outOp = fxp
            END IF
        CASE &H48 ' Set finetune
            outFx = __MODPLAYER_FX_EXT
            outOp = &H50 OR (fxp AND &H0F)
        CASE &H49 ' Set pan
            outFx = __MODPLAYER_FX_PANNING_8
            outOp = _SHL(fxp AND &H0F, 4) OR (fxp AND &H0F)
    END SELECT
END SUB

''' @brief Translates a MASI 16 (PSM\xFE) effect into primary/secondary MODPlayer effects.
SUB __PSMLoader_TranslateEffect16 (fx AS _UNSIGNED _BYTE, p1 AS _UNSIGNED _BYTE, p2 AS _UNSIGNED _BYTE, dst AS __MODPlayerNote)
    SELECT CASE fx
        CASE 1 ' Fine volume slide up
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &HA0 OR (p1 AND &H0F)
        CASE 2 ' Volume slide up
            dst.effect(0) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(0) = _SHL(_CLAMP(p1, 0, 15), 4)
        CASE 3 ' Fine volume slide down
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &HB0 OR (p1 AND &H0F)
        CASE 4 ' Volume slide down
            dst.effect(0) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(0) = _CLAMP(p1, 0, 15)
        CASE 10 ' Fine porta up
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H10 OR (p1 AND &H0F)
        CASE 11 ' Porta up
            dst.effect(0) = __MODPLAYER_FX_PORTAMENTO_UP: dst.operand(0) = p1
        CASE 12 ' Fine porta down
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H20 OR (p1 AND &H0F)
        CASE 13 ' Porta down
            dst.effect(0) = __MODPLAYER_FX_PORTAMENTO_DOWN: dst.operand(0) = p1
        CASE 14 ' Tone portamento
            dst.effect(0) = __MODPLAYER_FX_PORTAMENTO: dst.operand(0) = p1
        CASE 15 ' Glissando
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H30 OR (p1 AND &H0F)
        CASE 16 ' Tone porta + vol slide up
            dst.effect(0) = __MODPLAYER_FX_PORTAMENTO: dst.operand(0) = 0
            dst.effect(1) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(1) = _SHL(_CLAMP(p1, 0, 15), 4)
        CASE 17 ' Tone porta + vol slide down
            dst.effect(0) = __MODPLAYER_FX_PORTAMENTO: dst.operand(0) = 0
            dst.effect(1) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(1) = _CLAMP(p1, 0, 15)
        CASE 20 ' Vibrato
            dst.effect(0) = __MODPLAYER_FX_VIBRATO: dst.operand(0) = p1
        CASE 21 ' Vibrato waveform
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H40 OR (p1 AND &H0F)
        CASE 22 ' Vibrato + vol slide up
            dst.effect(0) = __MODPLAYER_FX_VIBRATO: dst.operand(0) = 0
            dst.effect(1) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(1) = _SHL(_CLAMP(p1, 0, 15), 4)
        CASE 23 ' Vibrato + vol slide down
            dst.effect(0) = __MODPLAYER_FX_VIBRATO: dst.operand(0) = 0
            dst.effect(1) = __MODPLAYER_FX_VOLUME_SLIDE: dst.operand(1) = _CLAMP(p1, 0, 15)
        CASE 30 ' Tremolo
            dst.effect(0) = __MODPLAYER_FX_TREMOLO: dst.operand(0) = p1
        CASE 31 ' Tremolo waveform
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H70 OR (p1 AND &H0F)
        CASE 40 ' 3-byte sample offset (middle byte = p2)
            dst.effect(0) = __MODPLAYER_FX_SAMPLE_OFFSET: dst.operand(0) = p2
        CASE 41 ' Retrigger note
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H90 OR (p1 AND &H0F)
        CASE 42 ' Note cut
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &HC0 OR (p1 AND &H0F)
        CASE 43 ' Note delay
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &HD0 OR (p1 AND &H0F)
        CASE 50 ' Position jump
            dst.effect(0) = __MODPLAYER_FX_POSITION_JUMP: dst.operand(0) = p1
        CASE 51 ' Pattern break
            dst.effect(0) = __MODPLAYER_FX_PATTERN_BREAK: dst.operand(0) = p1
        CASE 52 ' Pattern loop
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H60 OR (p1 AND &H0F)
        CASE 53 ' Pattern delay
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &HE0 OR (p1 AND &H0F)
        CASE 60 ' Set speed
            dst.effect(0) = __MODPLAYER_FX_SPEED: dst.operand(0) = p1
        CASE 61 ' Set BPM
            dst.effect(0) = __MODPLAYER_FX_TEMPO: dst.operand(0) = p1
        CASE 70 ' Arpeggio
            dst.effect(0) = __MODPLAYER_FX_ARPEGGIO: dst.operand(0) = p1
        CASE 71 ' Set finetune
            dst.effect(0) = __MODPLAYER_FX_EXT: dst.operand(0) = &H50 OR (p1 AND &H0F)
        CASE 72 ' Set balance/pan (PSM16: 15 = left, 0 = right)
            DIM invPan16 AS _UNSIGNED _BYTE: invPan16 = 15 - (p1 AND &H0F)
            dst.effect(0) = __MODPLAYER_FX_PANNING_8: dst.operand(0) = _SHL(invPan16, 4) OR invPan16
    END SELECT
END SUB

''' @brief Loads an Epic MegaGames MASI IFF ("PSM ") or Sinaria PSM module.
FUNCTION __PSMLoader_LoadIFF (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < 24 THEN EXIT FUNCTION
    IF LEFT$(buffer, 4) <> "PSM " _ORELSE ASC(buffer, 8) <> 0 _ORELSE MID$(buffer, 9, 4) <> "FILE" THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    StringFile_Seek memFile, 12

    DIM isSinaria AS _BYTE: isSinaria = _FALSE
    DIM songTitle AS STRING
    DIM numChans AS LONG: numChans = 0
    DIM numIns AS LONG: numIns = 0
    DIM numPats AS LONG: numPats = 0
    DIM dsmpOfs(0 TO __PSMLOADER_MAX_INSTRUMENTS - 1) AS _UNSIGNED LONG
    DIM dsmpLen(0 TO __PSMLOADER_MAX_INSTRUMENTS - 1) AS _UNSIGNED LONG
    DIM pbodOfs(0 TO __PSMLOADER_MAX_PATTERNS - 1) AS _UNSIGNED LONG
    DIM pbodLen(0 TO __PSMLOADER_MAX_PATTERNS - 1) AS _UNSIGNED LONG
    DIM songOfs AS _UNSIGNED LONG: songOfs = 0
    DIM songLen AS _UNSIGNED LONG: songLen = 0

    ' Pass 1: enumerate top-level chunks
    DO WHILE StringFile_GetPosition(memFile) + 8 <= fileSize
        DIM chunkId AS STRING: chunkId = StringFile_ReadString(memFile, 4)
        DIM chunkSize AS _UNSIGNED LONG: chunkSize = StringFile_ReadLong(memFile)
        DIM chunkStart AS _UNSIGNED LONG: chunkStart = StringFile_GetPosition(memFile)
        DIM nextPos AS _UNSIGNED LONG: nextPos = chunkStart + chunkSize
        IF nextPos > fileSize THEN EXIT DO

        SELECT CASE chunkId
            CASE "TITL"
                songTitle = StringFile_ReadString(memFile, chunkSize)
                DIM nulPos AS LONG: nulPos = INSTR(songTitle, CHR$(0))
                IF nulPos > 0 THEN songTitle = LEFT$(songTitle, nulPos - 1)
                songTitle = _TRIM$(songTitle)

            CASE "SONG"
                IF chunkSize >= 11 THEN
                    songOfs = chunkStart
                    songLen = chunkSize
                    StringFile_Seek memFile, chunkStart + 10
                    numChans = StringFile_ReadByte(memFile)
                END IF

            CASE "DSMP"
                IF numIns < __PSMLOADER_MAX_INSTRUMENTS THEN
                    dsmpOfs(numIns) = chunkStart
                    dsmpLen(numIns) = chunkSize
                    numIns = numIns + 1
                END IF

            CASE "PBOD"
                IF chunkSize >= 20 _ANDALSO numPats < __PSMLOADER_MAX_PATTERNS THEN
                    pbodOfs(numPats) = chunkStart
                    pbodLen(numPats) = chunkSize
                    IF MID$(buffer, chunkStart + 5, 4) = "PATT" THEN isSinaria = _TRUE
                    numPats = numPats + 1
                END IF
        END SELECT

        StringFile_Seek memFile, nextPos
    LOOP

    IF numChans < 1 _ORELSE numChans > __PSMLOADER_MAX_CHANNELS _ORELSE numPats = 0 THEN EXIT FUNCTION

    ' Parse SONG subchunks (OPLH, PPAN)
    DIM idLen AS LONG: idLen = 4
    IF isSinaria THEN idLen = 8
    DIM orderIds(0 TO __PSMLOADER_MAX_ORDERS - 1) AS STRING
    DIM numOrders AS LONG: numOrders = 0
    DIM restartOrd AS LONG: restartOrd = 0
    DIM initSpeed AS _UNSIGNED _BYTE: initSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    DIM initBPM AS _UNSIGNED _BYTE: initBPM = __MODPLAYER_SONG_BPM_DEFAULT
    DIM chPan(0 TO __PSMLOADER_MAX_CHANNELS - 1) AS _UNSIGNED _BYTE
    DIM chVol(0 TO __PSMLOADER_MAX_CHANNELS - 1) AS _UNSIGNED _BYTE
    DIM chSurround(0 TO __PSMLOADER_MAX_CHANNELS - 1) AS _BYTE
    DIM ch AS LONG
    FOR ch = 0 TO __PSMLOADER_MAX_CHANNELS - 1
        chPan(ch) = 128
        chVol(ch) = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    NEXT ch

    IF songOfs > 0 _ANDALSO songLen >= 11 THEN
        StringFile_Seek memFile, songOfs + 11
        DIM remSong AS LONG: remSong = songLen - 11
        DO WHILE remSong >= 8
            DIM subId AS STRING: subId = StringFile_ReadString(memFile, 4)
            DIM subSize AS _UNSIGNED LONG: subSize = StringFile_ReadLong(memFile)
            DIM subStart AS _UNSIGNED LONG: subStart = StringFile_GetPosition(memFile)
            remSong = remSong - 8
            IF subSize > remSong THEN EXIT DO
            remSong = remSong - subSize

            SELECT CASE subId
                CASE "OPLH"
                    DIM numSub AS _UNSIGNED INTEGER: numSub = StringFile_ReadInteger(memFile)
                    DIM subRem AS LONG: subRem = subSize - 2
                    DIM firstOrdChunk AS LONG: firstOrdChunk = 32767
                    DIM sIdx AS LONG
                    FOR sIdx = 0 TO CLNG(numSub) - 1
                        IF subRem < 1 THEN EXIT FOR
                        DIM op AS _UNSIGNED _BYTE: op = StringFile_ReadByte(memFile)
                        subRem = subRem - 1
                        IF op = 0 THEN EXIT FOR

                        SELECT CASE op
                            CASE &H01 ' Order item
                                IF subRem < idLen _ORELSE numOrders >= __PSMLOADER_MAX_ORDERS THEN EXIT FOR
                                orderIds(numOrders) = StringFile_ReadString(memFile, idLen)
                                subRem = subRem - idLen
                                numOrders = numOrders + 1
                                IF firstOrdChunk = 32767 THEN firstOrdChunk = sIdx
                            CASE &H02 ' Play Range (4 bytes consumed)
                                IF subRem < 4 THEN EXIT FOR
                                StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4
                                subRem = subRem - 4
                            CASE &H03 ' Jump Loop (2 bytes + 1 byte)
                                IF subRem < 3 THEN EXIT FOR
                                DIM jLoopChunk AS _UNSIGNED INTEGER: jLoopChunk = StringFile_ReadInteger(memFile)
                                StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                                subRem = subRem - 3
                                IF jLoopChunk >= firstOrdChunk THEN restartOrd = jLoopChunk - firstOrdChunk
                            CASE &H04 ' Restart chunk
                                IF subRem < 2 THEN EXIT FOR
                                DIM rstChunk AS _UNSIGNED INTEGER: rstChunk = StringFile_ReadInteger(memFile)
                                subRem = subRem - 2
                                IF rstChunk >= firstOrdChunk THEN restartOrd = rstChunk - firstOrdChunk
                            CASE &H05 ' Channel flip
                                IF subRem < 2 THEN EXIT FOR
                                DIM fCh AS _UNSIGNED _BYTE: fCh = StringFile_ReadByte(memFile)
                                DIM fType AS _UNSIGNED _BYTE: fType = StringFile_ReadByte(memFile)
                                subRem = subRem - 2
                                IF fCh < __PSMLOADER_MAX_CHANNELS THEN
                                    IF fType = 2 THEN
                                        chPan(fCh) = 128
                                        chSurround(fCh) = _TRUE
                                    ELSEIF fType = 4 THEN
                                        chPan(fCh) = 128
                                        chSurround(fCh) = _FALSE
                                    END IF
                                END IF
                            CASE &H06 ' Transpose (no-op in MASI)
                                IF subRem < 1 THEN EXIT FOR
                                StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                                subRem = subRem - 1
                            CASE &H07 ' Default speed
                                IF subRem < 1 THEN EXIT FOR
                                initSpeed = StringFile_ReadByte(memFile)
                                IF initSpeed = 0 THEN initSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
                                subRem = subRem - 1
                            CASE &H08 ' Default tempo
                                IF subRem < 1 THEN EXIT FOR
                                initBPM = StringFile_ReadByte(memFile)
                                IF initBPM = 0 THEN initBPM = __MODPLAYER_SONG_BPM_DEFAULT
                                subRem = subRem - 1
                            CASE &H0C ' Sample map table (6 bytes)
                                IF subRem < 6 THEN EXIT FOR
                                StringFile_Seek memFile, StringFile_GetPosition(memFile) + 6
                                subRem = subRem - 6
                            CASE &H0D ' Channel panning
                                IF subRem < 3 THEN EXIT FOR
                                DIM pCh AS _UNSIGNED _BYTE: pCh = StringFile_ReadByte(memFile)
                                DIM pVal AS _UNSIGNED _BYTE: pVal = StringFile_ReadByte(memFile)
                                DIM pType AS _UNSIGNED _BYTE: pType = StringFile_ReadByte(memFile)
                                subRem = subRem - 3
                                IF pCh < __PSMLOADER_MAX_CHANNELS THEN
                                    IF pType = 0 THEN
                                        chPan(pCh) = pVal XOR &H80
                                        chSurround(pCh) = _FALSE
                                    ELSEIF pType = 2 THEN
                                        chPan(pCh) = 128
                                        chSurround(pCh) = _TRUE
                                    ELSE
                                        chPan(pCh) = 128
                                        chSurround(pCh) = _FALSE
                                    END IF
                                END IF
                            CASE &H0E ' Channel volume
                                IF subRem < 2 THEN EXIT FOR
                                DIM vCh AS _UNSIGNED _BYTE: vCh = StringFile_ReadByte(memFile)
                                DIM vVal AS _UNSIGNED _BYTE: vVal = StringFile_ReadByte(memFile)
                                subRem = subRem - 2
                                IF vCh < __PSMLOADER_MAX_CHANNELS THEN
                                    chVol(vCh) = _CLAMP(_SHR(vVal, 2) + 1, 0, __MODPLAYER_S3M_GLOBAL_VOLUME_MAX)
                                END IF
                            CASE ELSE
                                EXIT FOR
                        END SELECT
                    NEXT sIdx

                CASE "PPAN"
                    DIM ppRem AS LONG: ppRem = subSize
                    DIM pIdx AS LONG: pIdx = 0
                    DO WHILE ppRem >= 2 _ANDALSO pIdx < __PSMLOADER_MAX_CHANNELS
                        DIM ppType AS _UNSIGNED _BYTE: ppType = StringFile_ReadByte(memFile)
                        DIM ppVal AS _UNSIGNED _BYTE: ppVal = StringFile_ReadByte(memFile)
                        ppRem = ppRem - 2
                        IF ppType = 0 THEN
                            chPan(pIdx) = ppVal XOR &H80
                            chSurround(pIdx) = _FALSE
                        ELSEIF ppType = 2 THEN
                            chPan(pIdx) = 128
                            chSurround(pIdx) = _TRUE
                        ELSE
                            chPan(pIdx) = 128
                            chSurround(pIdx) = _FALSE
                        END IF
                        pIdx = pIdx + 1
                    LOOP
            END SELECT

            StringFile_Seek memFile, subStart + subSize
        LOOP
    END IF

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songTitle
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled PSM"
    player.song.format = MODPLAYER_FORMAT_PSM
    player.song.hasVolumeColumn = _TRUE
    IF isSinaria THEN player.song.subtype = "PSMs" ELSE player.song.subtype = "MASI"
    player.song.channels = numChans
    player.song.isStereo = _TRUE
    player.song.instruments = _MAX(numIns, 1)
    player.song.patterns = numPats
    player.song.defaultSpeed = initSpeed
    player.song.speed = initSpeed
    player.song.defaultBPM = initBPM
    player.song.BPM = initBPM
    player.song.pcmMasterGain = 48.0! / 128.0! ' Matches OpenMPT MOD_TYPE_PSM default preamp (48)

    SoftSynth_SetTotalVoices player.synth, numChans
    REDIM player.channel(0 TO numChans - 1) AS __MODPLAYERCHANNEL
    FOR ch = 0 TO numChans - 1
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(ch).defaultPanning = chPan(ch)
        player.channel(ch).panning = chPan(ch)
        player.channel(ch).channelVolume = chVol(ch)
        __MODPlayer_SetChannelPanning player, ch, chPan(ch)
        IF chSurround(ch) THEN SoftSynth_SetVoiceSurround player.synth, ch, _TRUE
    NEXT ch

    ' Load DSMP samples (8-bit delta PCM)
    REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    DIM i AS LONG
    FOR i = 0 TO numIns - 1
        StringFile_Seek memFile, dsmpOfs(i)
        DIM dFlags AS _UNSIGNED _BYTE: dFlags = StringFile_ReadByte(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 8 + idLen ' songname + smpid
        DIM dName AS STRING: dName = StringFile_ReadString(memFile, 31)
        nulPos = INSTR(dName, CHR$(0)): IF nulPos > 0 THEN dName = LEFT$(dName, nulPos - 1)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 10 ' 8 + insno + 1
        DIM dLen AS _UNSIGNED LONG: dLen = StringFile_ReadLong(memFile)
        DIM dLps AS _UNSIGNED LONG: dLps = StringFile_ReadLong(memFile)
        DIM dLpe AS LONG: dLpe = _CAST(LONG, StringFile_ReadLong(memFile))
        IF dLpe < 0 THEN dLpe = 0
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' skip 2
        IF isSinaria THEN StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' finetune byte
        DIM dVol AS _UNSIGNED _BYTE: dVol = _CLAMP((CLNG(_MIN(StringFile_ReadByte(memFile), 127)) + 1) \ 2, 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' skip 4
        DIM dRate AS _UNSIGNED INTEGER: dRate = StringFile_ReadInteger(memFile)
        IF isSinaria THEN
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 16 ' padding
        ELSE
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 21 ' upper 16 bits of c5Freq + 19-byte padding
        END IF

        player.instrument(i).caption = _TRIM$(dName)
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(i).c2Spd = dRate
        IF player.instrument(i).c2Spd = 0 THEN player.instrument(i).c2Spd = 8363
        player.instrument(i).volume = dVol
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).channels = 1
        player.instrument(i).length = dLen

        IF NOT isSinaria _ANDALSO dLpe > 0 THEN dLpe = dLpe + 1

        IF (dFlags AND &H80) <> 0 _ANDALSO dLpe > dLps _ANDALSO dLps < dLen THEN
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(i).loopStart = dLps
            player.instrument(i).loopEnd = _MIN(dLpe, dLen)
        ELSE
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = dLen
        END IF

        DIM avail AS _UNSIGNED LONG: avail = (dsmpOfs(i) + dsmpLen(i)) - StringFile_GetPosition(memFile)
        IF StringFile_GetPosition(memFile) < dsmpOfs(i) + dsmpLen(i) _ANDALSO dLen > 0 THEN
            DIM readLen AS _UNSIGNED LONG: readLen = _MIN(dLen, avail)
            DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
            AudioConv_DecodeDeltaS8 rawSmp
            SoftSynth_LoadSound player.synth, i, rawSmp, 1, 1
            player.instrument(i).length = readLen
            IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
        END IF
    NEXT i

    ' Decode PBOD patterns and record pattern IDs
    DIM patIds(0 TO __PSMLOADER_MAX_PATTERNS - 1) AS STRING
    REDIM player.pattern(0 TO numPats - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO numPats - 1
        StringFile_Seek memFile, pbodOfs(p)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' body size
        patIds(p) = StringFile_ReadString(memFile, idLen)
        DIM pRows AS LONG: pRows = StringFile_ReadInteger(memFile)
        IF pRows < 1 THEN pRows = 64
        IF pRows > 256 THEN pRows = 256
        player.pattern(p).rows = pRows
        REDIM player.pattern(p).note(0 TO pRows - 1, 0 TO numChans - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO pRows - 1
            FOR ch = 0 TO numChans - 1
                player.pattern(p).note(r, ch).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, ch).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT ch
        NEXT r

        DIM patEnd AS _UNSIGNED LONG: patEnd = pbodOfs(p) + pbodLen(p)
        FOR r = 0 TO pRows - 1
            IF StringFile_GetPosition(memFile) + 2 > patEnd THEN EXIT FOR
            DIM rowLen AS LONG: rowLen = CLNG(StringFile_ReadInteger(memFile)) - 2
            DIM rowEnd AS _UNSIGNED LONG: rowEnd = _MIN(StringFile_GetPosition(memFile) + _MAX(rowLen, 0), patEnd)

            DO WHILE rowLen > 1 _ANDALSO StringFile_GetPosition(memFile) + 2 <= rowEnd
                DIM flag AS _UNSIGNED _BYTE: flag = StringFile_ReadByte(memFile)
                DIM pChan AS _UNSIGNED _BYTE: pChan = StringFile_ReadByte(memFile)
                rowLen = rowLen - 2

                DIM validCh AS _BYTE: validCh = (pChan < numChans)
                IF (flag AND &H80) <> 0 _ANDALSO StringFile_GetPosition(memFile) < rowEnd THEN
                    DIM rawNote AS _UNSIGNED _BYTE: rawNote = StringFile_ReadByte(memFile)
                    rowLen = rowLen - 1
                    IF validCh THEN
                        DIM nVal AS LONG
                        IF isSinaria THEN
                            nVal = CLNG(rawNote) + 23
                        ELSE
                            nVal = CLNG(_SHR(rawNote, 4)) * 12 + CLNG(rawNote AND &H0F)
                        END IF
                        player.pattern(p).note(r, pChan).note = _CLAMP(nVal, 0, __MODPLAYER_NOTE_NONE - 1)
                    END IF
                END IF
                IF (flag AND &H40) <> 0 _ANDALSO StringFile_GetPosition(memFile) < rowEnd THEN
                    DIM rawIns AS _UNSIGNED _BYTE: rawIns = StringFile_ReadByte(memFile)
                    rowLen = rowLen - 1
                    IF validCh THEN player.pattern(p).note(r, pChan).instrument = rawIns + 1
                END IF
                IF (flag AND &H20) <> 0 _ANDALSO StringFile_GetPosition(memFile) < rowEnd THEN
                    DIM rawVol AS _UNSIGNED _BYTE: rawVol = StringFile_ReadByte(memFile)
                    rowLen = rowLen - 1
                    IF validCh THEN player.pattern(p).note(r, pChan).volume = _CLAMP((CLNG(_MIN(rawVol, 127)) + 1) \ 2, 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                END IF
                IF (flag AND &H10) <> 0 _ANDALSO StringFile_GetPosition(memFile) + 2 <= rowEnd THEN
                    DIM fxt AS _UNSIGNED _BYTE: fxt = StringFile_ReadByte(memFile)
                    DIM fxp AS _UNSIGNED _BYTE: fxp = StringFile_ReadByte(memFile)
                    rowLen = rowLen - 2
                    IF fxt = &H29 _ANDALSO StringFile_GetPosition(memFile) + 2 <= rowEnd THEN
                        fxp = StringFile_ReadByte(memFile)
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                        rowLen = rowLen - 2
                        IF validCh THEN
                            player.pattern(p).note(r, pChan).effect(0) = __MODPLAYER_FX_SAMPLE_OFFSET
                            player.pattern(p).note(r, pChan).operand(0) = fxp
                        END IF
                    ELSEIF fxt = &H33 _ANDALSO StringFile_GetPosition(memFile) + 1 <= rowEnd THEN
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                        rowLen = rowLen - 1
                        IF validCh THEN
                            player.pattern(p).note(r, pChan).effect(0) = __MODPLAYER_FX_POSITION_JUMP
                            player.pattern(p).note(r, pChan).operand(0) = _SHR(fxp, 1)
                        END IF
                    ELSEIF validCh THEN
                        DIM trFx AS _UNSIGNED _BYTE, trOp AS _UNSIGNED _BYTE
                        __PSMLoader_TranslateEffectIFF fxt, fxp, isSinaria, trFx, trOp
                        player.pattern(p).note(r, pChan).effect(0) = trFx
                        player.pattern(p).note(r, pChan).operand(0) = trOp
                    END IF
                END IF
            LOOP
            StringFile_Seek memFile, rowEnd
        NEXT r
    NEXT p

    ' Resolve order IDs to pattern indices
    IF numOrders = 0 THEN
        player.song.orders = 1
        REDIM player.order(0 TO 0) AS _UNSIGNED INTEGER
        player.order(0) = 0
    ELSE
        REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
        DIM resolvedOrders AS LONG: resolvedOrders = 0
        DIM o AS LONG
        FOR o = 0 TO numOrders - 1
            DIM foundPat AS LONG: foundPat = -1
            FOR p = 0 TO numPats - 1
                IF orderIds(o) = patIds(p) THEN foundPat = p: EXIT FOR
            NEXT p
            IF foundPat < 0 THEN EXIT FOR
            player.order(o) = foundPat
            resolvedOrders = resolvedOrders + 1
        NEXT o
        IF resolvedOrders = 0 THEN
            player.song.orders = 1
            player.order(0) = 0
        ELSE
            player.song.orders = resolvedOrders
        END IF
    END IF
    IF restartOrd < player.song.orders THEN player.song.endJumpOrder = restartOrd

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    __PSMLoader_LoadIFF = _TRUE
END FUNCTION

''' @brief Loads a classic Epic MegaGames MASI 16 ("PSM\xFE") module.
FUNCTION __PSMLoader_LoadMASI16 (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < 96 THEN EXIT FUNCTION
    IF LEFT$(buffer, 3) <> "PSM" _ORELSE ASC(buffer, 4) <> &HFE THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    StringFile_Seek memFile, 4

    DIM songTitle AS STRING: songTitle = StringFile_ReadString(memFile, 60)
    DIM nulPos AS LONG: nulPos = INSTR(songTitle, CHR$(0))
    IF nulPos > 0 THEN songTitle = LEFT$(songTitle, nulPos - 1)
    DIM eofPos AS LONG: eofPos = INSTR(songTitle, CHR$(&H1A))
    IF eofPos > 0 THEN songTitle = LEFT$(songTitle, eofPos - 1)
    songTitle = _TRIM$(songTitle)

    DIM songType AS _UNSIGNED _BYTE: songType = StringFile_ReadByte(memFile)
    DIM songVer AS _UNSIGNED _BYTE: songVer = StringFile_ReadByte(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' patVer
    IF (songType AND &H01) <> 0 THEN EXIT FUNCTION

    DIM initSpeed AS _UNSIGNED _BYTE: initSpeed = StringFile_ReadByte(memFile)
    DIM initBPM AS _UNSIGNED _BYTE: initBPM = StringFile_ReadByte(memFile)
    IF initSpeed = 0 THEN initSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    IF initBPM = 0 THEN initBPM = __MODPLAYER_SONG_BPM_DEFAULT
    DIM masterVol AS _UNSIGNED _BYTE: masterVol = StringFile_ReadByte(memFile)
    IF masterVol = 255 _ORELSE masterVol = 0 THEN masterVol = 48
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' song length
    DIM numOrders AS _UNSIGNED INTEGER: numOrders = StringFile_ReadInteger(memFile)
    DIM numPats AS _UNSIGNED INTEGER: numPats = StringFile_ReadInteger(memFile)
    DIM storedIns AS _UNSIGNED INTEGER: storedIns = StringFile_ReadInteger(memFile)
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' channels to play
    DIM numChans AS _UNSIGNED INTEGER: numChans = StringFile_ReadInteger(memFile)

    IF numOrders = 0 _ORELSE numOrders > __PSMLOADER_MAX_ORDERS _ORELSE numPats = 0 _ORELSE numPats > __PSMLOADER_MAX_PATTERNS THEN EXIT FUNCTION
    IF storedIns > __PSMLOADER_MAX_INSTRUMENTS _ORELSE numChans = 0 _ORELSE numChans > __PSMLOADER_MAX_CHANNELS THEN EXIT FUNCTION

    DIM pOrd AS _UNSIGNED LONG: pOrd = StringFile_ReadLong(memFile)
    DIM pChn AS _UNSIGNED LONG: pChn = StringFile_ReadLong(memFile)
    DIM pPat AS _UNSIGNED LONG: pPat = StringFile_ReadLong(memFile)
    DIM pIns AS _UNSIGNED LONG: pIns = StringFile_ReadLong(memFile)
    IF pOrd + numOrders > fileSize _ORELSE pIns + CLNG(storedIns) * 64 > fileSize _ORELSE pPat > fileSize THEN EXIT FUNCTION

    ' Build sample map (1-based sample number in offset 45..46)
    DIM smpMap(0 TO __PSMLOADER_MAX_INSTRUMENTS - 1) AS _UNSIGNED _BYTE
    DIM numIns AS LONG: numIns = 0
    DIM i AS LONG
    FOR i = 0 TO CLNG(storedIns) - 1
        StringFile_Seek memFile, pIns + CLNG(i) * 64 + 45
        DIM sNum AS LONG: sNum = CLNG(StringFile_ReadInteger(memFile)) - 1
        IF sNum < 0 _ORELSE sNum >= __PSMLOADER_MAX_INSTRUMENTS THEN EXIT FUNCTION
        smpMap(i) = sNum
        IF sNum + 1 > numIns THEN numIns = sNum + 1
    NEXT i

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = songTitle
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled PSM16"
    player.song.format = MODPLAYER_FORMAT_PSM
    player.song.subtype = "PS16"
    player.song.hasVolumeColumn = _TRUE
    player.song.hasSecondaryEffect = _TRUE
    player.song.channels = numChans
    player.song.isStereo = _TRUE
    player.song.instruments = _MAX(numIns, 1)
    player.song.patterns = numPats
    player.song.orders = numOrders
    player.song.defaultSpeed = initSpeed
    player.song.speed = initSpeed
    player.song.defaultBPM = initBPM
    player.song.BPM = initBPM
    player.song.pcmMasterGain = CSNG(masterVol) / 128.0!

    SoftSynth_SetTotalVoices player.synth, numChans
    REDIM player.channel(0 TO numChans - 1) AS __MODPLAYERCHANNEL
    StringFile_Seek memFile, pChn
    DIM ch AS LONG
    FOR ch = 0 TO CLNG(numChans) - 1
        DIM chPan AS _UNSIGNED _BYTE: chPan = 128
        IF StringFile_GetPosition(memFile) < fileSize THEN
            DIM rawPan AS _UNSIGNED _BYTE: rawPan = StringFile_ReadByte(memFile)
            ' PSM16 panning is inverted: 15 = left, 0 = right
            IF rawPan < 16 THEN
                DIM invChPan AS _UNSIGNED _BYTE: invChPan = 15 - rawPan
                chPan = _SHL(invChPan, 4) OR invChPan
            END IF
        END IF
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(ch).defaultPanning = chPan
        player.channel(ch).panning = chPan
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        __MODPlayer_SetChannelPanning player, ch, chPan
    NEXT ch

    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    StringFile_Seek memFile, pOrd
    FOR i = 0 TO CLNG(numOrders) - 1
        player.order(i) = StringFile_ReadByte(memFile)
    NEXT i

    ' Load instruments & deduplicated 8-bit delta samples
    REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    DIM loadedInst(0 TO __PSMLOADER_MAX_INSTRUMENTS - 1) AS _BYTE
    DIM smpOfs(0 TO __PSMLOADER_MAX_INSTRUMENTS - 1) AS _UNSIGNED LONG
    StringFile_Seek memFile, pIns
    FOR i = 0 TO CLNG(storedIns) - 1
        StringFile_Seek memFile, pIns + CLNG(i) * 64 + 13 ' skip filename
        DIM iDesc AS STRING: iDesc = StringFile_ReadString(memFile, 24)
        nulPos = INSTR(iDesc, CHR$(0)): IF nulPos > 0 THEN iDesc = LEFT$(iDesc, nulPos - 1)
        smpOfs(i) = StringFile_ReadLong(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 6 ' mem loc + sample num
        DIM sFlags AS _UNSIGNED _BYTE: sFlags = StringFile_ReadByte(memFile)
        DIM sLen AS _UNSIGNED LONG: sLen = StringFile_ReadLong(memFile)
        DIM sLps AS _UNSIGNED LONG: sLps = StringFile_ReadLong(memFile)
        DIM sLpe AS _UNSIGNED LONG: sLpe = StringFile_ReadLong(memFile)
        DIM sFt AS _UNSIGNED _BYTE: sFt = StringFile_ReadByte(memFile) ' low nibble=MOD finetune, high nibble=transpose (7=center)
        DIM sVol AS _UNSIGNED _BYTE: sVol = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        DIM sC2 AS _UNSIGNED INTEGER: sC2 = StringFile_ReadInteger(memFile)

        DIM dst AS LONG: dst = smpMap(i)
        IF NOT loadedInst(dst) THEN
            loadedInst(dst) = _TRUE
            player.instrument(dst).caption = _TRIM$(iDesc)
            player.instrument(dst).subtype = __MODPLAYER_INSTRUMENT_PCM
            DIM effC2 AS DOUBLE: effC2 = sC2
            IF effC2 <= 0# THEN effC2 = 8363#
            DIM ftSteps AS LONG: ftSteps = CLNG(sFt XOR &H08) - &H78
            IF ftSteps <> 0 THEN effC2 = effC2 * (2# ^ (CDbl(ftSteps) / 192#))
            player.instrument(dst).c2Spd = _CLAMP(CLNG(effC2 + 0.5#), 1, 65535)
            player.instrument(dst).volume = sVol
            player.instrument(dst).bytesPerSample = 1
            player.instrument(dst).channels = 1
            player.instrument(dst).length = sLen
            IF (sFlags AND &H80) <> 0 _ANDALSO sLpe > sLps _ANDALSO sLps < sLen THEN
                IF (sFlags AND &H20) <> 0 THEN
                    player.instrument(dst).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP
                ELSE
                    player.instrument(dst).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
                END IF
                player.instrument(dst).loopStart = sLps
                player.instrument(dst).loopEnd = _MIN(sLpe, sLen)
            ELSE
                player.instrument(dst).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                player.instrument(dst).loopStart = 0
                player.instrument(dst).loopEnd = sLen
            END IF

            IF sLen > 0 _ANDALSO sLen <= 65536 _ANDALSO smpOfs(i) < fileSize THEN
                DIM readLen AS _UNSIGNED LONG: readLen = _MIN(sLen, fileSize - smpOfs(i))
                DIM savedPos AS _UNSIGNED LONG: savedPos = StringFile_GetPosition(memFile)
                StringFile_Seek memFile, smpOfs(i)
                DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
                AudioConv_DecodeDeltaS8 rawSmp
                SoftSynth_LoadSound player.synth, dst, rawSmp, 1, 1
                player.instrument(dst).length = readLen
                IF player.instrument(dst).loopEnd > readLen THEN player.instrument(dst).loopEnd = readLen
                StringFile_Seek memFile, savedPos
            END IF
        END IF
    NEXT i

    ' Decode patterns
    REDIM player.pattern(0 TO numPats - 1) AS __MODPLAYERPATTERN
    StringFile_Seek memFile, pPat
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO CLNG(numPats) - 1
        IF StringFile_GetPosition(memFile) + 4 > fileSize THEN EXIT FUNCTION
        DIM patLen AS LONG: patLen = CLNG(StringFile_ReadInteger(memFile)) - 4
        DIM patEnd AS _UNSIGNED LONG: patEnd = _MIN(StringFile_GetPosition(memFile) + 2 + _MAX(patLen, 0), fileSize)
        DIM pRows AS LONG: pRows = StringFile_ReadByte(memFile)
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1 ' chan count
        IF pRows < 1 _ORELSE pRows > 64 THEN EXIT FUNCTION

        player.pattern(p).rows = pRows
        REDIM player.pattern(p).note(0 TO pRows - 1, 0 TO numChans - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO pRows - 1
            FOR ch = 0 TO CLNG(numChans) - 1
                player.pattern(p).note(r, ch).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, ch).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT ch
        NEXT r

        FOR r = 0 TO pRows - 1
            DO WHILE StringFile_GetPosition(memFile) < patEnd
                DIM b AS _UNSIGNED _BYTE: b = StringFile_ReadByte(memFile)
                IF b = 0 THEN EXIT DO
                DIM pCh AS LONG: pCh = b AND &H0F
                IF pCh >= CLNG(numChans) THEN EXIT FUNCTION
                IF (b AND &H80) <> 0 _ANDALSO StringFile_GetPosition(memFile) + 2 <= patEnd THEN
                    player.pattern(p).note(r, pCh).note = _CLAMP(CLNG(StringFile_ReadByte(memFile)) + 23, 0, __MODPLAYER_NOTE_NONE - 1)
                    player.pattern(p).note(r, pCh).instrument = StringFile_ReadByte(memFile)
                END IF
                IF (b AND &H40) <> 0 _ANDALSO StringFile_GetPosition(memFile) < patEnd THEN
                    player.pattern(p).note(r, pCh).volume = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                END IF
                IF (b AND &H20) <> 0 _ANDALSO StringFile_GetPosition(memFile) + 2 <= patEnd THEN
                    DIM fx AS _UNSIGNED _BYTE: fx = StringFile_ReadByte(memFile)
                    DIM p1 AS _UNSIGNED _BYTE: p1 = StringFile_ReadByte(memFile)
                    DIM p2 AS _UNSIGNED _BYTE: p2 = 0
                    IF fx = 40 _ANDALSO StringFile_GetPosition(memFile) + 2 <= patEnd THEN
                        p2 = StringFile_ReadByte(memFile)
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                    END IF
                    __PSMLoader_TranslateEffect16 fx, p1, p2, player.pattern(p).note(r, pCh)
                END IF
            LOOP
        NEXT r

        StringFile_Seek memFile, patEnd
    NEXT p

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    __PSMLoader_LoadMASI16 = _TRUE
END FUNCTION

''' @brief Parses and loads an Epic MegaGames MASI / Sinaria / MASI 16 (.PSM) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the PSM file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION PSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 4 THEN EXIT FUNCTION
    IF LEFT$(buffer, 4) = "PSM " THEN
        PSMLoader_LoadFromMemory = __PSMLoader_LoadIFF(player, buffer)
    ELSEIF LEFT$(buffer, 3) = "PSM" _ANDALSO ASC(buffer, 4) = &HFE THEN
        PSMLoader_LoadFromMemory = __PSMLoader_LoadMASI16(player, buffer)
    END IF
END FUNCTION

''' @brief Loads an Epic MegaGames MASI (.PSM) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION PSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    PSMLoader_LoadFromDisk = PSMLoader_LoadFromMemory(player, buffer)
END FUNCTION
