'-----------------------------------------------------------------------------------------------------------------------
' Oktalyzer (OKT / OKTA) Module Loader
' Supports Amiga Oktalyzer IFF modules (4 to 8 channels, 7-bit/8-bit PCM, dynamic PBOD rows, full effects)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __OKTLOADER_MAGIC = "OKTASONG"
CONST __OKTLOADER_MAX_SAMPLES = 36
CONST __OKTLOADER_MAX_ORDERS = 256
CONST __OKTLOADER_MAX_PATTERNS = 256

''' @brief Reads a big-endian unsigned 16-bit integer from a StringFile.
FUNCTION __OKTLoader_ReadBE16 (sf AS StringFile) AS _UNSIGNED INTEGER
    DIM b1 AS _UNSIGNED _BYTE: b1 = StringFile_ReadByte(sf)
    DIM b2 AS _UNSIGNED _BYTE: b2 = StringFile_ReadByte(sf)
    __OKTLoader_ReadBE16 = _SHL(CLNG(b1), 8) OR CLNG(b2)
END FUNCTION

''' @brief Reads a big-endian unsigned 32-bit integer from a StringFile.
FUNCTION __OKTLoader_ReadBE32 (sf AS StringFile) AS _UNSIGNED LONG
    DIM b1 AS _UNSIGNED _BYTE: b1 = StringFile_ReadByte(sf)
    DIM b2 AS _UNSIGNED _BYTE: b2 = StringFile_ReadByte(sf)
    DIM b3 AS _UNSIGNED _BYTE: b3 = StringFile_ReadByte(sf)
    DIM b4 AS _UNSIGNED _BYTE: b4 = StringFile_ReadByte(sf)
    __OKTLoader_ReadBE32 = _SHL(_CAST(_UNSIGNED LONG, b1), 24) OR _SHL(_CAST(_UNSIGNED LONG, b2), 16) OR _SHL(_CAST(_UNSIGNED LONG, b3), 8) OR _CAST(_UNSIGNED LONG, b4)
END FUNCTION

''' @brief Translates an Oktalyzer effect command and operand into MODPlayer representation.
SUB __OKTLoader_TranslateEffect (oktFx AS _UNSIGNED _BYTE, oktOp AS _UNSIGNED _BYTE, outFx AS _UNSIGNED _BYTE, outOp AS _UNSIGNED _BYTE, outNote AS _UNSIGNED _BYTE)
    outFx = 0
    outOp = 0

    SELECT CASE oktFx
        CASE 1 ' Portamento up
            outFx = __MODPLAYER_FX_PORTAMENTO_UP
            outOp = oktOp
        CASE 2 ' Portamento down
            outFx = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOp = oktOp
        CASE 10 ' Arpeggio 3: [-x, 0, +y]
            outFx = __MODPLAYER_FX_OKT_ARP3
            outOp = oktOp
        CASE 11 ' Arpeggio 4: [0, +y, 0, -x]
            outFx = __MODPLAYER_FX_OKT_ARP4
            outOp = oktOp
        CASE 12 ' Arpeggio 5: [+y, +y, 0]
            outFx = __MODPLAYER_FX_OKT_ARP5
            outOp = oktOp
        CASE 13 ' Note slide down (every tick)
            outFx = __MODPLAYER_FX_ROW_NOTE_SLIDE_DOWN
            outOp = oktOp
        CASE 15 ' Filter control (E0x)
            outFx = __MODPLAYER_FX_EXT
            outOp = &H00 OR (oktOp AND &H0F)
        CASE 17 ' Note slide up (every tick)
            outFx = __MODPLAYER_FX_ROW_NOTE_SLIDE_UP
            outOp = oktOp
        CASE 21 ' Note slide down (every row)
            outFx = __MODPLAYER_FX_NOTE_SLIDE_DOWN
            outOp = oktOp
        CASE 25 ' Position jump
            outFx = __MODPLAYER_FX_POSITION_JUMP
            outOp = oktOp
        CASE 27 ' Release (note off)
            IF outNote = __MODPLAYER_NOTE_NONE THEN outNote = __MODPLAYER_NOTE_KEY_OFF
        CASE 28 ' Set speed
            outFx = __MODPLAYER_FX_SPEED
            outOp = oktOp
        CASE 30 ' Note slide up (every row)
            outFx = __MODPLAYER_FX_NOTE_SLIDE_UP
            outOp = oktOp
        CASE 31 ' Volume set / slide / fine slide
            IF oktOp <= &H40 THEN
                outFx = __MODPLAYER_FX_VOLUME
                outOp = oktOp
            ELSEIF oktOp <= &H50 THEN
                outFx = __MODPLAYER_FX_VOLUME_SLIDE
                outOp = oktOp - &H40
            ELSEIF oktOp <= &H60 THEN
                outFx = __MODPLAYER_FX_VOLUME_SLIDE
                outOp = _SHL(oktOp - &H50, 4)
            ELSEIF oktOp <= &H70 THEN
                outFx = __MODPLAYER_FX_EXT
                outOp = &HB0 OR (oktOp - &H60)
            ELSEIF oktOp <= &H80 THEN
                outFx = __MODPLAYER_FX_EXT
                outOp = &HA0 OR (oktOp - &H70)
            END IF
    END SELECT
END SUB

''' @brief Parses and loads an Oktalyzer (.OKT / .OKTA) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the OKT file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION OKTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF LEN(buffer) < 16 THEN EXIT FUNCTION
    IF LEFT$(buffer, 8) <> __OKTLOADER_MAGIC THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer
    DIM fileSize AS _UNSIGNED LONG: fileSize = StringFile_GetSize(memFile)
    StringFile_Seek memFile, 8

    DIM hasCMOD AS _BYTE, hasSAMP AS _BYTE, hasSLEN AS _BYTE
    DIM numChans AS LONG
    DIM chPan(0 TO 7) AS _UNSIGNED _BYTE
    DIM chSplit(0 TO 7) AS _BYTE

    DIM smpCount AS LONG
    DIM smpName(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS STRING
    DIM smpLen(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED LONG
    DIM smpLoopStart(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED LONG
    DIM smpLoopLen(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED LONG
    DIM smpVol(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED _BYTE
    DIM smpMode(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED INTEGER
    DIM smpSlotIdx(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS LONG
    DIM nonEmptySamples AS LONG

    DIM initSpeed AS _UNSIGNED _BYTE: initSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    DIM numPatterns AS LONG
    DIM numOrders AS LONG
    DIM orders(0 TO __OKTLOADER_MAX_ORDERS - 1) AS _UNSIGNED _BYTE

    DIM patBodyOfs(0 TO __OKTLOADER_MAX_PATTERNS - 1) AS _UNSIGNED LONG
    DIM patBodyLen(0 TO __OKTLOADER_MAX_PATTERNS - 1) AS _UNSIGNED LONG
    DIM parsedPats AS LONG

    DIM smpBodyOfs(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED LONG
    DIM smpBodyLen(0 TO __OKTLOADER_MAX_SAMPLES - 1) AS _UNSIGNED LONG
    DIM parsedSmps AS LONG

    ' Pass 1: parse IFF chunks
    DO WHILE StringFile_GetPosition(memFile) + 8 <= fileSize
        DIM chunkId AS STRING: chunkId = StringFile_ReadString(memFile, 4)
        DIM chunkLen AS _UNSIGNED LONG: chunkLen = __OKTLoader_ReadBE32(memFile)
        DIM chunkStart AS _UNSIGNED LONG: chunkStart = StringFile_GetPosition(memFile)
        DIM nextChunk AS _UNSIGNED LONG: nextChunk = chunkStart + chunkLen
        IF nextChunk > fileSize THEN nextChunk = fileSize

        SELECT CASE chunkId
            CASE "CMOD"
                IF hasCMOD _ORELSE chunkLen < 8 THEN EXIT FUNCTION
                hasCMOD = _TRUE
                numChans = 0
                DIM hwCh AS LONG
                FOR hwCh = 0 TO 3
                    DIM flag AS _UNSIGNED INTEGER: flag = __OKTLoader_ReadBE16(memFile)
                    DIM panVal AS _UNSIGNED _BYTE
                    IF hwCh = 0 _ORELSE hwCh = 3 THEN panVal = 48 ELSE panVal = 208
                    IF flag = 0 THEN
                        IF numChans < 8 THEN
                            chPan(numChans) = panVal
                            chSplit(numChans) = _FALSE
                            numChans = numChans + 1
                        END IF
                    ELSE
                        IF numChans < 7 THEN
                            chPan(numChans) = panVal
                            chSplit(numChans) = _TRUE
                            numChans = numChans + 1
                            chPan(numChans) = panVal
                            chSplit(numChans) = _TRUE
                            numChans = numChans + 1
                        END IF
                    END IF
                NEXT hwCh

            CASE "SAMP"
                IF hasSAMP _ORELSE chunkLen < 32 THEN EXIT FUNCTION
                hasSAMP = _TRUE
                smpCount = _MIN(chunkLen \ 32, __OKTLOADER_MAX_SAMPLES)
                nonEmptySamples = 0
                DIM sIdx AS LONG
                FOR sIdx = 0 TO smpCount - 1
                    DIM rawSmpName AS STRING: rawSmpName = StringFile_ReadString(memFile, 20)
                    DIM nulPos AS LONG: nulPos = INSTR(rawSmpName, CHR$(0))
                    IF nulPos > 0 THEN rawSmpName = LEFT$(rawSmpName, nulPos - 1)
                    smpName(sIdx) = _TRIM$(rawSmpName)
                    smpLen(sIdx) = __OKTLoader_ReadBE32(memFile) AND &HFFFFFFFE~&
                    smpLoopStart(sIdx) = CLNG(__OKTLoader_ReadBE16(memFile)) * 2
                    smpLoopLen(sIdx) = CLNG(__OKTLoader_ReadBE16(memFile)) * 2
                    smpVol(sIdx) = _MIN(__OKTLoader_ReadBE16(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
                    smpMode(sIdx) = __OKTLoader_ReadBE16(memFile)
                    IF smpLen(sIdx) > 0 THEN
                        smpSlotIdx(nonEmptySamples) = sIdx
                        nonEmptySamples = nonEmptySamples + 1
                    END IF
                NEXT sIdx

            CASE "SPEE"
                IF chunkLen >= 2 THEN
                    DIM rawSpd AS _UNSIGNED INTEGER: rawSpd = __OKTLoader_ReadBE16(memFile)
                    IF rawSpd > 0 _ANDALSO rawSpd < 32 THEN initSpeed = rawSpd
                END IF

            CASE "SLEN"
                IF hasSLEN _ORELSE NOT hasCMOD _ORELSE chunkLen < 2 THEN EXIT FUNCTION
                hasSLEN = _TRUE
                numPatterns = _MIN(__OKTLoader_ReadBE16(memFile), __OKTLOADER_MAX_PATTERNS)

            CASE "PLEN"
                IF chunkLen >= 2 THEN
                    numOrders = _MIN(__OKTLoader_ReadBE16(memFile), __OKTLOADER_MAX_ORDERS)
                END IF

            CASE "PATT"
                DIM copyOrd AS LONG: copyOrd = _MIN(numOrders, CLNG(chunkLen))
                DIM oIdx AS LONG
                FOR oIdx = 0 TO copyOrd - 1
                    orders(oIdx) = StringFile_ReadByte(memFile)
                NEXT oIdx

            CASE "PBOD"
                IF parsedPats < __OKTLOADER_MAX_PATTERNS THEN
                    patBodyOfs(parsedPats) = chunkStart
                    patBodyLen(parsedPats) = nextChunk - chunkStart
                    parsedPats = parsedPats + 1
                END IF

            CASE "SBOD"
                IF parsedSmps < __OKTLOADER_MAX_SAMPLES THEN
                    smpBodyOfs(parsedSmps) = chunkStart
                    smpBodyLen(parsedSmps) = nextChunk - chunkStart
                    parsedSmps = parsedSmps + 1
                END IF
        END SELECT

        ' IFF chunks are normally even-aligned if chunkLen is odd
        IF (chunkLen AND 1) <> 0 _ANDALSO nextChunk < fileSize THEN
            nextChunk = nextChunk + 1
        END IF
        StringFile_Seek memFile, nextChunk
    LOOP

    IF NOT hasCMOD _ORELSE NOT hasSAMP _ORELSE NOT hasSLEN _ORELSE numChans = 0 THEN EXIT FUNCTION
    IF numPatterns = 0 THEN numPatterns = parsedPats
    IF numPatterns = 0 THEN EXIT FUNCTION
    IF numOrders = 0 THEN
        numOrders = 1
        orders(0) = 0
    END IF

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.format = MODPLAYER_FORMAT_OKT
    player.song.subtype = "OKTA"
    player.song.channels = numChans
    player.song.isStereo = _TRUE
    player.song.instruments = _MAX(smpCount, 1)
    player.song.patterns = numPatterns
    player.song.orders = numOrders
    player.song.defaultSpeed = initSpeed
    player.song.speed = initSpeed
    player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.BPM = __MODPLAYER_SONG_BPM_DEFAULT
    player.song.useAmigaLimits = _TRUE
    player.song.pcmMasterGain = 0.5!

    SoftSynth_SetTotalVoices player.synth, numChans
    REDIM player.channel(0 TO numChans - 1) AS __MODPLAYERCHANNEL
    DIM c AS LONG
    FOR c = 0 TO numChans - 1
        player.channel(c).defaultPanning = chPan(c)
        player.channel(c).panning = chPan(c)
        player.channel(c).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(c).subtype = __MODPLAYER_INSTRUMENT_PCM
        __MODPlayer_SetChannelPanning player, c, chPan(c)
    NEXT c

    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    FOR oIdx = 0 TO numOrders - 1
        player.order(oIdx) = orders(oIdx)
    NEXT oIdx

    ' Setup instruments and load SBOD sample bodies in order of non-empty SAMP entries
    REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    FOR sIdx = 0 TO smpCount - 1
        player.instrument(sIdx).caption = smpName(sIdx)
        player.instrument(sIdx).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(sIdx).c2Spd = 8363
        player.instrument(sIdx).volume = smpVol(sIdx)
        player.instrument(sIdx).bytesPerSample = 1
        player.instrument(sIdx).channels = 1
        player.instrument(sIdx).length = smpLen(sIdx)
        IF smpLoopLen(sIdx) > 2 _ANDALSO smpLoopStart(sIdx) + smpLoopLen(sIdx) <= smpLen(sIdx) THEN
            player.instrument(sIdx).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(sIdx).loopStart = smpLoopStart(sIdx)
            player.instrument(sIdx).loopEnd = smpLoopStart(sIdx) + smpLoopLen(sIdx)
        ELSE
            player.instrument(sIdx).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(sIdx).loopStart = 0
            player.instrument(sIdx).loopEnd = smpLen(sIdx)
        END IF
    NEXT sIdx

    DIM sbIdx AS LONG
    FOR sbIdx = 0 TO _MIN(nonEmptySamples, parsedSmps) - 1
        DIM dstInst AS LONG: dstInst = smpSlotIdx(sbIdx)
        DIM readLen AS _UNSIGNED LONG: readLen = _MIN(smpLen(dstInst), smpBodyLen(sbIdx))
        IF readLen > 0 THEN
            StringFile_Seek memFile, smpBodyOfs(sbIdx)
            DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
            ' Mode 0 (8-ch) and Mode 2 (both) store 7-bit signed PCM
            IF smpMode(dstInst) = 0 _ORELSE smpMode(dstInst) = 2 THEN
                AudioConv_Convert7BitToS8 rawSmp
            END IF
            SoftSynth_LoadSound player.synth, dstInst, rawSmp, 1, 1
            player.instrument(dstInst).length = readLen
            IF player.instrument(dstInst).loopEnd > readLen THEN player.instrument(dstInst).loopEnd = readLen
        END IF
    NEXT sbIdx

    ' Decode PBOD pattern chunks
    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO numPatterns - 1
        IF p >= parsedPats _ORELSE patBodyLen(p) < 2 THEN
            player.pattern(p).rows = __MODPLAYER_MOD_S3M_ROWS
            REDIM player.pattern(p).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO numChans - 1) AS __MODPLAYERNOTE
            FOR r = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
                FOR c = 0 TO numChans - 1
                    player.pattern(p).note(r, c).note = __MODPLAYER_NOTE_NONE
                    player.pattern(p).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
                NEXT c
            NEXT r
            _CONTINUE
        END IF

        StringFile_Seek memFile, patBodyOfs(p)
        DIM pRows AS LONG: pRows = __OKTLoader_ReadBE16(memFile)
        IF pRows < 1 THEN pRows = __MODPLAYER_MOD_S3M_ROWS
        IF pRows > 256 THEN pRows = 256
        player.pattern(p).rows = pRows
        REDIM player.pattern(p).note(0 TO pRows - 1, 0 TO numChans - 1) AS __MODPLAYERNOTE

        FOR r = 0 TO pRows - 1
            FOR c = 0 TO numChans - 1
                DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
                DIM nIns AS _UNSIGNED _BYTE: nIns = 0
                DIM nFx AS _UNSIGNED _BYTE: nFx = 0
                DIM nOp AS _UNSIGNED _BYTE: nOp = 0

                IF StringFile_GetPosition(memFile) + 4 <= patBodyOfs(p) + patBodyLen(p) THEN
                    DIM rawNote AS _UNSIGNED _BYTE: rawNote = StringFile_ReadByte(memFile)
                    DIM rawIns AS _UNSIGNED _BYTE: rawIns = StringFile_ReadByte(memFile)
                    DIM rawFx AS _UNSIGNED _BYTE: rawFx = StringFile_ReadByte(memFile)
                    DIM rawOp AS _UNSIGNED _BYTE: rawOp = StringFile_ReadByte(memFile)

                    IF rawNote > 0 THEN
                        ' Oktalyzer note 1 = C-4 (index 48 in our 11-octave table)
                        nNote = _CLAMP(47 + CLNG(rawNote), 0, __MODPLAYER_NOTE_NONE - 1)
                        nIns = 1 + rawIns
                    END IF

                    __OKTLoader_TranslateEffect rawFx, rawOp, nFx, nOp, nNote
                END IF

                player.pattern(p).note(r, c).note = nNote
                player.pattern(p).note(r, c).instrument = nIns
                player.pattern(p).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME
                player.pattern(p).note(r, c).effect(0) = nFx
                player.pattern(p).note(r, c).operand(0) = nOp
            NEXT c
        NEXT r
    NEXT p

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    OKTLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Parses and loads an Oktalyzer (.OKT / .OKTA) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the OKT module.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION OKTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buf AS STRING: buf = File_Load(fileName)
    IF LEN(buf) = 0 THEN EXIT FUNCTION
    OKTLoader_LoadFromDisk = OKTLoader_LoadFromMemory(player, buf)
END FUNCTION
