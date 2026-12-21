'-----------------------------------------------------------------------------------------------------------------------
' Reality Adlib Tracker (RAD) v1.0 Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'
'$INCLUDE:'../audio/SoftSynth.bi'
'$INCLUDE:'../common/String.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../audio/AudioConv.bi'

CONST __RADLOADER_MAGIC = "RAD by REALiTY!!"
CONST __RADLOADER_VERSION_10 = &H10
CONST __RADLOADER_VERSION_21 = &H21
CONST __RADLOADER_CHANNELS = 9
CONST __RADLOADER_ROWS_PER_PATTERN = 64
CONST __RADLOADER_MAX_INSTRUMENTS = 31
CONST __RADLOADER_MAX_INSTRUMENTS_V2 = 127
CONST __RADLOADER_MAX_PATTERNS = 32
CONST __RADLOADER_MAX_PATTERNS_V2 = 100
CONST __RADLOADER_MAX_ORDERS = 128
CONST __RADLOADER_HEADER_MIN_SIZE = 32

''' @brief Flips RAD v2.1 operator KSL bits (6 and 7) to match real OPL3 hardware ordering.
FUNCTION __RADLoader_FixV21KSL (v AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE
    __RADLoader_FixV21KSL = _SHR(v AND &H80, 1) OR _SHL(v AND &H40, 1) OR (v AND &H3F)
END FUNCTION

''' @brief Returns packed byte count for a RAD v2.1 cell's optional payload bits.
FUNCTION __RADLoader_V21NoteSize (chanDef AS _UNSIGNED _BYTE) AS LONG
    SELECT CASE _SHR(chanDef, 4) AND 7
        CASE 1: __RADLoader_V21NoteSize = 2
        CASE 2: __RADLoader_V21NoteSize = 1
        CASE 3: __RADLoader_V21NoteSize = 3
        CASE 4: __RADLoader_V21NoteSize = 1
        CASE 5: __RADLoader_V21NoteSize = 3
        CASE 6: __RADLoader_V21NoteSize = 2
        CASE 7: __RADLoader_V21NoteSize = 4
        CASE ELSE: __RADLoader_V21NoteSize = 0
    END SELECT
END FUNCTION

''' @brief Validates a RAD v2.1 packed pattern or riff block starting at 1-based offset pos (pointing to 16-bit size).
FUNCTION __RADLoader_CheckV21Pattern (buffer AS STRING, curPos AS _UNSIGNED LONG, endPos AS _UNSIGNED LONG, isRiff AS _BYTE, outStart AS _UNSIGNED LONG, outLen AS _UNSIGNED LONG) AS _BYTE
    IF curPos + 1 > endPos THEN EXIT FUNCTION
    DIM pattSize AS _UNSIGNED LONG
    pattSize = CLNG(ASC(buffer, curPos)) OR _SHL(CLNG(ASC(buffer, curPos + 1)), 8)
    curPos = curPos + 2
    outStart = curPos
    outLen = pattSize

    DIM pe AS _UNSIGNED LONG: pe = curPos + pattSize
    IF pe > endPos + 1 THEN EXIT FUNCTION

    DIM lineDef AS _UNSIGNED _BYTE, chanDef AS _UNSIGNED _BYTE
    DO
        IF curPos >= pe THEN EXIT FUNCTION
        lineDef = ASC(buffer, curPos): curPos = curPos + 1
        IF (lineDef AND &H7F) >= __RADLOADER_ROWS_PER_PATTERN THEN EXIT FUNCTION

        DO
            IF curPos >= pe THEN EXIT FUNCTION
            chanDef = ASC(buffer, curPos): curPos = curPos + 1
            IF NOT isRiff _ANDALSO (chanDef AND &H0F) >= __RADLOADER_CHANNELS THEN EXIT FUNCTION

            IF (chanDef AND &H40) <> 0 THEN
                IF curPos >= pe THEN EXIT FUNCTION
                DIM noteByte AS _UNSIGNED _BYTE: noteByte = ASC(buffer, curPos) AND &H0F
                curPos = curPos + 1
                IF noteByte = 0 _ORELSE noteByte = 13 _ORELSE noteByte = 14 THEN EXIT FUNCTION
            END IF

            IF (chanDef AND &H20) <> 0 THEN
                IF curPos >= pe THEN EXIT FUNCTION
                DIM instByte AS _UNSIGNED _BYTE: instByte = ASC(buffer, curPos)
                curPos = curPos + 1
                IF instByte = 0 _ORELSE instByte >= 128 THEN EXIT FUNCTION
            END IF

            IF (chanDef AND &H10) <> 0 THEN
                IF curPos + 1 >= pe THEN EXIT FUNCTION
                DIM fxByte AS _UNSIGNED _BYTE: fxByte = ASC(buffer, curPos)
                DIM prmByte AS _UNSIGNED _BYTE: prmByte = ASC(buffer, curPos + 1)
                curPos = curPos + 2
                IF fxByte > 31 _ORELSE prmByte > 99 THEN EXIT FUNCTION
            END IF
        LOOP WHILE (chanDef AND &H80) = 0
    LOOP WHILE (lineDef AND &H80) = 0

    IF curPos <> pe THEN EXIT FUNCTION
    __RADLoader_CheckV21Pattern = _TRUE
END FUNCTION

''' @brief Parses and loads a Reality Adlib Tracker (RAD) v2.1 (file format 0x21) OPL3 module.
FUNCTION __RADLoader_LoadV21 (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileLen AS _UNSIGNED LONG: fileLen = LEN(buffer)
    IF fileLen < 20 THEN EXIT FUNCTION

    DIM curPos AS _UNSIGNED LONG: curPos = 18 ' 1-based offset right after 16-byte magic + 0x21 version byte
    DIM flags AS _UNSIGNED _BYTE: flags = ASC(buffer, curPos): curPos = curPos + 1
    IF (flags AND &H80) <> 0 THEN EXIT FUNCTION

    DIM spd AS _UNSIGNED _BYTE: spd = flags AND &H1F
    IF spd = 0 THEN spd = __MODPLAYER_SONG_SPEED_DEFAULT

    DIM songBPM AS _UNSIGNED INTEGER: songBPM = 125
    DIM hertz AS INTEGER: hertz = 50
    IF (flags AND &H20) <> 0 THEN
        IF curPos + 1 > fileLen THEN EXIT FUNCTION
        songBPM = CLNG(ASC(buffer, curPos)) OR _SHL(CLNG(ASC(buffer, curPos + 1)), 8)
        curPos = curPos + 2
        IF songBPM < 46 _ORELSE songBPM > 300 THEN EXIT FUNCTION
        hertz = (CLNG(songBPM) * 2) \ 5
    END IF
    IF (flags AND &H40) <> 0 THEN
        hertz = 18
        songBPM = 46
    END IF
    IF hertz <= 0 THEN EXIT FUNCTION

    ' Read null-terminated description
    DIM descStr AS STRING
    DIM descClosed AS _BYTE: descClosed = _FALSE
    DO WHILE curPos <= fileLen
        DIM db AS _UNSIGNED _BYTE: db = ASC(buffer, curPos): curPos = curPos + 1
        IF db = 0 THEN
            descClosed = _TRUE
            EXIT DO
        END IF
        IF db = 10 THEN
            IF LEN(descStr) = 0 _ORELSE RIGHT$(descStr, 1) <> _CHR_CR THEN descStr = descStr + _STR_CRLF ELSE descStr = descStr + _STR_LF
        ELSEIF db = 1 THEN
            descStr = descStr + _STR_CRLF
        ELSE
            descStr = descStr + CHR$(db)
        END IF
    LOOP
    IF NOT descClosed THEN EXIT FUNCTION

    ' Validate & parse instruments first before mutating player state
    DIM tmpInst(0 TO __RADLOADER_MAX_INSTRUMENTS_V2 - 1) AS __MODPlayerRADv2Inst
    DIM tmpInstName(0 TO __RADLOADER_MAX_INSTRUMENTS_V2 - 1) AS STRING
    DIM instCount AS LONG: instCount = 0
    DIM lastInst AS _UNSIGNED _BYTE: lastInst = 0
    DIM i AS LONG, j AS LONG, dummyStart AS _UNSIGNED LONG, dummyLen AS _UNSIGNED LONG

    DO
        IF curPos > fileLen THEN EXIT FUNCTION
        DIM instNum AS _UNSIGNED _BYTE: instNum = ASC(buffer, curPos): curPos = curPos + 1
        IF instNum = 0 THEN EXIT DO
        IF instNum > __RADLOADER_MAX_INSTRUMENTS_V2 _ORELSE instNum <= lastInst THEN EXIT FUNCTION
        lastInst = instNum

        IF curPos > fileLen THEN EXIT FUNCTION
        DIM nameLen AS _UNSIGNED _BYTE: nameLen = ASC(buffer, curPos): curPos = curPos + 1
        IF curPos + nameLen > fileLen + 1 THEN EXIT FUNCTION
        DIM instName AS STRING
        IF nameLen > 0 THEN instName = MID$(buffer, curPos, nameLen)
        curPos = curPos + nameLen

        IF curPos > fileLen THEN EXIT FUNCTION
        DIM algByte AS _UNSIGNED _BYTE: algByte = ASC(buffer, curPos): curPos = curPos + 1
        DIM algVal AS _UNSIGNED _BYTE: algVal = algByte AND 7
        DIM iIdx AS LONG: iIdx = CLNG(instNum) - 1
        IF instNum > instCount THEN instCount = instNum

        tmpInstName(iIdx) = String_MakePrintable(instName)
        tmpInst(iIdx).algorithm = algVal
        tmpInst(iIdx).panning0 = _SHR(algByte, 3) AND 3
        tmpInst(iIdx).panning1 = _SHR(algByte, 5) AND 3

        IF algVal = 7 THEN
            ' MIDI instrument (skip 6 bytes after algorithm byte)
            IF curPos + 5 > fileLen THEN EXIT FUNCTION
            IF _SHR(ASC(buffer, curPos + 1), 4) <> 0 THEN EXIT FUNCTION
            curPos = curPos + 6
        ELSE
            IF curPos + 22 > fileLen THEN EXIT FUNCTION
            DIM fbByte AS _UNSIGNED _BYTE: fbByte = ASC(buffer, curPos): curPos = curPos + 1
            tmpInst(iIdx).feedback0 = fbByte AND 15
            tmpInst(iIdx).feedback1 = _SHR(fbByte, 4)

            DIM dtByte AS _UNSIGNED _BYTE: dtByte = ASC(buffer, curPos): curPos = curPos + 1
            tmpInst(iIdx).detune = _SHR(dtByte, 4)
            tmpInst(iIdx).riffSpeed = dtByte AND 15

            tmpInst(iIdx).volume = ASC(buffer, curPos): curPos = curPos + 1

            FOR i = 0 TO 3
                tmpInst(iIdx).ops(i, 0) = ASC(buffer, curPos)
                tmpInst(iIdx).ops(i, 1) = __RADLoader_FixV21KSL(ASC(buffer, curPos + 1))
                tmpInst(iIdx).ops(i, 2) = ASC(buffer, curPos + 2)
                tmpInst(iIdx).ops(i, 3) = ASC(buffer, curPos + 3)
                tmpInst(iIdx).ops(i, 4) = ASC(buffer, curPos + 4)
                curPos = curPos + 5
            NEXT i
        END IF

        IF (algByte AND &H80) <> 0 THEN
            IF NOT __RADLoader_CheckV21Pattern(buffer, curPos, fileLen, _FALSE, dummyStart, dummyLen) THEN EXIT FUNCTION
            tmpInst(iIdx).riffOff = dummyStart
            tmpInst(iIdx).riffLen = dummyLen
        END IF
    LOOP

    ' Parse order list
    IF curPos > fileLen THEN EXIT FUNCTION
    DIM orderSize AS _UNSIGNED _BYTE: orderSize = ASC(buffer, curPos): curPos = curPos + 1
    IF orderSize = 0 _ORELSE orderSize > __RADLOADER_MAX_ORDERS THEN EXIT FUNCTION
    IF curPos + orderSize > fileLen + 1 THEN EXIT FUNCTION
    DIM orderOff AS _UNSIGNED LONG: orderOff = curPos

    DIM rawOrder(0 TO 127) AS _UNSIGNED _BYTE
    DIM maxPat AS LONG: maxPat = 0
    FOR i = 0 TO CLNG(orderSize) - 1
        rawOrder(i) = ASC(buffer, curPos): curPos = curPos + 1
        IF (rawOrder(i) AND &H80) <> 0 THEN
            IF (rawOrder(i) AND &H7F) >= orderSize THEN EXIT FUNCTION
        ELSE
            IF rawOrder(i) >= __RADLOADER_MAX_PATTERNS_V2 THEN EXIT FUNCTION
            IF rawOrder(i) >= maxPat THEN maxPat = CLNG(rawOrder(i)) + 1
        END IF
    NEXT i

    ' Parse sparse tracks (0..99, terminated by 0xFF)
    DIM tmpTrkOff(0 TO 99) AS _UNSIGNED LONG
    DIM tmpTrkLen(0 TO 99) AS _UNSIGNED LONG
    DO
        IF curPos > fileLen THEN EXIT FUNCTION
        DIM trkNum AS _UNSIGNED _BYTE: trkNum = ASC(buffer, curPos): curPos = curPos + 1
        IF trkNum = &HFF THEN EXIT DO
        IF trkNum >= __RADLOADER_MAX_PATTERNS_V2 THEN EXIT FUNCTION
        IF NOT __RADLoader_CheckV21Pattern(buffer, curPos, fileLen, _FALSE, dummyStart, dummyLen) THEN EXIT FUNCTION
        tmpTrkOff(trkNum) = dummyStart
        tmpTrkLen(trkNum) = dummyLen
        IF trkNum >= maxPat THEN maxPat = CLNG(trkNum) + 1
    LOOP

    ' Parse sparse channel riffs ((riffNum << 4) | chanNum, terminated by 0xFF)
    DIM tmpRiffOff(0 TO 9, 0 TO 9) AS _UNSIGNED LONG
    DIM tmpRiffLen(0 TO 9, 0 TO 9) AS _UNSIGNED LONG
    DO
        IF curPos > fileLen THEN EXIT FUNCTION
        DIM riffId AS _UNSIGNED _BYTE: riffId = ASC(buffer, curPos): curPos = curPos + 1
        IF riffId = &HFF THEN EXIT DO
        DIM riffPatt AS _UNSIGNED _BYTE: riffPatt = _SHR(riffId, 4)
        DIM riffChan AS _UNSIGNED _BYTE: riffChan = riffId AND 15
        IF riffPatt > 9 _ORELSE riffChan = 0 _ORELSE riffChan > 9 THEN EXIT FUNCTION
        IF NOT __RADLoader_CheckV21Pattern(buffer, curPos, fileLen, _TRUE, dummyStart, dummyLen) THEN EXIT FUNCTION
        tmpRiffOff(riffPatt, riffChan - 1) = dummyStart
        tmpRiffLen(riffPatt, riffChan - 1) = dummyLen
    LOOP

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.comment = descStr
    DIM firstLine AS STRING: firstLine = descStr
    DIM crPos AS LONG: crPos = INSTR(firstLine, _CHR_CR)
    IF crPos > 0 THEN firstLine = LEFT$(firstLine, crPos - 1)
    crPos = INSTR(firstLine, _STR_LF)
    IF crPos > 0 THEN firstLine = LEFT$(firstLine, crPos - 1)
    player.song.caption = _TRIM$(firstLine)
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled RAD2"

    player.song.format = MODPLAYER_FORMAT_RAD
    player.song.subtype = "RAD2"
    player.song.isRADv2 = _TRUE
    player.song.hasVolumeColumn = _TRUE
    player.song.hasRiffs = _TRUE
    player.song.isStereo = _TRUE
    player.song.hasFMChannels = _TRUE
    player.song.usesOPL3Waveforms = _TRUE
    player.song.channels = __RADLOADER_CHANNELS
    player.song.orders = orderSize
    player.song.endJumpOrder = 0
    player.song.defaultSpeed = spd
    player.song.speed = spd
    player.song.defaultBPM = songBPM
    player.song.BPM = songBPM
    player.song.pcmMasterGain = 1.0!
    player.song.fmMasterGain = 1.0!
    player.song.globalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX

    ' Populate RADv2 runtime state
    player.radv2.active = _TRUE
    player.radv2.rawData = buffer
    player.radv2.orderOff = orderOff
    player.radv2.orderSize = orderSize
    player.radv2.hertz = hertz
    player.radv2.speed = spd
    player.radv2.masterVol = 64
    FOR i = 0 TO 126
        player.radv2.inst(i) = tmpInst(i)
    NEXT i
    FOR i = 0 TO 99
        player.radv2.trackOff(i) = tmpTrkOff(i)
        player.radv2.trackLen(i) = tmpTrkLen(i)
    NEXT i
    FOR i = 0 TO 9
        FOR j = 0 TO 9
            player.radv2.riffOff(i, j) = tmpRiffOff(i, j)
            player.radv2.riffLen(i, j) = tmpRiffLen(i, j)
        NEXT j
    NEXT i

    ' Populate UI channel metadata
    SoftSynth_SetTotalVoices player.synth, __RADLOADER_CHANNELS
    REDIM player.channel(0 TO __RADLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    FOR i = 0 TO __RADLOADER_CHANNELS - 1
        player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.channel(i).oplChannel = i
        player.channel(i).panning = 128
        player.channel(i).defaultPanning = 128
        player.channel(i).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(i).volume = 0
    NEXT i

    ' Populate UI instrument metadata
    IF instCount < 1 THEN instCount = 1
    player.song.instruments = instCount
    REDIM player.instrument(0 TO instCount - 1) AS __MODPLAYERINSTRUMENT
    FOR i = 0 TO instCount - 1
        IF LEN(tmpInstName(i)) > 0 THEN
            player.instrument(i).caption = tmpInstName(i)
        ELSEIF tmpInst(i).algorithm = 7 THEN
            player.instrument(i).caption = "MIDI Instrument" + STR$(i + 1)
        ELSE
            player.instrument(i).caption = "OPL3 Instrument" + STR$(i + 1)
        END IF
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.instrument(i).c2Spd = 8363
        player.instrument(i).channels = 1
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).volume = _CLAMP(tmpInst(i).volume, 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        ' Mirror carrier/modulator operator 0 & 1 into adlib() for inspector display
        player.instrument(i).adlib(0) = tmpInst(i).ops(1, 0)
        player.instrument(i).adlib(1) = tmpInst(i).ops(0, 0)
        player.instrument(i).adlib(2) = tmpInst(i).ops(1, 1)
        player.instrument(i).adlib(3) = tmpInst(i).ops(0, 1)
        player.instrument(i).adlib(4) = tmpInst(i).ops(1, 2)
        player.instrument(i).adlib(5) = tmpInst(i).ops(0, 2)
        player.instrument(i).adlib(6) = tmpInst(i).ops(1, 3)
        player.instrument(i).adlib(7) = tmpInst(i).ops(0, 3)
        player.instrument(i).adlib(8) = tmpInst(i).ops(1, 4)
        player.instrument(i).adlib(9) = tmpInst(i).ops(0, 4)
        player.instrument(i).adlib(10) = _SHL(tmpInst(i).feedback0 AND 7, 1) OR (tmpInst(i).algorithm AND 1)
    NEXT i

    ' Populate UI order list
    REDIM player.order(0 TO CLNG(orderSize) - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO CLNG(orderSize) - 1
        IF (rawOrder(i) AND &H80) <> 0 THEN
            player.song.endJumpOrder = rawOrder(i) AND &H7F
            player.order(i) = __MODPLAYER_PATTERN_END
        ELSE
            player.order(i) = rawOrder(i)
        END IF
    NEXT i

    ' Unpack main tracks into player.pattern() for tracker UI display
    IF maxPat < 1 THEN maxPat = 1
    player.song.patterns = maxPat
    REDIM player.pattern(0 TO maxPat - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, rInit AS LONG, cInit AS LONG
    DIM lastChanInst(0 TO 8) AS _UNSIGNED _BYTE
    FOR p = 0 TO maxPat - 1
        player.pattern(p).rows = __RADLOADER_ROWS_PER_PATTERN
        REDIM player.pattern(p).note(0 TO __RADLOADER_ROWS_PER_PATTERN - 1, 0 TO __RADLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR rInit = 0 TO __RADLOADER_ROWS_PER_PATTERN - 1
            FOR cInit = 0 TO __RADLOADER_CHANNELS - 1
                player.pattern(p).note(rInit, cInit).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(rInit, cInit).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT cInit
        NEXT rInit

        IF tmpTrkOff(p) > 0 _ANDALSO tmpTrkLen(p) > 0 THEN
            DIM tp AS _UNSIGNED LONG: tp = tmpTrkOff(p)
            DIM te AS _UNSIGNED LONG: te = tp + tmpTrkLen(p)
            DIM lastLine AS _BYTE: lastLine = _FALSE
            FOR i = 0 TO 8: lastChanInst(i) = 0: NEXT i
            DO WHILE tp < te
                DIM lDef AS _UNSIGNED _BYTE: lDef = ASC(buffer, tp): tp = tp + 1
                DIM rNum AS _UNSIGNED _BYTE: rNum = lDef AND &H7F
                lastLine = ((lDef AND &H80) <> 0)
                DIM lastCell AS _BYTE: lastCell = _FALSE
                DO WHILE tp < te
                    DIM cDef AS _UNSIGNED _BYTE: cDef = ASC(buffer, tp): tp = tp + 1
                    DIM chNum AS _UNSIGNED _BYTE: chNum = cDef AND &H0F
                    lastCell = ((cDef AND &H80) <> 0)
                    DIM cellNote AS _UNSIGNED _BYTE: cellNote = 0
                    DIM cellOct AS _UNSIGNED _BYTE: cellOct = 0
                    DIM cellInst AS _UNSIGNED _BYTE: cellInst = 0
                    DIM cellFx AS _UNSIGNED _BYTE: cellFx = 0
                    DIM cellPrm AS _UNSIGNED _BYTE: cellPrm = 0
                    IF (cDef AND &H40) <> 0 THEN
                        DIM nb AS _UNSIGNED _BYTE: nb = ASC(buffer, tp): tp = tp + 1
                        IF (nb AND &H80) <> 0 _ANDALSO chNum < 9 THEN cellInst = lastChanInst(chNum)
                        nb = nb AND &H7F
                        cellNote = nb AND 15
                        cellOct = _SHR(nb, 4)
                    END IF
                    IF (cDef AND &H20) <> 0 THEN
                        cellInst = ASC(buffer, tp): tp = tp + 1
                        IF chNum < 9 THEN lastChanInst(chNum) = cellInst
                    END IF
                    IF (cDef AND &H10) <> 0 THEN
                        cellFx = ASC(buffer, tp)
                        cellPrm = ASC(buffer, tp + 1)
                        tp = tp + 2
                    END IF
                    IF chNum < __RADLOADER_CHANNELS _ANDALSO rNum < __RADLOADER_ROWS_PER_PATTERN THEN
                        IF cellNote = 15 THEN
                            player.pattern(p).note(rNum, chNum).note = __MODPLAYER_NOTE_KEY_OFF
                        ELSEIF cellNote >= 1 _ANDALSO cellNote <= 11 THEN
                            player.pattern(p).note(rNum, chNum).note = cellOct * 12 + cellNote
                        ELSEIF cellNote = 12 THEN
                            player.pattern(p).note(rNum, chNum).note = (cellOct + 1) * 12
                        END IF
                        IF cellInst > 0 THEN player.pattern(p).note(rNum, chNum).instrument = cellInst
                        SELECT CASE cellFx
                            CASE &H1: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_UP: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE &H2: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_DOWN: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE &H3: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_PORTAMENTO: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE &H5: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE &HA: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE &HC: player.pattern(p).note(rNum, chNum).volume = _CLAMP(cellPrm, 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                            CASE &HD: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_PATTERN_BREAK: player.pattern(p).note(rNum, chNum).operand(0) = _SHL(cellPrm \ 10, 4) OR (cellPrm MOD 10)
                            CASE &HF: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_SPEED: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 18: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_IGNORE_TRANS: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 22: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_MULT: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 27: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_RIFF: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 29: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_TRANS_RIFF: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 30: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_FEEDBACK: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                            CASE 31: player.pattern(p).note(rNum, chNum).effect(0) = __MODPLAYER_FX_RAD_OP_VOL: player.pattern(p).note(rNum, chNum).operand(0) = cellPrm
                        END SELECT
                    END IF
                    IF lastCell THEN EXIT DO
                LOOP
                IF lastLine THEN EXIT DO
            LOOP
        END IF
    NEXT p

    player.initialized = _TRUE
    __RADLoader_LoadV21 = _TRUE
END FUNCTION

''' @brief Parses and loads a Reality Adlib Tracker (RAD) v1.0 or v2.1 module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the RAD file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION RADLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    IF StringFile_GetSize(memFile) < __RADLOADER_HEADER_MIN_SIZE THEN EXIT FUNCTION

    DIM magic AS STRING: magic = StringFile_ReadString(memFile, 16)
    IF magic <> __RADLOADER_MAGIC THEN EXIT FUNCTION

    DIM version AS _UNSIGNED _BYTE: version = StringFile_ReadByte(memFile)
    IF version = __RADLOADER_VERSION_21 THEN
        RADLoader_LoadFromMemory = __RADLoader_LoadV21(player, buffer)
        EXIT FUNCTION
    END IF
    IF version <> __RADLOADER_VERSION_10 THEN EXIT FUNCTION

    DIM flags AS _UNSIGNED _BYTE: flags = StringFile_ReadByte(memFile)
    DIM spd AS _UNSIGNED _BYTE: spd = flags AND &H1F
    IF spd = 0 THEN spd = __MODPLAYER_SONG_SPEED_DEFAULT

    DIM isSlowTimer AS _BYTE: isSlowTimer = ((flags AND &H40) <> 0)
    DIM songBPM AS _UNSIGNED INTEGER
    IF isSlowTimer THEN
        songBPM = 46 ' ~18.2 Hz slow-timer
    ELSE
        songBPM = 125 ' 50 Hz standard timer
    END IF

    ' Read description string if flag bit 7 is set
    DIM descStr AS STRING
    IF (flags AND &H80) <> 0 THEN
        DO UNTIL StringFile_IsEOF(memFile)
            DIM chByte AS _UNSIGNED _BYTE: chByte = StringFile_ReadByte(memFile)
            IF chByte = 0 THEN EXIT DO
            IF chByte = 1 THEN
                descStr = descStr + _STR_CRLF
            ELSEIF chByte >= 2 _ANDALSO chByte <= 31 THEN
                descStr = descStr + SPACE$(chByte)
            ELSE
                descStr = descStr + CHR$(chByte)
            END IF
        LOOP
    END IF

    ' Initialize synth and song state
    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.comment = descStr
    DIM firstLine AS STRING: firstLine = descStr
    DIM crlfPos AS LONG: crlfPos = INSTR(firstLine, _CHR_CR)
    IF crlfPos > 0 THEN firstLine = LEFT$(firstLine, crlfPos - 1)
    crlfPos = INSTR(firstLine, _STR_LF)
    IF crlfPos > 0 THEN firstLine = LEFT$(firstLine, crlfPos - 1)
    player.song.caption = _TRIM$(firstLine)

    ' Setup channels
    player.song.channels = __RADLOADER_CHANNELS
    REDIM player.channel(0 TO __RADLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    SoftSynth_SetTotalVoices player.synth, __RADLOADER_CHANNELS

    ' Read instruments
    player.song.instruments = 0
    REDIM player.instrument(0 TO __RADLOADER_MAX_INSTRUMENTS - 1) AS __MODPLAYERINSTRUMENT
    DO
        IF StringFile_IsEOF(memFile) THEN EXIT FUNCTION
        DIM instNum AS _UNSIGNED _BYTE: instNum = StringFile_ReadByte(memFile)
        IF instNum = 0 THEN EXIT DO
        IF instNum > __RADLOADER_MAX_INSTRUMENTS THEN EXIT FUNCTION
        IF StringFile_GetPosition(memFile) + 11 > StringFile_GetSize(memFile) THEN EXIT FUNCTION

        DIM c_flags AS _UNSIGNED _BYTE: c_flags = StringFile_ReadByte(memFile)
        DIM m_flags AS _UNSIGNED _BYTE: m_flags = StringFile_ReadByte(memFile)
        DIM c_ksl_vol AS _UNSIGNED _BYTE: c_ksl_vol = StringFile_ReadByte(memFile)
        DIM m_ksl_vol AS _UNSIGNED _BYTE: m_ksl_vol = StringFile_ReadByte(memFile)
        DIM c_ad AS _UNSIGNED _BYTE: c_ad = StringFile_ReadByte(memFile)
        DIM m_ad AS _UNSIGNED _BYTE: m_ad = StringFile_ReadByte(memFile)
        DIM c_sr AS _UNSIGNED _BYTE: c_sr = StringFile_ReadByte(memFile)
        DIM m_sr AS _UNSIGNED _BYTE: m_sr = StringFile_ReadByte(memFile)
        DIM fb_alg AS _UNSIGNED _BYTE: fb_alg = StringFile_ReadByte(memFile)
        DIM c_wave AS _UNSIGNED _BYTE: c_wave = StringFile_ReadByte(memFile)
        DIM m_wave AS _UNSIGNED _BYTE: m_wave = StringFile_ReadByte(memFile)

        DIM instIdx AS LONG: instIdx = CLNG(instNum) - 1
        IF instIdx >= player.song.instruments THEN player.song.instruments = instIdx + 1

        player.instrument(instIdx).caption = "AdLib Instrument" + STR$(instNum)
        player.instrument(instIdx).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.instrument(instIdx).c2Spd = 8363
        player.instrument(instIdx).channels = 1
        player.instrument(instIdx).bytesPerSample = 1
        player.instrument(instIdx).volume = _CLAMP(63 - (c_ksl_vol AND 63), 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)

        ' Map HSC/RAD registers to standard S3M adlib() format
        player.instrument(instIdx).adlib(0) = m_flags
        player.instrument(instIdx).adlib(1) = c_flags
        player.instrument(instIdx).adlib(2) = m_ksl_vol
        player.instrument(instIdx).adlib(3) = c_ksl_vol
        player.instrument(instIdx).adlib(4) = m_ad
        player.instrument(instIdx).adlib(5) = c_ad
        player.instrument(instIdx).adlib(6) = m_sr
        player.instrument(instIdx).adlib(7) = c_sr
        player.instrument(instIdx).adlib(8) = m_wave
        player.instrument(instIdx).adlib(9) = c_wave
        player.instrument(instIdx).adlib(10) = fb_alg
        player.instrument(instIdx).adlib(11) = 0
    LOOP

    IF player.song.instruments > 0 THEN
        REDIM _PRESERVE player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    ELSE
        player.song.instruments = 1
        REDIM player.instrument(0 TO 0) AS __MODPLAYERINSTRUMENT
    END IF

    ' Read orders
    IF StringFile_IsEOF(memFile) THEN EXIT FUNCTION
    DIM numOrders AS _UNSIGNED _BYTE: numOrders = StringFile_ReadByte(memFile)
    IF numOrders = 0 _ORELSE numOrders > __RADLOADER_MAX_ORDERS THEN EXIT FUNCTION
    IF StringFile_GetPosition(memFile) + numOrders > StringFile_GetSize(memFile) THEN EXIT FUNCTION

    player.song.orders = numOrders
    player.song.endJumpOrder = 0
    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER

    DIM rawOrder(0 TO 127) AS _UNSIGNED _BYTE
    DIM patternUsed(0 TO 31) AS _BYTE
    DIM o AS LONG
    FOR o = 0 TO numOrders - 1
        rawOrder(o) = StringFile_ReadByte(memFile)
    NEXT o

    DIM maxPatNum AS LONG
    FOR o = 0 TO numOrders - 1
        DIM oVal AS _UNSIGNED _BYTE: oVal = rawOrder(o)
        IF (oVal AND &H80) <> 0 THEN
            DIM targetOrder AS _UNSIGNED _BYTE: targetOrder = oVal AND &H7F
            IF targetOrder >= numOrders THEN targetOrder = 0
            player.song.endJumpOrder = targetOrder
            player.order(o) = __MODPLAYER_PATTERN_END
        ELSE
            IF oVal < __RADLOADER_MAX_PATTERNS THEN
                player.order(o) = oVal
                patternUsed(oVal) = _TRUE
                IF oVal >= maxPatNum THEN maxPatNum = oVal + 1
            ELSE
                player.order(o) = __MODPLAYER_PATTERN_MARKER
            END IF
        END IF
    NEXT o

    ' Read pattern offsets
    IF StringFile_GetPosition(memFile) + 64 > StringFile_GetSize(memFile) THEN EXIT FUNCTION
    DIM pattOffset(0 TO 31) AS _UNSIGNED INTEGER
    DIM pIdx AS LONG
    FOR pIdx = 0 TO 31
        DIM pOff AS _UNSIGNED INTEGER: pOff = StringFile_ReadInteger(memFile)
        IF patternUsed(pIdx) _ANDALSO pOff > 0 _ANDALSO pOff < StringFile_GetSize(memFile) THEN
            pattOffset(pIdx) = pOff
            IF pIdx >= maxPatNum THEN maxPatNum = pIdx + 1
        ELSE
            pattOffset(pIdx) = 0
        END IF
    NEXT pIdx

    player.song.patterns = maxPatNum
    IF player.song.patterns = 0 THEN player.song.patterns = 1
    REDIM player.pattern(0 TO player.song.patterns - 1) AS __MODPLAYERPATTERN

    ' Unpack patterns
    DIM p AS LONG
    FOR p = 0 TO player.song.patterns - 1
        player.pattern(p).rows = __RADLOADER_ROWS_PER_PATTERN
        REDIM player.pattern(p).note(0 TO __RADLOADER_ROWS_PER_PATTERN - 1, 0 TO __RADLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        DIM rInit AS LONG, cInit AS LONG
        FOR rInit = 0 TO __RADLOADER_ROWS_PER_PATTERN - 1
            FOR cInit = 0 TO __RADLOADER_CHANNELS - 1
                player.pattern(p).note(rInit, cInit).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(rInit, cInit).instrument = 0
                player.pattern(p).note(rInit, cInit).volume = __MODPLAYER_NOTE_NO_VOLUME
                player.pattern(p).note(rInit, cInit).effect(0) = 0
                player.pattern(p).note(rInit, cInit).operand(0) = 0
            NEXT cInit
        NEXT rInit

        IF pattOffset(p) > 0 THEN
            StringFile_Seek memFile, pattOffset(p)
            DIM lastLine AS _BYTE: lastLine = _FALSE
            DO
                IF StringFile_IsEOF(memFile) THEN EXIT DO
                DIM lineByte AS _UNSIGNED _BYTE: lineByte = StringFile_ReadByte(memFile)
                DIM rowNum AS _UNSIGNED _BYTE: rowNum = lineByte AND &H7F
                IF (lineByte AND &H80) <> 0 THEN lastLine = _TRUE
                IF rowNum >= __RADLOADER_ROWS_PER_PATTERN THEN EXIT DO

                DIM lastNote AS _BYTE: lastNote = _FALSE
                DO
                    IF StringFile_GetPosition(memFile) + 3 > StringFile_GetSize(memFile) THEN EXIT DO
                    DIM chanByte AS _UNSIGNED _BYTE: chanByte = StringFile_ReadByte(memFile)
                    DIM chanNum AS _UNSIGNED _BYTE: chanNum = chanByte AND &H7F
                    IF (chanByte AND &H80) <> 0 THEN lastNote = _TRUE

                    DIM b1 AS _UNSIGNED _BYTE: b1 = StringFile_ReadByte(memFile)
                    DIM b2 AS _UNSIGNED _BYTE: b2 = StringFile_ReadByte(memFile)

                    DIM noteNum AS _UNSIGNED _BYTE: noteNum = b1 AND &H0F
                    DIM octNum AS _UNSIGNED _BYTE: octNum = _SHR(b1 AND &H70, 4)
                    DIM cellInstNum AS _UNSIGNED _BYTE: cellInstNum = _SHR(b1 AND &H80, 3) OR _SHR(b2 AND &HF0, 4)
                    DIM fxNum AS _UNSIGNED _BYTE: fxNum = b2 AND &H0F
                    DIM fxParam AS _UNSIGNED _BYTE: fxParam = 0

                    IF fxNum <> 0 THEN
                        IF NOT StringFile_IsEOF(memFile) THEN
                            fxParam = StringFile_ReadByte(memFile)
                        END IF
                    END IF

                    IF chanNum < __RADLOADER_CHANNELS THEN
                        IF noteNum = 15 THEN
                            player.pattern(p).note(rowNum, chanNum).note = __MODPLAYER_NOTE_KEY_OFF
                        ELSEIF noteNum >= 1 _ANDALSO noteNum <= 11 THEN
                            player.pattern(p).note(rowNum, chanNum).note = octNum * 12 + noteNum
                        ELSEIF noteNum = 12 THEN
                            player.pattern(p).note(rowNum, chanNum).note = (octNum + 1) * 12
                        END IF

                        IF cellInstNum > 0 THEN
                            IF cellInstNum > player.song.instruments THEN
                                DIM oldInstCount AS LONG: oldInstCount = player.song.instruments
                                player.song.instruments = cellInstNum
                                REDIM _PRESERVE player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
                                DIM fillIdx AS LONG
                                FOR fillIdx = oldInstCount TO player.song.instruments - 1
                                    player.instrument(fillIdx).caption = "AdLib Instrument" + STR$(fillIdx + 1)
                                    player.instrument(fillIdx).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
                                    player.instrument(fillIdx).c2Spd = 8363
                                    player.instrument(fillIdx).channels = 1
                                    player.instrument(fillIdx).bytesPerSample = 1
                                    player.instrument(fillIdx).volume = __MODPLAYER_INSTRUMENT_VOLUME_MAX
                                NEXT fillIdx
                            END IF
                            player.pattern(p).note(rowNum, chanNum).instrument = cellInstNum
                        END IF

                        SELECT CASE fxNum
                            CASE &H1 ' Portamento Up
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_UP
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam

                            CASE &H2 ' Portamento Down
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_DOWN
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam

                            CASE &H3 ' Tone Portamento
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_PORTAMENTO
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam

                            CASE &H5 ' Tone Portamento + Volume Slide
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam

                            CASE &HA ' Volume Slide
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam

                            CASE &HC ' Set Volume
                                player.pattern(p).note(rowNum, chanNum).volume = _CLAMP(fxParam, 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)

                            CASE &HD ' Pattern Break
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_PATTERN_BREAK
                                player.pattern(p).note(rowNum, chanNum).operand(0) = ((fxParam \ 10) * 16) + (fxParam MOD 10)

                            CASE &HF ' Set Speed
                                player.pattern(p).note(rowNum, chanNum).effect(0) = __MODPLAYER_FX_SPEED
                                player.pattern(p).note(rowNum, chanNum).operand(0) = fxParam
                        END SELECT
                    END IF
                LOOP UNTIL lastNote
            LOOP UNTIL lastLine
        END IF
    NEXT p

    ' Configure song
    player.song.channels = __RADLOADER_CHANNELS
    player.song.isStereo = _FALSE
    player.song.format = MODPLAYER_FORMAT_RAD
    player.song.subtype = "RAD1"
    player.song.hasVolumeColumn = _TRUE
    player.song.speed = spd
    player.song.defaultSpeed = spd
    player.song.BPM = songBPM
    player.song.defaultBPM = songBPM
    player.song.pcmMasterGain = 1.0!
    player.song.fmMasterGain = 1.0!
    player.song.globalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.hasFMChannels = _TRUE

    DIM c AS LONG
    FOR c = 0 TO __RADLOADER_CHANNELS - 1
        player.channel(c).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.channel(c).oplChannel = c
        player.channel(c).panning = 128
        player.channel(c).defaultPanning = 128
        player.channel(c).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(c).volume = 0
    NEXT c

    IF LEN(player.song.caption) = 0 THEN
        player.song.caption = "Untitled RAD"
    END IF

    player.initialized = _TRUE
    RADLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads a Reality Adlib Tracker (RAD) v1.0 or v2.1 module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION RADLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    RADLoader_LoadFromDisk = RADLoader_LoadFromMemory(player, buffer)
END FUNCTION
