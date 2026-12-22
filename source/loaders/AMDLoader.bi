'-----------------------------------------------------------------------------------------------------------------------
' AMusic Adlib Tracker (AMD) Module Loader
' Supports unpacked (0x10) and packed (0x11) 9-channel OPL2 modules
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __AMDLOADER_MAGIC_OFFSET = 1062
CONST __AMDLOADER_MIN_SIZE = 1072
CONST __AMDLOADER_CHANNELS = 9
CONST __AMDLOADER_ROWS = 64
CONST __AMDLOADER_INSTRUMENTS = 26
CONST __AMDLOADER_MAX_PATTERNS = 64
CONST __AMDLOADER_MAX_TRACKS = 576
CONST __AMDLOADER_MAX_ORDERS = 128

''' @brief Translates an AMD effect (0..9) and decimal operand (0..99) into MODPlayer representation.
SUB __AMDLoader_TranslateEffect (cmd AS _UNSIGNED _BYTE, p1 AS _UNSIGNED _BYTE, p2 AS _UNSIGNED _BYTE, outFx AS _UNSIGNED _BYTE, outOp AS _UNSIGNED _BYTE)
    DIM decVal AS LONG: decVal = CLNG(p1) * 10 + CLNG(p2)
    outFx = 0
    outOp = 0

    SELECT CASE cmd
        CASE 0 ' Arpeggio (decimal digits treated as semitone offsets)
            IF decVal > 0 THEN
                outFx = __MODPLAYER_FX_ARPEGGIO
                outOp = _SHL(p1 AND &H0F, 4) OR (p2 AND &H0F)
            END IF

        CASE 1 ' Portamento up
            outFx = __MODPLAYER_FX_PORTAMENTO_UP
            outOp = _CLAMP(decVal, 0, 255)

        CASE 2 ' Portamento down
            outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOp = _CLAMP(decVal, 0, 255)

        CASE 3 ' Set carrier (p1 > 0) or modulator (p1 = 0) volume (0..9 -> 0..63)
            IF p1 > 0 THEN
                outFx = __MODPLAYER_FX_FM_CAR_VOL
                outOp = _CLAMP(CLNG(p1) * 7, 0, 63)
            ELSE
                outFx = __MODPLAYER_FX_FM_MOD_VOL
                outOp = _CLAMP(CLNG(p2) * 7, 0, 63)
            END IF

        CASE 4 ' Alternate set instrument volume via AMD convvol[64] LUT
            DIM v AS LONG
            SELECT CASE decVal
                CASE 0, 1, 2: v = 0
                CASE 3, 4: v = 1
                CASE 5, 6: v = 2
                CASE 7, 8: v = 3
                CASE 9, 10: v = 4
                CASE 11: v = 5
                CASE 12: v = 6
                CASE 13: v = 6
                CASE 14: v = 7
                CASE 15, 16: v = 7
                CASE 17: v = 8
                CASE 18, 19: v = 9
                CASE 20, 21: v = 10
                CASE 22: v = 11
                CASE 23, 24: v = 12
                CASE 25: v = 13
                CASE 26, 27: v = 14
                CASE 28: v = 15
                CASE 29, 30: v = 16
                CASE 31: v = 17
                CASE 32: v = 18
                CASE 33: v = 19
                CASE 34, 35: v = 20
                CASE 36: v = 21
                CASE 37: v = 22
                CASE 38: v = 23
                CASE 39: v = 24
                CASE 40: v = 25
                CASE 41: v = 26
                CASE 42: v = 27
                CASE 43: v = 28
                CASE 44: v = 29
                CASE 45: v = 30
                CASE 46: v = 31
                CASE 47: v = 33
                CASE 48: v = 34
                CASE 49: v = 35
                CASE 50: v = 37
                CASE 51: v = 38
                CASE 52: v = 40
                CASE 53: v = 41
                CASE 54: v = 43
                CASE 55: v = 45
                CASE 56: v = 46
                CASE 57: v = 48
                CASE 58: v = 50
                CASE 59: v = 53
                CASE 60: v = 55
                CASE 61: v = 58
                CASE 62: v = 60
                CASE ELSE: v = 63
            END SELECT
            outFx = __MODPLAYER_FX_FM_INST_VOL
            outOp = v

        CASE 5 ' Position jump
            outFx = __MODPLAYER_FX_POSITION_JUMP
            outOp = _CLAMP(decVal, 0, 255)

        CASE 6 ' Pattern break (BCD)
            outFx = __MODPLAYER_FX_PATTERN_BREAK
            outOp = _SHL(p1 AND &H0F, 4) OR (p2 AND &H0F)

        CASE 7 ' AMD set speed (1..31) or tempo Hz (0 -> 18.2 Hz / 46 BPM, >31 -> Hz * 2.5 BPM)
            IF decVal >= 1 _ANDALSO decVal <= 31 THEN
                outFx = __MODPLAYER_FX_SPEED
                outOp = decVal
            ELSEIF decVal = 0 THEN
                outFx = __MODPLAYER_FX_TEMPO
                outOp = 46
            ELSE
                outFx = __MODPLAYER_FX_TEMPO
                outOp = _CLAMP((decVal * 5) \ 2, 32, 255)
            END IF

        CASE 8 ' Tone portamento
            outFx = __MODPLAYER_FX_PORTAMENTO
            outOp = _CLAMP(decVal, 0, 255)

        CASE 9 ' Extended commands
            SELECT CASE p1
                CASE 0: outFx = __MODPLAYER_FX_FM_CELL_TREMOLO: outOp = p2
                CASE 1: outFx = __MODPLAYER_FX_FM_CELL_VIBRATO: outOp = p2
                CASE 2: outFx = __MODPLAYER_FX_VOLUME_SLIDE: outOp = _SHL(p2 AND &H0F, 4)
                CASE 3: outFx = __MODPLAYER_FX_VOLUME_SLIDE: outOp = p2 AND &H0F
                CASE 4: outFx = __MODPLAYER_FX_FM_FINE_VOL_UP: outOp = p2
                CASE 5: outFx = __MODPLAYER_FX_FM_FINE_VOL_DOWN: outOp = p2
                CASE 6: outFx = __MODPLAYER_FX_FM_FINE_SLIDE_UP: outOp = p2
                CASE 7: outFx = __MODPLAYER_FX_FM_FINE_SLIDE_DOWN: outOp = p2
                CASE 8: outFx = __MODPLAYER_FX_EXT: outOp = &HE0 OR (p2 AND &H0F)
            END SELECT
    END SELECT
END SUB

''' @brief Decodes one 3-byte AMD event cell into a __MODPlayerNote.
SUB __AMDLoader_DecodeEvent (b0 AS _UNSIGNED _BYTE, b1 AS _UNSIGNED _BYTE, b2 AS _UNSIGNED _BYTE, outNote AS __MODPlayerNote)
    DIM p1 AS _UNSIGNED _BYTE: p1 = (b0 AND &H7F) \ 10
    DIM p2 AS _UNSIGNED _BYTE: p2 = (b0 AND &H7F) MOD 10
    DIM cmd AS _UNSIGNED _BYTE: cmd = b1 AND &H0F
    DIM inst AS _UNSIGNED _BYTE: inst = _SHR(b1, 4) OR _SHL(b2 AND &H01, 4)
    DIM semi AS _UNSIGNED _BYTE: semi = _SHR(b2, 4)
    DIM oct AS _UNSIGNED _BYTE: oct = _SHR(b2 AND &H0E, 1)

    outNote.note = __MODPLAYER_NOTE_NONE
    outNote.instrument = 0
    outNote.volume = __MODPLAYER_NOTE_NO_VOLUME
    outNote.effect(0) = 0
    outNote.operand(0) = 0
    outNote.effect(1) = 0
    outNote.operand(1) = 0

    IF semi > 0 THEN
        DIM n AS LONG: n = CLNG(oct) * 12 + CLNG(semi)
        outNote.note = _CLAMP(n, 1, __MODPLAYER_NOTE_NONE - 1)
    END IF

    IF inst > 0 _ANDALSO inst <= __AMDLOADER_INSTRUMENTS THEN
        outNote.instrument = inst
    END IF

    __AMDLoader_TranslateEffect cmd, p1, p2, outNote.effect(0), outNote.operand(0)
END SUB

''' @brief Parses and loads an AMusic Adlib Tracker (.AMD) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the AMD file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION AMDLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < __AMDLOADER_MIN_SIZE THEN EXIT FUNCTION

    DIM magic AS STRING: magic = MID$(buffer, __AMDLOADER_MAGIC_OFFSET + 1, 9)
    DIM magic1 AS STRING: magic1 = "<o" + CHR$(&HEF) + "QU" + CHR$(&HEE) + "RoR"
    IF magic <> magic1 _ANDALSO magic <> "MaDoKaN96" THEN EXIT FUNCTION

    DIM version AS _UNSIGNED _BYTE: version = ASC(buffer, __AMDLOADER_MAGIC_OFFSET + 10)
    IF version <> &H10 _ANDALSO version <> &H11 THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    DIM titleRaw AS STRING: titleRaw = StringFile_ReadString(memFile, 24)
    DIM authorRaw AS STRING: authorRaw = StringFile_ReadString(memFile, 24)
    DIM nulPos AS LONG
    nulPos = INSTR(titleRaw, CHR$(0)): IF nulPos > 0 THEN titleRaw = LEFT$(titleRaw, nulPos - 1)
    nulPos = INSTR(authorRaw, CHR$(0)): IF nulPos > 0 THEN authorRaw = LEFT$(authorRaw, nulPos - 1)
    titleRaw = _TRIM$(titleRaw)
    authorRaw = _TRIM$(authorRaw)

    ' Read 26 instruments (23-byte name + 11 OPL bytes reordered into S3M adlib() layout)
    DIM instName(0 TO __AMDLOADER_INSTRUMENTS - 1) AS STRING
    DIM instAdlib(0 TO __AMDLOADER_INSTRUMENTS - 1, 0 TO 11) AS _UNSIGNED _BYTE
    DIM i AS LONG, j AS LONG
    FOR i = 0 TO __AMDLOADER_INSTRUMENTS - 1
        DIM nm AS STRING: nm = StringFile_ReadString(memFile, 23)
        FOR j = 1 TO LEN(nm)
            IF ASC(nm, j) = &HFF _ORELSE ASC(nm, j) = 0 THEN ASC(nm, j) = 32
        NEXT j
        instName(i) = _TRIM$(nm)

        ' AMD file order -> S3M adlib() order (mod=0/2/4/6/8, car=1/3/5/7/9, fb/conn=10)
        instAdlib(i, 0) = StringFile_ReadByte(memFile) ' mod flags (0x20)
        instAdlib(i, 2) = StringFile_ReadByte(memFile) ' mod ksl/vol (0x40)
        instAdlib(i, 4) = StringFile_ReadByte(memFile) ' mod AD (0x60)
        instAdlib(i, 6) = StringFile_ReadByte(memFile) ' mod SR (0x80)
        instAdlib(i, 8) = StringFile_ReadByte(memFile) ' mod wave (0xE0)
        instAdlib(i, 1) = StringFile_ReadByte(memFile) ' car flags (0x23)
        instAdlib(i, 3) = StringFile_ReadByte(memFile) ' car ksl/vol (0x43)
        instAdlib(i, 5) = StringFile_ReadByte(memFile) ' car AD (0x63)
        instAdlib(i, 7) = StringFile_ReadByte(memFile) ' car SR (0x83)
        instAdlib(i, 9) = StringFile_ReadByte(memFile) ' car wave (0xE3)
        instAdlib(i, 10) = StringFile_ReadByte(memFile) ' feedback/conn (0xC0)
        instAdlib(i, 11) = 0
    NEXT i

    DIM songLen AS _UNSIGNED _BYTE: songLen = StringFile_ReadByte(memFile)
    DIM numPatterns AS LONG: numPatterns = CLNG(StringFile_ReadByte(memFile)) + 1
    IF songLen = 0 _ORELSE songLen > __AMDLOADER_MAX_ORDERS _ORELSE numPatterns > __AMDLOADER_MAX_PATTERNS THEN EXIT FUNCTION

    DIM rawOrder(0 TO 127) AS _UNSIGNED _BYTE
    FOR i = 0 TO 127
        rawOrder(i) = StringFile_ReadByte(memFile)
    NEXT i

    ' Validate order list entries
    FOR i = 0 TO songLen - 1
        IF (rawOrder(i) AND &H7F) >= __AMDLOADER_MAX_PATTERNS THEN EXIT FUNCTION
    NEXT i

    ' Seek past magic & version (offset 1072)
    StringFile_Seek memFile, __AMDLOADER_MIN_SIZE

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = titleRaw
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled AMD"
    IF LEN(authorRaw) > 0 THEN player.song.comment = "Author: " + authorRaw
    player.song.format = MODPLAYER_FORMAT_AMD
    IF version = &H10 THEN
        player.song.subtype = "AMDu"
    ELSE
        player.song.subtype = "AMDp"
    END IF
    player.song.channels = __AMDLOADER_CHANNELS
    player.song.isStereo = _FALSE
    player.song.hasFMChannels = _TRUE
    player.song.instruments = __AMDLOADER_INSTRUMENTS
    player.song.patterns = numPatterns
    player.song.orders = songLen
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = 125 ' AdPlug amd.cpp sets bpm=50 (50 Hz * 2.5 = 125 BPM)
    player.song.BPM = 125
    player.song.pcmMasterGain = 1.0!
    player.song.fmMasterGain = 1.0!
    player.song.globalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX

    SoftSynth_SetTotalVoices player.synth, __AMDLOADER_CHANNELS
    REDIM player.channel(0 TO __AMDLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    DIM c AS LONG
    FOR c = 0 TO __AMDLOADER_CHANNELS - 1
        player.channel(c).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.channel(c).oplChannel = c
        player.channel(c).panning = 128
        player.channel(c).defaultPanning = 128
        player.channel(c).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    NEXT c

    REDIM player.instrument(0 TO __AMDLOADER_INSTRUMENTS - 1) AS __MODPLAYERINSTRUMENT
    FOR i = 0 TO __AMDLOADER_INSTRUMENTS - 1
        player.instrument(i).caption = instName(i)
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.instrument(i).c2Spd = 8363
        player.instrument(i).channels = 1
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).volume = _CLAMP(63 - (instAdlib(i, 3) AND 63), 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        FOR j = 0 TO 11
            player.instrument(i).adlib(j) = instAdlib(i, j)
        NEXT j
    NEXT i

    REDIM player.order(0 TO songLen - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO songLen - 1
        IF (rawOrder(i) AND &H80) <> 0 THEN
            DIM targetOrd AS LONG: targetOrd = rawOrder(i) AND &H7F
            IF targetOrd >= songLen THEN targetOrd = 0
            player.song.endJumpOrder = targetOrd
            player.order(i) = __MODPLAYER_PATTERN_END
        ELSEIF rawOrder(i) < numPatterns THEN
            player.order(i) = rawOrder(i)
        ELSE
            player.order(i) = __MODPLAYER_PATTERN_MARKER
        END IF
    NEXT i

    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO numPatterns - 1
        player.pattern(p).rows = __AMDLOADER_ROWS
        REDIM player.pattern(p).note(0 TO __AMDLOADER_ROWS - 1, 0 TO __AMDLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __AMDLOADER_ROWS - 1
            FOR c = 0 TO __AMDLOADER_CHANNELS - 1
                player.pattern(p).note(r, c).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT c
        NEXT r
    NEXT p

    DIM b0 AS _UNSIGNED _BYTE, b1 AS _UNSIGNED _BYTE, b2 AS _UNSIGNED _BYTE
    IF version = &H10 THEN
        ' Unpacked patterns: numPatterns * 64 rows * 9 channels * 3 bytes
        FOR p = 0 TO numPatterns - 1
            FOR r = 0 TO __AMDLOADER_ROWS - 1
                FOR c = 0 TO __AMDLOADER_CHANNELS - 1
                    IF StringFile_GetPosition(memFile) + 3 > fileSize THEN EXIT FOR
                    b0 = StringFile_ReadByte(memFile)
                    b1 = StringFile_ReadByte(memFile)
                    b2 = StringFile_ReadByte(memFile)
                    __AMDLoader_DecodeEvent b0, b1, b2, player.pattern(p).note(r, c)
                NEXT c
            NEXT r
        NEXT p
    ELSE
        ' Packed tracks
        IF StringFile_GetPosition(memFile) + CLNG(numPatterns) * __AMDLOADER_CHANNELS * 2 + 2 > fileSize THEN EXIT FUNCTION
        REDIM trackOrd(0 TO numPatterns - 1, 0 TO __AMDLOADER_CHANNELS - 1) AS _UNSIGNED INTEGER
        FOR p = 0 TO numPatterns - 1
            FOR c = 0 TO __AMDLOADER_CHANNELS - 1
                DIM rawTrk AS _UNSIGNED INTEGER: rawTrk = StringFile_ReadInteger(memFile)
                IF rawTrk < __AMDLOADER_MAX_TRACKS THEN
                    trackOrd(p, c) = rawTrk + 1
                ELSE
                    trackOrd(p, c) = 0
                END IF
            NEXT c
        NEXT p

        DIM numTrax AS _UNSIGNED INTEGER: numTrax = StringFile_ReadInteger(memFile)
        REDIM tracks(0 TO __AMDLOADER_MAX_TRACKS - 1, 0 TO __AMDLOADER_ROWS - 1) AS __MODPLAYERNOTE
        DIM t AS LONG
        FOR t = 0 TO __AMDLOADER_MAX_TRACKS - 1
            FOR r = 0 TO __AMDLOADER_ROWS - 1
                tracks(t, r).note = __MODPLAYER_NOTE_NONE
                tracks(t, r).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT r
        NEXT t

        DIM k AS LONG
        FOR k = 0 TO CLNG(numTrax) - 1
            IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT FOR
            DIM trkIdx AS LONG: trkIdx = StringFile_ReadInteger(memFile)
            IF trkIdx >= __AMDLOADER_MAX_TRACKS THEN trkIdx = __AMDLOADER_MAX_TRACKS - 1

            r = 0
            DO WHILE r < __AMDLOADER_ROWS _ANDALSO NOT StringFile_IsEOF(memFile)
                b0 = StringFile_ReadByte(memFile)
                IF (b0 AND &H80) <> 0 THEN
                    DIM skipLen AS LONG: skipLen = b0 AND &H7F
                    IF skipLen = 0 THEN skipLen = 1
                    r = r + skipLen
                ELSE
                    IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT DO
                    b1 = StringFile_ReadByte(memFile)
                    b2 = StringFile_ReadByte(memFile)
                    __AMDLoader_DecodeEvent b0, b1, b2, tracks(trkIdx, r)
                    r = r + 1
                END IF
            LOOP
        NEXT k

        ' Populate patterns from track order table
        FOR p = 0 TO numPatterns - 1
            FOR c = 0 TO __AMDLOADER_CHANNELS - 1
                DIM refTrk AS LONG: refTrk = trackOrd(p, c)
                IF refTrk > 0 THEN
                    FOR r = 0 TO __AMDLOADER_ROWS - 1
                        player.pattern(p).note(r, c) = tracks(refTrk - 1, r)
                    NEXT r
                END IF
            NEXT c
        NEXT p
    END IF

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    AMDLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads an AMusic Adlib Tracker (.AMD) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION AMDLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    AMDLoader_LoadFromDisk = AMDLoader_LoadFromMemory(player, buffer)
END FUNCTION
