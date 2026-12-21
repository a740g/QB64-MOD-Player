'-----------------------------------------------------------------------------------------------------------------------
' HSC-Tracker (HSC) Module Loader
' Supports 9-channel OPL2 HSC modules (128 instruments, 51-entry orderlist, up to 50 patterns, 18.2 Hz)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __HSCLOADER_INST_COUNT = 128
CONST __HSCLOADER_INST_SIZE = 12
CONST __HSCLOADER_INST_BYTES = 1536
CONST __HSCLOADER_ORDER_MAX = 51
CONST __HSCLOADER_HEADER_SIZE = 1587
CONST __HSCLOADER_PAT_SIZE = 1152 ' 64 rows * 9 channels * 2 bytes
CONST __HSCLOADER_MAX_PATTERNS = 50
CONST __HSCLOADER_MAX_SIZE = 59187
CONST __HSCLOADER_CHANNELS = 9
CONST __HSCLOADER_ROWS = 64

''' @brief Parses and loads an HSC-Tracker (.HSC) OPL2 module from a memory buffer.
''' Because HSC has no magic header, strict size/order/cell validation is enforced;
''' call this loader last in format detection.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the HSC file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION HSCLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    IF fileSize < __HSCLOADER_HEADER_SIZE + __HSCLOADER_PAT_SIZE THEN EXIT FUNCTION

    DIM patBytes AS _UNSIGNED LONG: patBytes = fileSize - __HSCLOADER_HEADER_SIZE
    IF fileSize > __HSCLOADER_MAX_SIZE + 64 THEN EXIT FUNCTION

    DIM numPatterns AS LONG: numPatterns = patBytes \ __HSCLOADER_PAT_SIZE
    IF numPatterns < 1 _ORELSE numPatterns > __HSCLOADER_MAX_PATTERNS THEN EXIT FUNCTION
    patBytes = CLNG(numPatterns) * __HSCLOADER_PAT_SIZE

    ' Strict content checks to reject non-HSC binaries
    DIM hasNonZeroInst AS _BYTE: hasNonZeroInst = _FALSE
    DIM i AS LONG
    FOR i = 1 TO 9 * __HSCLOADER_INST_SIZE
        IF ASC(buffer, i) <> 0 THEN hasNonZeroInst = _TRUE: EXIT FOR
    NEXT i
    IF NOT hasNonZeroInst THEN EXIT FUNCTION

    DIM rawOrder(0 TO __HSCLOADER_ORDER_MAX - 1) AS _UNSIGNED _BYTE
    FOR i = 0 TO __HSCLOADER_ORDER_MAX - 1
        rawOrder(i) = ASC(buffer, __HSCLOADER_INST_BYTES + i + 1)
    NEXT i
    IF rawOrder(0) >= numPatterns THEN EXIT FUNCTION

    DIM numOrders AS LONG: numOrders = 0
    DIM endJump AS LONG: endJump = 0
    DIM orders(0 TO __HSCLOADER_ORDER_MAX - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO __HSCLOADER_ORDER_MAX - 1
        DIM ob AS _UNSIGNED _BYTE: ob = rawOrder(i)
        IF ob >= &HB2 THEN
            EXIT FOR
        ELSEIF (ob AND &H80) <> 0 THEN
            endJump = ob AND &H7F
            orders(numOrders) = __MODPLAYER_PATTERN_END
            numOrders = numOrders + 1
            EXIT FOR
        ELSEIF ob >= numPatterns THEN
            EXIT FOR
        ELSE
            orders(numOrders) = ob
            numOrders = numOrders + 1
        END IF
    NEXT i
    IF numOrders = 0 THEN EXIT FUNCTION
    IF endJump >= numOrders THEN endJump = 0

    ' Verify pattern bytes are valid HSC note/instrument events and contain at least one event
    ' Real HSC files may contain note values >= 97 (treated as key-off/pause per AdPlug hsc.cpp).
    DIM patBase AS _UNSIGNED LONG: patBase = __HSCLOADER_HEADER_SIZE + 1
    DIM hasEvent AS _BYTE: hasEvent = _FALSE
    DIM idx AS _UNSIGNED LONG
    FOR idx = patBase TO patBase + patBytes - 2 STEP 2
        DIM nb AS _UNSIGNED _BYTE: nb = ASC(buffer, idx)
        DIM eb AS _UNSIGNED _BYTE: eb = ASC(buffer, idx + 1)
        IF (nb AND &H80) <> 0 THEN
            IF eb >= __HSCLOADER_INST_COUNT THEN EXIT FUNCTION
            hasEvent = _TRUE
        ELSEIF nb > 0 _ORELSE eb <> 0 THEN
            hasEvent = _TRUE
        END IF
    NEXT idx
    IF NOT hasEvent THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    player.song.caption = "Untitled HSC"
    player.song.format = MODPLAYER_FORMAT_HSC
    player.song.subtype = "HSC "
    player.song.channels = __HSCLOADER_CHANNELS
    player.song.isStereo = _FALSE
    player.song.hasFMChannels = _TRUE
    player.song.patterns = numPatterns
    player.song.orders = numOrders
    player.song.endJumpOrder = endJump
    player.song.defaultSpeed = 2
    player.song.speed = 2
    player.song.defaultBPM = 46 ' Fixed 18.2 Hz PC timer
    player.song.BPM = 46
    player.song.pcmMasterGain = 1.0!
    player.song.fmMasterGain = 1.0!
    player.song.globalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.defaultGlobalVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX

    SoftSynth_SetTotalVoices player.synth, __HSCLOADER_CHANNELS
    REDIM player.channel(0 TO __HSCLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    DIM c AS LONG
    FOR c = 0 TO __HSCLOADER_CHANNELS - 1
        player.channel(c).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.channel(c).oplChannel = c
        player.channel(c).instrument = c ' HSC channels 0..8 default to instruments 0..8 (0-based)
        player.channel(c).panning = 128
        player.channel(c).defaultPanning = 128
        player.channel(c).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    NEXT c

    REDIM player.order(0 TO numOrders - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO numOrders - 1
        player.order(i) = orders(i)
    NEXT i

    ' Load 128 instruments (remapped to S3M adlib() layout; KSL bit-flipped per HSC spec)
    player.song.instruments = __HSCLOADER_INST_COUNT
    REDIM player.instrument(0 TO __HSCLOADER_INST_COUNT - 1) AS __MODPLAYERINSTRUMENT
    DIM posPtr AS _UNSIGNED LONG: posPtr = 1
    FOR i = 0 TO __HSCLOADER_INST_COUNT - 1
        DIM cFlags AS _UNSIGNED _BYTE: cFlags = ASC(buffer, posPtr)
        DIM mFlags AS _UNSIGNED _BYTE: mFlags = ASC(buffer, posPtr + 1)
        DIM cKslVol AS _UNSIGNED _BYTE: cKslVol = ASC(buffer, posPtr + 2)
        DIM mKslVol AS _UNSIGNED _BYTE: mKslVol = ASC(buffer, posPtr + 3)
        DIM cAD AS _UNSIGNED _BYTE: cAD = ASC(buffer, posPtr + 4)
        DIM mAD AS _UNSIGNED _BYTE: mAD = ASC(buffer, posPtr + 5)
        DIM cSR AS _UNSIGNED _BYTE: cSR = ASC(buffer, posPtr + 6)
        DIM mSR AS _UNSIGNED _BYTE: mSR = ASC(buffer, posPtr + 7)
        DIM fbConn AS _UNSIGNED _BYTE: fbConn = ASC(buffer, posPtr + 8)
        DIM cWave AS _UNSIGNED _BYTE: cWave = ASC(buffer, posPtr + 9)
        DIM mWave AS _UNSIGNED _BYTE: mWave = ASC(buffer, posPtr + 10)
        DIM rawTune AS _BYTE: rawTune = _CAST(_BYTE, ASC(buffer, posPtr + 11))
        posPtr = posPtr + __HSCLOADER_INST_SIZE

        ' HSC stores KSL bit 7 XORed with bit 6 (AdPlug hsc.cpp:56-57)
        cKslVol = cKslVol XOR _SHL(cKslVol AND &H40, 1)
        mKslVol = mKslVol XOR _SHL(mKslVol AND &H40, 1)

        ' Signed arithmetic shift right by 4 for slide/finetune
        DIM fineTune AS LONG
        IF rawTune < 0 THEN
            fineTune = (CLNG(rawTune) - 15) \ 16
        ELSE
            fineTune = CLNG(rawTune) \ 16
        END IF

        player.instrument(i).caption = "HSC Inst" + STR$(i + 1)
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
        player.instrument(i).c2Spd = 8363
        player.instrument(i).channels = 1
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).volume = _CLAMP(63 - (cKslVol AND 63), 0, __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        player.instrument(i).adlib(0) = mFlags
        player.instrument(i).adlib(1) = cFlags
        player.instrument(i).adlib(2) = mKslVol
        player.instrument(i).adlib(3) = cKslVol
        player.instrument(i).adlib(4) = mAD
        player.instrument(i).adlib(5) = cAD
        player.instrument(i).adlib(6) = mSR
        player.instrument(i).adlib(7) = cSR
        player.instrument(i).adlib(8) = mWave
        player.instrument(i).adlib(9) = cWave
        player.instrument(i).adlib(10) = fbConn
        player.instrument(i).adlib(11) = _CAST(_UNSIGNED _BYTE, _CAST(_BYTE, fineTune))
    NEXT i

    ' Decode patterns (64 rows x 9 channels x 2 bytes)
    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    posPtr = patBase
    FOR p = 0 TO numPatterns - 1
        player.pattern(p).rows = __HSCLOADER_ROWS
        REDIM player.pattern(p).note(0 TO __HSCLOADER_ROWS - 1, 0 TO __HSCLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __HSCLOADER_ROWS - 1
            FOR c = 0 TO __HSCLOADER_CHANNELS - 1
                DIM bNote AS _UNSIGNED _BYTE: bNote = ASC(buffer, posPtr)
                DIM bFx AS _UNSIGNED _BYTE: bFx = ASC(buffer, posPtr + 1)
                posPtr = posPtr + 2

                player.pattern(p).note(r, c).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, c).volume = __MODPLAYER_NOTE_NO_VOLUME

                IF (bNote AND &H80) <> 0 THEN
                    ' In HSC, high-bit note byte selects instrument from the effect byte
                    player.pattern(p).note(r, c).instrument = (bFx AND &H7F) + 1
                ELSE
                    IF bNote = &H7F _ORELSE bNote >= 97 THEN
                        player.pattern(p).note(r, c).note = __MODPLAYER_NOTE_KEY_OFF
                    ELSEIF bNote >= 1 _ANDALSO bNote <= 96 THEN
                        player.pattern(p).note(r, c).note = bNote
                    END IF

                    DIM fxHi AS _UNSIGNED _BYTE: fxHi = _SHR(bFx, 4)
                    DIM fxLo AS _UNSIGNED _BYTE: fxLo = bFx AND &H0F

                    SELECT CASE bFx
                        CASE &H01 ' Pattern break to next pattern
                            player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_PATTERN_BREAK
                            player.pattern(p).note(r, c).operand(0) = 0
                        CASE &H03 ' Fade main volume in over 32 rows
                            player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_HSC_FADE_IN
                            player.pattern(p).note(r, c).operand(0) = 0
                        CASE &H05 ' Percussion (6-voice melody + rhythm) mode on
                            player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_RHYTHM_MODE
                            player.pattern(p).note(r, c).operand(0) = 1
                        CASE &H06 ' Percussion mode off
                            player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_RHYTHM_MODE
                            player.pattern(p).note(r, c).operand(0) = 0
                        CASE ELSE
                            SELECT CASE fxHi
                                CASE &H1 ' Manual frequency slide up
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_FINE_SLIDE_UP
                                    player.pattern(p).note(r, c).operand(0) = fxLo
                                CASE &H2 ' Manual frequency slide down
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_FINE_SLIDE_DOWN
                                    player.pattern(p).note(r, c).operand(0) = fxLo
                                CASE &H5 ' Percussion key trigger mask
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_RHYTHM_KEY
                                    player.pattern(p).note(r, c).operand(0) = fxLo
                                CASE &H6 ' Set channel feedback (0..7)
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_FEEDBACK
                                    player.pattern(p).note(r, c).operand(0) = fxLo AND 7
                                CASE &HA ' Set carrier volume (attenuation = fxLo * 4)
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_CAR_VOL
                                    player.pattern(p).note(r, c).operand(0) = 63 - _SHL(fxLo, 2)
                                CASE &HB ' Set modulator volume (attenuation = fxLo * 4)
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_MOD_VOL
                                    player.pattern(p).note(r, c).operand(0) = 63 - _SHL(fxLo, 2)
                                CASE &HC ' Set instrument volume (carrier + additive mod)
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_FM_INST_VOL
                                    player.pattern(p).note(r, c).operand(0) = 63 - _SHL(fxLo, 2)
                                CASE &HD ' Position jump
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_POSITION_JUMP
                                    player.pattern(p).note(r, c).operand(0) = fxLo
                                CASE &HF ' Set speed (1..16)
                                    player.pattern(p).note(r, c).effect(0) = __MODPLAYER_FX_SPEED
                                    player.pattern(p).note(r, c).operand(0) = fxLo + 1
                            END SELECT
                    END SELECT
                END IF
            NEXT c
        NEXT r
    NEXT p

    __MODPlayer_LoadTables
    player.initialized = _TRUE
    HSCLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads an HSC-Tracker (.HSC) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION HSCLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    HSCLoader_LoadFromDisk = HSCLoader_LoadFromMemory(player, buffer)
END FUNCTION
