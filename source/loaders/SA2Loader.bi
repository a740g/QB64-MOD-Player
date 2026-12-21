'-----------------------------------------------------------------------------------------------------------------------
' Surprise! AdLib Tracker (SA2 / SAT) Module Loader
' Supports SAdT versions 1 through 9 (9-ch OPL2 FM, special arpeggio tables, track orders, active channel mask)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __SA2LOADER_MAGIC = "SAdT"
CONST __SA2LOADER_CHANNELS = 9
CONST __SA2LOADER_ROWS = 64
CONST __SA2LOADER_INSTRUMENTS = 31
CONST __SA2LOADER_MAX_PATTERNS = 64
CONST __SA2LOADER_MAX_TRACKS = 576

''' @brief Translates a Surprise! AdLib Tracker effect nibble (0..15) and two decimal/hex nibbles.
SUB __SA2Loader_TranslateEffect (rawFx AS _UNSIGNED _BYTE, p1 AS _UNSIGNED _BYTE, p2 AS _UNSIGNED _BYTE, outFx AS _UNSIGNED _BYTE, outOp AS _UNSIGNED _BYTE, outNote AS _UNSIGNED _BYTE)
    DIM opHex AS _UNSIGNED _BYTE: opHex = _SHL(p1 AND &H0F, 4) OR (p2 AND &H0F)
    outFx = 0
    outOp = 0

    SELECT CASE rawFx AND &H0F
        CASE 0 ' Arpeggio
            IF opHex > 0 THEN
                outFx = __MODPLAYER_FX_ARPEGGIO
                outOp = opHex
            END IF
        CASE 1 ' Slide up
            outFx = __MODPLAYER_FX_PORTAMENTO_UP
            outOp = opHex
        CASE 2 ' Slide down
            outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOp = opHex
        CASE 3 ' Tone portamento
            outFx = __MODPLAYER_FX_PORTAMENTO
            outOp = opHex
        CASE 4 ' Vibrato
            outFx = __MODPLAYER_FX_VIBRATO
            outOp = opHex
        CASE 5 ' Tone portamento + volume slide
            outFx = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE
            outOp = opHex
        CASE 6 ' Vibrato + volume slide
            outFx = __MODPLAYER_FX_VIBRATO_VOLUME_SLIDE
            outOp = opHex
        CASE 8 ' Release sustaining note (key off)
            IF outNote = __MODPLAYER_NOTE_NONE THEN outNote = __MODPLAYER_NOTE_KEY_OFF
        CASE 10 ' SA2 volume slide (every 4th tick)
            outFx = __MODPLAYER_FX_VOLUME_SLIDE
            outOp = opHex
        CASE 11 ' Position jump
            outFx = __MODPLAYER_FX_POSITION_JUMP
            outOp = opHex
        CASE 12 ' Set both carrier & modulator volume (0..63)
            outFx = __MODPLAYER_FX_SA2_VOL_SET
            outOp = _MIN(opHex, 63)
        CASE 13 ' Pattern break (AdPlug uses binary hex row 0..63; convert to BCD for MODPlayer)
            outFx = __MODPLAYER_FX_PATTERN_BREAK
            IF opHex < __SA2LOADER_ROWS THEN
                outOp = _SHL(opHex \ 10, 4) OR (opHex MOD 10)
            ELSE
                outOp = 0
            END IF
        CASE 15 ' SA2 speed (<= 0x1F) or tempo (>= 0x32)
            IF opHex > 0 _ANDALSO opHex <= &H1F THEN
                outFx = __MODPLAYER_FX_SPEED
                outOp = opHex
            ELSEIF opHex >= &H32 THEN
                outFx = __MODPLAYER_FX_TEMPO
                outOp = opHex
            END IF
    END SELECT
END SUB

''' @brief Extracts quoted song title across SA2 instrument names (matching AdPlug Csa2Loader::gettitle).
FUNCTION __SA2Loader_ExtractTitle (instNames() AS STRING) AS STRING
    DIM started AS _BYTE: started = _FALSE
    DIM outStr AS STRING, bestLen AS LONG, spaces AS LONG
    DIM i AS LONG, j AS LONG, ch AS STRING
    FOR i = 0 TO 28
        FOR j = 2 TO LEN(instNames(i))
            ch = MID$(instNames(i), j, 1)
            IF NOT started THEN
                IF ch = CHR$(34) THEN started = _TRUE
            ELSE
                IF ch = " " THEN
                    spaces = spaces + 1
                ELSE
                    spaces = 0
                END IF
                IF ch = CHR$(34) THEN bestLen = LEN(outStr)
                outStr = outStr + ch
            END IF
        NEXT j
        IF started THEN
            IF spaces > 0 _ANDALSO spaces <= LEN(outStr) THEN outStr = LEFT$(outStr, LEN(outStr) - spaces)
            spaces = 1
            outStr = outStr + " "
        END IF
    NEXT i
    IF bestLen > 0 THEN
        __SA2Loader_ExtractTitle = _TRIM$(LEFT$(outStr, bestLen))
    END IF
END FUNCTION

''' @brief Parses and loads a Surprise! AdLib Tracker (.SA2 / .SAT) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the SA2/SAT file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION SA2Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < 1200 THEN EXIT FUNCTION
    IF LEFT$(buffer, 4) <> __SA2LOADER_MAGIC THEN EXIT FUNCTION

    DIM version AS _UNSIGNED _BYTE: version = ASC(buffer, 5)
    IF version < 1 _ORELSE version > 9 THEN EXIT FUNCTION

    ' Version capability flags matching AdPlug sa2.cpp
    DIM hasArpList AS _BYTE, hasV7Pat AS _BYTE, hasActiveChan AS _BYTE, hasTrackOrd AS _BYTE
    DIM hasArp AS _BYTE, hasOldBPM AS _BYTE, hasOldPat AS _BYTE, hasUnk127 AS _BYTE
    DIM noteDis AS LONG
    SELECT CASE version
        CASE 1: noteDis = &H18: hasUnk127 = _TRUE: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 2: noteDis = &H18: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 3: noteDis = &H0C: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 4: noteDis = &H0C: hasArp = _TRUE: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 5: noteDis = &H0C: hasArp = _TRUE: hasArpList = _TRUE: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 6: hasArp = _TRUE: hasArpList = _TRUE: hasOldPat = _TRUE: hasOldBPM = _TRUE
        CASE 7: hasArp = _TRUE: hasArpList = _TRUE: hasV7Pat = _TRUE
        CASE 8: hasArp = _TRUE: hasArpList = _TRUE: hasTrackOrd = _TRUE
        CASE 9: hasArp = _TRUE: hasArpList = _TRUE: hasTrackOrd = _TRUE: hasActiveChan = _TRUE
    END SELECT

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    StringFile_Seek memFile, 5

    ' Read 31 instruments (11 OPL bytes reordered into S3M adlib() layout + optional 4 arp bytes)
    DIM instAdlib(0 TO __SA2LOADER_INSTRUMENTS - 1, 0 TO 11) AS _UNSIGNED _BYTE
    DIM instArpStart(0 TO __SA2LOADER_INSTRUMENTS - 1) AS _UNSIGNED _BYTE
    DIM instArpSpeed(0 TO __SA2LOADER_INSTRUMENTS - 1) AS _UNSIGNED _BYTE
    DIM i AS LONG, j AS LONG
    FOR i = 0 TO __SA2LOADER_INSTRUMENTS - 1
        ' SA2 on-disk order: [0]=fb/conn, [1]=modChar, [2]=carChar, [3]=modAD, [4]=carAD, [5]=modSR, [6]=carSR, [7]=modWave, [8]=carWave, [9]=modKslVol, [10]=carKslVol
        instAdlib(i, 10) = StringFile_ReadByte(memFile)
        instAdlib(i, 0) = StringFile_ReadByte(memFile)
        instAdlib(i, 1) = StringFile_ReadByte(memFile)
        instAdlib(i, 4) = StringFile_ReadByte(memFile)
        instAdlib(i, 5) = StringFile_ReadByte(memFile)
        instAdlib(i, 6) = StringFile_ReadByte(memFile)
        instAdlib(i, 7) = StringFile_ReadByte(memFile)
        instAdlib(i, 8) = StringFile_ReadByte(memFile)
        instAdlib(i, 9) = StringFile_ReadByte(memFile)
        instAdlib(i, 2) = StringFile_ReadByte(memFile)
        instAdlib(i, 3) = StringFile_ReadByte(memFile)
        instAdlib(i, 11) = 0
        IF hasArp THEN
            instArpStart(i) = StringFile_ReadByte(memFile)
            instArpSpeed(i) = StringFile_ReadByte(memFile)
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' runtime pos/cnt
        END IF
    NEXT i

    ' Read 29 instrument names (17 bytes each) + 3 dummy bytes
    DIM instNames(0 TO 28) AS STRING
    FOR i = 0 TO 28
        DIM nm AS STRING: nm = StringFile_ReadString(memFile, 17)
        FOR j = 1 TO LEN(nm)
            IF ASC(nm, j) = 0 THEN ASC(nm, j) = 32
        NEXT j
        instNames(i) = nm
    NEXT i
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 3

    ' Read 128 pattern orders (+ optional 127 bytes for v1)
    DIM orders(0 TO 127) AS _UNSIGNED _BYTE
    FOR i = 0 TO 127
        orders(i) = StringFile_ReadByte(memFile)
    NEXT i
    IF hasUnk127 THEN StringFile_Seek memFile, StringFile_GetPosition(memFile) + 127

    IF StringFile_GetPosition(memFile) + 6 > fileSize THEN EXIT FUNCTION
    DIM numPats AS _UNSIGNED INTEGER: numPats = StringFile_ReadInteger(memFile)
    DIM songLen AS _UNSIGNED _BYTE: songLen = StringFile_ReadByte(memFile)
    DIM restartPos AS _UNSIGNED _BYTE: restartPos = StringFile_ReadByte(memFile)
    IF numPats < 1 _ORELSE numPats > __SA2LOADER_MAX_PATTERNS _ORELSE songLen < 1 _ORELSE songLen > 128 _ORELSE restartPos >= songLen THEN EXIT FUNCTION

    FOR i = 0 TO CLNG(songLen) - 1
        IF orders(i) >= numPats THEN EXIT FUNCTION
    NEXT i

    DIM rawBPM AS _UNSIGNED INTEGER: rawBPM = StringFile_ReadInteger(memFile)
    DIM bpm AS LONG: bpm = rawBPM
    IF hasOldBPM THEN bpm = (CLNG(rawBPM) * 125&) \ 50&
    IF bpm < 32 THEN bpm = 125
    IF bpm > 255 THEN bpm = 255

    ' Optional special arpeggio list (256 + 256 bytes)
    DIM arpList(0 TO 255) AS _UNSIGNED _BYTE
    DIM arpCmd(0 TO 255) AS _UNSIGNED _BYTE
    IF hasArpList THEN
        IF StringFile_GetPosition(memFile) + 512 > fileSize THEN EXIT FUNCTION
        FOR i = 0 TO 255: arpList(i) = StringFile_ReadByte(memFile): NEXT i
        FOR i = 0 TO 255: arpCmd(i) = StringFile_ReadByte(memFile): NEXT i
    END IF

    ' Track order table (64 x 9)
    REDIM trackOrd(0 TO 63, 0 TO 8) AS _UNSIGNED INTEGER
    IF hasTrackOrd _ANDALSO StringFile_GetPosition(memFile) + 576 > fileSize THEN EXIT FUNCTION
    FOR i = 0 TO 63
        FOR j = 0 TO 8
            IF hasTrackOrd THEN
                trackOrd(i, j) = StringFile_ReadByte(memFile)
            ELSE
                trackOrd(i, j) = i * 9 + j + 1
            END IF
        NEXT j
    NEXT i

    ' Optional active channel mask (v9: MSB = channel 0)
    DIM activeMask AS _UNSIGNED LONG: activeMask = &HFFFF~&
    IF hasActiveChan THEN
        IF StringFile_GetPosition(memFile) + 2 > fileSize THEN EXIT FUNCTION
        activeMask = StringFile_ReadInteger(memFile)
    END IF

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = __SA2Loader_ExtractTitle(instNames())
    IF LEN(player.song.caption) = 0 THEN player.song.caption = "Untitled SA2"
    player.song.format = MODPLAYER_FORMAT_SA2
    player.song.subtype = "SAT" + _TRIM$(STR$(version))
    player.song.channels = __SA2LOADER_CHANNELS
    player.song.isStereo = _FALSE
    player.song.hasFMChannels = _TRUE
    player.song.instruments = __SA2LOADER_INSTRUMENTS
    player.song.patterns = numPats
    player.song.orders = songLen
    player.song.endJumpOrder = restartPos
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = bpm
    player.song.BPM = bpm
    player.song.pcmMasterGain = 1.0!
    player.song.fmMasterGain = 1.0!
    player.song.globalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.sa2HasSpecialArp = hasArpList

    FOR i = 0 TO 255
        player.sa2ArpList(i) = arpList(i)
        player.sa2ArpCmd(i) = arpCmd(i)
    NEXT i

    SoftSynth_SetTotalVoices player.synth, __SA2LOADER_CHANNELS
    REDIM player.channel(0 TO __SA2LOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    FOR j = 0 TO __SA2LOADER_CHANNELS - 1
        player.channel(j).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.channel(j).oplChannel = j
        player.channel(j).panning = 128
        player.channel(j).defaultPanning = 128
        player.channel(j).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        IF hasActiveChan _ANDALSO (activeMask AND _SHL(1, 15 - j)) = 0 THEN
            player.channel(j).isMuted = _TRUE
        END IF
    NEXT j

    REDIM player.instrument(0 TO __SA2LOADER_INSTRUMENTS - 1) AS __MODPLAYERINSTRUMENT
    FOR i = 0 TO __SA2LOADER_INSTRUMENTS - 1
        IF i < 29 THEN
            player.instrument(i).caption = _TRIM$(instNames(i))
        ELSE
            player.instrument(i).caption = "SA2 Inst" + STR$(i + 1)
        END IF
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.instrument(i).c2Spd = 8363
        player.instrument(i).channels = 1
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).volume = _CLAMP(63 - (instAdlib(i, 3) AND 63), 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        player.instrument(i).sa2ArpStart = instArpStart(i)
        player.instrument(i).sa2ArpSpeed = instArpSpeed(i)
        FOR j = 0 TO 11
            player.instrument(i).adlib(j) = instAdlib(i, j)
        NEXT j
    NEXT i

    REDIM player.order(0 TO CLNG(songLen) - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO CLNG(songLen) - 1
        player.order(i) = orders(i)
    NEXT i

    ' Decode tracks into temporary matrix (1-based indexing in trackOrd; 0 = empty)
    REDIM tracks(0 TO __SA2LOADER_MAX_TRACKS - 1, 0 TO __SA2LOADER_ROWS - 1) AS __MODPLAYERNOTE
    DIM t AS LONG, r AS LONG
    FOR t = 0 TO __SA2LOADER_MAX_TRACKS - 1
        FOR r = 0 TO __SA2LOADER_ROWS - 1
            tracks(t, r).note = __MODPLAYER_NOTE_NONE
            tracks(t, r).volume = __MODPLAYER_NOTE_NO_VOLUME
        NEXT r
    NEXT t

    DIM b0 AS _UNSIGNED _BYTE, b1 AS _UNSIGNED _BYTE, b2 AS _UNSIGNED _BYTE, p1 AS _UNSIGNED _BYTE, p2 AS _UNSIGNED _BYTE
    DIM rawNote AS LONG, rawInst AS _UNSIGNED _BYTE, rawFx AS _UNSIGNED _BYTE
    t = 0
    IF hasOldPat THEN
        DO WHILE t < __SA2LOADER_MAX_TRACKS _ANDALSO NOT StringFile_IsEOF(memFile)
            FOR r = 0 TO __SA2LOADER_ROWS - 1
                FOR j = 0 TO __SA2LOADER_CHANNELS - 1
                    IF StringFile_GetPosition(memFile) + 5 > fileSize THEN EXIT DO
                    rawNote = StringFile_ReadByte(memFile)
                    rawInst = StringFile_ReadByte(memFile)
                    rawFx = StringFile_ReadByte(memFile)
                    p1 = StringFile_ReadByte(memFile)
                    p2 = StringFile_ReadByte(memFile)
                    IF rawNote > 0 THEN
                        tracks(t + j, r).note = _CLAMP(rawNote + noteDis, 1, __MODPLAYER_NOTE_NONE - 1)
                    END IF
                    IF rawInst > 0 _ANDALSO rawInst <= __SA2LOADER_INSTRUMENTS THEN tracks(t + j, r).instrument = rawInst
                    __SA2Loader_TranslateEffect rawFx, p1, p2, tracks(t + j, r).effect(0), tracks(t + j, r).operand(0), tracks(t + j, r).note
                NEXT j
            NEXT r
            t = t + 9
        LOOP
    ELSEIF hasV7Pat THEN
        DO WHILE t < __SA2LOADER_MAX_TRACKS _ANDALSO NOT StringFile_IsEOF(memFile)
            FOR r = 0 TO __SA2LOADER_ROWS - 1
                FOR j = 0 TO __SA2LOADER_CHANNELS - 1
                    IF StringFile_GetPosition(memFile) + 3 > fileSize THEN EXIT DO
                    b0 = StringFile_ReadByte(memFile)
                    b1 = StringFile_ReadByte(memFile)
                    b2 = StringFile_ReadByte(memFile)
                    rawNote = _SHR(b0, 1)
                    rawInst = _SHL(b0 AND 1, 4) OR _SHR(b1, 4)
                    rawFx = b1 AND &H0F
                    p1 = _SHR(b2, 4)
                    p2 = b2 AND &H0F
                    IF rawNote > 0 THEN
                        tracks(t + j, r).note = _CLAMP(rawNote, 1, __MODPLAYER_NOTE_NONE - 1)
                    END IF
                    IF rawInst > 0 _ANDALSO rawInst <= __SA2LOADER_INSTRUMENTS THEN tracks(t + j, r).instrument = rawInst
                    __SA2Loader_TranslateEffect rawFx, p1, p2, tracks(t + j, r).effect(0), tracks(t + j, r).operand(0), tracks(t + j, r).note
                NEXT j
            NEXT r
            t = t + 9
        LOOP
    ELSE
        DO WHILE t < __SA2LOADER_MAX_TRACKS _ANDALSO NOT StringFile_IsEOF(memFile)
            FOR r = 0 TO __SA2LOADER_ROWS - 1
                IF StringFile_GetPosition(memFile) + 3 > fileSize THEN EXIT DO
                b0 = StringFile_ReadByte(memFile)
                b1 = StringFile_ReadByte(memFile)
                b2 = StringFile_ReadByte(memFile)
                rawNote = _SHR(b0, 1)
                rawInst = _SHL(b0 AND 1, 4) OR _SHR(b1, 4)
                rawFx = b1 AND &H0F
                p1 = _SHR(b2, 4)
                p2 = b2 AND &H0F
                IF rawNote > 0 THEN
                    tracks(t, r).note = _CLAMP(rawNote, 1, __MODPLAYER_NOTE_NONE - 1)
                END IF
                IF rawInst > 0 _ANDALSO rawInst <= __SA2LOADER_INSTRUMENTS THEN tracks(t, r).instrument = rawInst
                __SA2Loader_TranslateEffect rawFx, p1, p2, tracks(t, r).effect(0), tracks(t, r).operand(0), tracks(t, r).note
            NEXT r
            t = t + 1
        LOOP
    END IF

    ' Populate patterns from track order table
    REDIM player.pattern(0 TO CLNG(numPats) - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG
    FOR p = 0 TO CLNG(numPats) - 1
        player.pattern(p).rows = __SA2LOADER_ROWS
        REDIM player.pattern(p).note(0 TO __SA2LOADER_ROWS - 1, 0 TO __SA2LOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __SA2LOADER_ROWS - 1
            FOR j = 0 TO __SA2LOADER_CHANNELS - 1
                DIM refTrk AS LONG: refTrk = trackOrd(p, j)
                IF refTrk > 0 _ANDALSO refTrk <= __SA2LOADER_MAX_TRACKS THEN
                    player.pattern(p).note(r, j) = tracks(refTrk - 1, r)
                ELSE
                    player.pattern(p).note(r, j).note = __MODPLAYER_NOTE_NONE
                    player.pattern(p).note(r, j).volume = __MODPLAYER_NOTE_NO_VOLUME
                END IF
            NEXT j
        NEXT r
    NEXT p

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    SA2Loader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads a Surprise! AdLib Tracker (.SA2 / .SAT) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION SA2Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    SA2Loader_LoadFromDisk = SA2Loader_LoadFromMemory(player, buffer)
END FUNCTION
