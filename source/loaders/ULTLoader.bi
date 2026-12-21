'-----------------------------------------------------------------------------------------------------------------------
' UltraTracker (ULT) Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'
'$INCLUDE:'../audio/SoftSynth.bi'
'$INCLUDE:'../common/String.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../audio/AudioConv.bi'

CONST __ULTLOADER_MAGIC_PREFIX = "MAS_UTrack_V00"
CONST __ULTLOADER_HEADER_MIN_SIZE = 48
CONST __ULTLOADER_MAX_SAMPLES = 64
CONST __ULTLOADER_MAX_CHANNELS = 32
CONST __ULTLOADER_MAX_PATTERNS = 128
CONST __ULTLOADER_DEFAULT_BPM = 125
CONST __ULTLOADER_DEFAULT_SPEED = 6

''' @brief Translates an UltraTracker effect nibble and parameter into a MODPlayer effect or volume.
''' @param cmd 4-bit effect command nibble (0-15).
''' @param param 8-bit effect parameter.
''' @param version Tracker version (1=v1.3, 2=v1.4, 3=v1.5, 4=v1.6).
''' @param outEffect Output MODPlayer effect constant.
''' @param outOperand Output effect parameter.
''' @param outVolume Output volume (0-64), or __MODPLAYER_NOTE_NO_VOLUME (255) if not a volume command.
SUB __ULTLoader_TranslateEffect (cmd AS _UNSIGNED _BYTE, param AS _UNSIGNED _BYTE, version AS _UNSIGNED _BYTE, outEffect AS _UNSIGNED _BYTE, outOperand AS _UNSIGNED _BYTE, outVolume AS _UNSIGNED _BYTE)
    outEffect = 0
    outOperand = 0
    outVolume = __MODPLAYER_NOTE_NO_VOLUME

    SELECT CASE cmd AND &H0F
        CASE &H00 ' Arpeggio (only active if param > 0 and version >= 3)
            IF param > 0 AND version >= 3 THEN
                outEffect = __MODPLAYER_FX_ARPEGGIO
                outOperand = param
            END IF

        CASE &H01 ' Portamento Up
            outEffect = __MODPLAYER_FX_PORTAMENTO_UP
            outOperand = param

        CASE &H02 ' Portamento Down
            outEffect = __MODPLAYER_FX_PORTAMENTO_DOWN
            outOperand = param

        CASE &H03 ' Tone Portamento
            outEffect = __MODPLAYER_FX_PORTAMENTO
            outOperand = param

        CASE &H04 ' Vibrato
            outEffect = __MODPLAYER_FX_VIBRATO
            outOperand = param

        CASE &H05 ' Special (501 = disable loop, 502 = reverse one-shot; 50C key-off handled in caller)
            IF version >= 3 THEN
                IF param = 1 THEN
                    outEffect = __MODPLAYER_FX_MDL_SAMPLE_STATUS
                    outOperand = 0
                ELSEIF param = 2 THEN
                    outEffect = __MODPLAYER_FX_MDL_SAMPLE_STATUS
                    outOperand = 2
                END IF
            END IF

        CASE &H07 ' Tremolo (version >= 4)
            IF version >= 4 THEN
                outEffect = __MODPLAYER_FX_TREMOLO
                outOperand = param
            END IF

        CASE &H09 ' Sample Offset (multiples of 1024 GUS bytes -> scale by 4 for 256-byte steps)
            outEffect = __MODPLAYER_FX_SAMPLE_OFFSET
            DIM ofs AS LONG: ofs = CLNG(param) * 4
            IF ofs > 255 THEN ofs = 255
            outOperand = ofs

        CASE &H0A ' Volume Slide
            DIM vsParam AS _UNSIGNED _BYTE: vsParam = param
            IF (vsParam AND &HF0) THEN vsParam = vsParam AND &HF0
            outEffect = __MODPLAYER_FX_VOLUME_SLIDE
            outOperand = vsParam

        CASE &H0B ' Set Panning / Balance (0-15 -> 0-255)
            outEffect = __MODPLAYER_FX_PANNING_8
            outOperand = (param AND &H0F) * 17

        CASE &H0C ' Set Volume (0-255 -> 0-64)
            outVolume = _CLAMP((CLNG(param) * 64 + 128) \ 255, 0, 64)

        CASE &H0D ' Pattern Break (decimal encoded in hex/BCD: 0x20 = row 20)
            outEffect = __MODPLAYER_FX_PATTERN_BREAK
            outOperand = param

        CASE &H0E ' Extended Effects
            DIM eSub AS _UNSIGNED _BYTE: eSub = _SHR(param, 4)
            DIM eVal AS _UNSIGNED _BYTE: eVal = param AND &H0F
            SELECT CASE eSub
                CASE &H01 ' Fine Portamento Up
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &H10 OR eVal
                CASE &H02 ' Fine Portamento Down
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &H20 OR eVal
                CASE &H05 ' Set Finetune
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &H50 OR eVal
                CASE &H06 ' Pattern Loop
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &H60 OR eVal
                CASE &H09 ' Retrigger Note
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &H90 OR eVal
                CASE &H0A ' Fine Volume Slide Up
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &HA0 OR eVal
                CASE &H0B ' Fine Volume Slide Down
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &HB0 OR eVal
                CASE &H0C ' Note Cut
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &HC0 OR eVal
                CASE &H0D ' Note Delay
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &HD0 OR eVal
                CASE &H0E ' Pattern Delay
                    outEffect = __MODPLAYER_FX_EXT
                    outOperand = &HE0 OR eVal
            END SELECT

        CASE &H0F ' Speed / BPM
            IF param = 0 THEN
                outEffect = __MODPLAYER_FX_SPEED
                outOperand = 6
            ELSEIF param < &H30 THEN
                outEffect = __MODPLAYER_FX_SPEED
                outOperand = param
            ELSE
                outEffect = __MODPLAYER_FX_TEMPO
                outOperand = param
            END IF
    END SELECT
END SUB

''' @brief Parses and loads an UltraTracker (ULT) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the ULT file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION ULTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    IF StringFile_GetSize(memFile) < __ULTLOADER_HEADER_MIN_SIZE THEN EXIT FUNCTION

    DIM magic AS STRING: magic = StringFile_ReadString(memFile, 15)
    IF LEFT$(magic, 14) <> __ULTLOADER_MAGIC_PREFIX THEN EXIT FUNCTION

    DIM verChar AS _UNSIGNED _BYTE: verChar = ASC(magic, 15)
    IF verChar < 49 _ORELSE verChar > 52 THEN EXIT FUNCTION ' '1' through '4'
    DIM version AS _UNSIGNED _BYTE: version = verChar - 48

    ' Song title (32 bytes)
    DIM songName AS STRING: songName = StringFile_ReadString(memFile, 32)

    ' Song message lines (1 byte)
    DIM msgLines AS _UNSIGNED _BYTE: msgLines = StringFile_ReadByte(memFile)

    ' Initialize player synthesizer and reset song state
    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player

    ' Set song globals
    player.song.caption = String_MakePrintable(String_ConvertToBStr(songName))
    player.song.comment = _STR_EMPTY
    player.song.speed = __ULTLOADER_DEFAULT_SPEED
    player.song.defaultSpeed = __ULTLOADER_DEFAULT_SPEED
    player.song.BPM = __ULTLOADER_DEFAULT_BPM
    player.song.defaultBPM = __ULTLOADER_DEFAULT_BPM
    player.song.useAmigaLimits = _FALSE
    player.song.useAmigaSlides = _FALSE
    player.song.useVolumeOptimization = _FALSE
    player.song.useFilterSFX = _FALSE
    player.song.format = MODPLAYER_FORMAT_ULT
    player.song.hasVolumeColumn = _TRUE
    player.song.hasSecondaryEffect = _TRUE
    player.song.isStereo = _TRUE
    player.song.hasFMChannels = _FALSE
    player.song.subtype = "ULT" + CHR$(verChar)

    ' Read song text message if present (version >= 2)
    IF version >= 2 _ANDALSO msgLines > 0 THEN
        DIM msgBytes AS _UNSIGNED LONG: msgBytes = CLNG(msgLines) * 32
        IF StringFile_GetPosition(memFile) + msgBytes <= StringFile_GetSize(memFile) THEN
            DIM comments AS STRING
            DIM mLine AS LONG
            FOR mLine = 1 TO msgLines
                DIM lineText AS STRING: lineText = _TRIM$(StringFile_ReadString(memFile, 32))
                IF LEN(comments) > 0 THEN
                    comments = comments + _STR_CRLF + lineText
                ELSE
                    comments = lineText
                END IF
            NEXT mLine
            player.song.comment = comments
        ELSE
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + msgBytes
        END IF
    END IF

    IF StringFile_IsEOF(memFile) THEN EXIT FUNCTION

    ' Number of samples
    DIM numSamples AS _UNSIGNED _BYTE: numSamples = StringFile_ReadByte(memFile)
    IF numSamples > __ULTLOADER_MAX_SAMPLES THEN EXIT FUNCTION

    player.song.instruments = numSamples
    IF player.song.instruments > 0 THEN
        REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    END IF

    ' Read sample headers
    DIM smpHdrSize AS LONG: smpHdrSize = 64
    IF version >= 4 THEN smpHdrSize = 66
    DIM s AS LONG
    FOR s = 0 TO player.song.instruments - 1
        IF StringFile_GetPosition(memFile) + smpHdrSize > StringFile_GetSize(memFile) THEN EXIT FUNCTION
        DIM sName AS STRING: sName = StringFile_ReadString(memFile, 32)
        DIM dosName AS STRING: dosName = StringFile_ReadString(memFile, 12)
        DIM loopStart AS _UNSIGNED LONG: loopStart = StringFile_ReadLong(memFile)
        DIM loopEnd AS _UNSIGNED LONG: loopEnd = StringFile_ReadLong(memFile)
        DIM sizeStart AS _UNSIGNED LONG: sizeStart = StringFile_ReadLong(memFile)
        DIM sizeEnd AS _UNSIGNED LONG: sizeEnd = StringFile_ReadLong(memFile)
        DIM volByte AS _UNSIGNED _BYTE: volByte = StringFile_ReadByte(memFile)
        DIM flags AS _UNSIGNED _BYTE: flags = StringFile_ReadByte(memFile)
        DIM c2spd AS _UNSIGNED LONG: c2spd = 8363
        DIM finetune AS INTEGER: finetune = 0

        IF version >= 4 THEN
            c2spd = StringFile_ReadInteger(memFile)
            finetune = _CAST(INTEGER, StringFile_ReadInteger(memFile))
        ELSE
            finetune = _CAST(INTEGER, StringFile_ReadInteger(memFile))
            c2spd = 8363
        END IF

        DIM smpLength AS _UNSIGNED LONG: smpLength = 0
        IF sizeEnd > sizeStart THEN
            smpLength = sizeEnd - sizeStart
        END IF

        ' Apply finetune adjustment
        IF c2spd = 0 THEN c2spd = 8363
        IF finetune <> 0 THEN
            c2spd = _ROUND(c2spd * (2.0! ^ (CSNG(finetune) / 393216.0!)))
            IF c2spd = 0 THEN c2spd = 8363
        END IF

        player.instrument(s).caption = String_MakePrintable(String_ConvertToBStr(sName))
        IF LEN(player.instrument(s).caption) = 0 THEN
            player.instrument(s).caption = String_MakePrintable(String_ConvertToBStr(dosName))
        END IF

        player.instrument(s).length = smpLength
        player.instrument(s).c2Spd = c2spd
        player.instrument(s).volume = _CLAMP((CLNG(volByte) * 64 + 128) \ 255, 0, 64)
        player.instrument(s).channels = 1
        player.instrument(s).subtype = __MODPLAYER_INSTRUMENT_PCM

        IF (flags AND 4) THEN
            player.instrument(s).bytesPerSample = 2 ' 16-bit signed PCM
        ELSE
            player.instrument(s).bytesPerSample = 1 ' 8-bit signed PCM
        END IF

        DIM smpBytes AS _UNSIGNED LONG: smpBytes = smpLength * CLNG(player.instrument(s).bytesPerSample)
        player.instrument(s).length = smpBytes
        player.instrument(s).mdlVolEnv = -1
        player.instrument(s).mdlPanEnv = -1
        player.instrument(s).mdlFrqEnv = -1

        ' Loop setup
        ' In ULT: Bit 3 (8) = loop enable, Bit 4 (16) = bidi loop (only valid when bit 3 is set)
        ' Values: 0/4=no loop, 8/12=forward loop, 24/28=bidi loop (16/20 have no loop bit)
        IF (flags AND 8) <> 0 _ANDALSO smpBytes > 0 _ANDALSO loopEnd > loopStart _ANDALSO loopStart < smpBytes THEN
            DIM safeLoopStart AS _UNSIGNED LONG: safeLoopStart = loopStart
            DIM safeLoopEnd AS _UNSIGNED LONG: safeLoopEnd = _MIN(loopEnd, smpBytes)
            IF player.instrument(s).bytesPerSample = 2 THEN
                safeLoopStart = safeLoopStart AND &HFFFFFFFE~&
                safeLoopEnd = safeLoopEnd AND &HFFFFFFFE~&
            END IF
            IF safeLoopEnd > safeLoopStart THEN
                IF (flags AND 16) <> 0 THEN
                    player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP
                ELSE
                    player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
                END IF
                player.instrument(s).loopStart = safeLoopStart
                player.instrument(s).loopEnd = safeLoopEnd
            ELSE
                player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                player.instrument(s).loopStart = 0
                player.instrument(s).loopEnd = smpBytes
            END IF
        ELSE
            player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(s).loopStart = 0
            player.instrument(s).loopEnd = smpBytes
        END IF
    NEXT s

    ' Read order sequence (256 bytes) + channels + patterns
    IF StringFile_GetPosition(memFile) + 258 > StringFile_GetSize(memFile) THEN EXIT FUNCTION
    DIM rawOrders(0 TO 255) AS _UNSIGNED _BYTE
    DIM oCount AS LONG
    DIM oIdx AS LONG
    FOR oIdx = 0 TO 255
        rawOrders(oIdx) = StringFile_ReadByte(memFile)
    NEXT oIdx

    FOR oIdx = 0 TO 255
        IF rawOrders(oIdx) = 255 THEN EXIT FOR
        oCount = oCount + 1
    NEXT oIdx

    IF oCount = 0 THEN
        oCount = 1
        rawOrders(0) = 0
    END IF

    player.song.orders = oCount
    REDIM player.order(0 TO oCount - 1) AS _UNSIGNED INTEGER
    FOR oIdx = 0 TO oCount - 1
        player.order(oIdx) = rawOrders(oIdx)
    NEXT oIdx

    ' Channels and Patterns count (Base 0)
    DIM numChannels AS _UNSIGNED _BYTE: numChannels = StringFile_ReadByte(memFile) + 1
    DIM numPatterns AS _UNSIGNED _BYTE: numPatterns = StringFile_ReadByte(memFile) + 1

    IF numChannels < 1 _ORELSE numChannels > __ULTLOADER_MAX_CHANNELS THEN EXIT FUNCTION
    IF numPatterns < 1 _ORELSE numPatterns > __ULTLOADER_MAX_PATTERNS THEN EXIT FUNCTION

    player.song.channels = numChannels
    player.song.patterns = numPatterns

    REDIM player.channel(0 TO numChannels - 1) AS __MODPLAYERCHANNEL

    ' Initialize channels and read channel panning table
    DIM ch AS LONG
    DIM panVal AS _UNSIGNED _BYTE
    IF version >= 3 _ANDALSO StringFile_GetPosition(memFile) + numChannels > StringFile_GetSize(memFile) THEN EXIT FUNCTION
    FOR ch = 0 TO numChannels - 1
        IF version >= 3 THEN
            panVal = (StringFile_ReadByte(memFile) AND &H0F) * 17
        ELSE
            IF (ch AND 1) THEN
                panVal = 192
            ELSE
                panVal = 64
            END IF
        END IF
        player.channel(ch).defaultPanning = panVal
        player.channel(ch).panning = panVal
        player.channel(ch).volume = 64
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(ch).playModeOverride = -1
        player.channel(ch).mdlVolEnv = -1
        player.channel(ch).mdlPanEnv = -1
        player.channel(ch).mdlFrqEnv = -1
        player.channel(ch).mdlFadeout = 65536
        player.channel(ch).mdlVolGain = 1.0!
        __MODPlayer_SetChannelPanning player, ch, panVal
    NEXT ch

    ' Allocate patterns (64 rows each)
    REDIM player.pattern(0 TO numPatterns - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG
    FOR p = 0 TO numPatterns - 1
        player.pattern(p).rows = 64
        REDIM player.pattern(p).note(0 TO 63, 0 TO numChannels - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO 63
            FOR ch = 0 TO numChannels - 1
                player.pattern(p).note(r, ch).note = __MODPLAYER_NOTE_NONE
                player.pattern(p).note(r, ch).instrument = 0
                player.pattern(p).note(r, ch).volume = __MODPLAYER_NOTE_NO_VOLUME
                player.pattern(p).note(r, ch).effect(0) = 0
                player.pattern(p).note(r, ch).operand(0) = 0
                player.pattern(p).note(r, ch).effect(1) = 0
                player.pattern(p).note(r, ch).operand(1) = 0
            NEXT ch
        NEXT r
    NEXT p

    ' Read and unpack pattern data (stored channel-by-channel across all patterns;
    ' RLE runs may span pattern boundaries)
    DIM totalChRows AS LONG: totalChRows = CLNG(numPatterns) * 64
    FOR ch = 0 TO numChannels - 1
        DIM chRow AS LONG: chRow = 0
        WHILE chRow < totalChRows AND NOT StringFile_IsEOF(memFile)
            DIM x8 AS _UNSIGNED _BYTE: x8 = StringFile_ReadByte(memFile)
            DIM repeatCount AS _UNSIGNED _BYTE: repeatCount = 1

            IF x8 = &HFC THEN
                IF StringFile_GetPosition(memFile) + 2 > StringFile_GetSize(memFile) THEN EXIT WHILE
                repeatCount = StringFile_ReadByte(memFile)
                x8 = StringFile_ReadByte(memFile)
            END IF

            IF StringFile_GetPosition(memFile) + 4 > StringFile_GetSize(memFile) THEN EXIT WHILE
            DIM insByte AS _UNSIGNED _BYTE: insByte = StringFile_ReadByte(memFile)
            DIM fxtByte AS _UNSIGNED _BYTE: fxtByte = StringFile_ReadByte(memFile)
            DIM f2pByte AS _UNSIGNED _BYTE: f2pByte = StringFile_ReadByte(memFile)
            DIM fxpByte AS _UNSIGNED _BYTE: fxpByte = StringFile_ReadByte(memFile)

            IF repeatCount = 0 THEN repeatCount = 1
            IF chRow + repeatCount > totalChRows THEN repeatCount = totalChRows - chRow

            ' Note decoding
            DIM decNote AS _UNSIGNED _BYTE
            IF x8 >= 1 AND x8 <= 96 THEN
                decNote = x8 + 23
            ELSE
                decNote = __MODPLAYER_NOTE_NONE
            END IF

            ' Instrument
            DIM decIns AS _UNSIGNED INTEGER: decIns = insByte

            ' Effect 1 (primary) and Effect 2 (secondary)
            DIM cmd1 AS _UNSIGNED _BYTE: cmd1 = _SHR(fxtByte, 4)
            DIM param1 AS _UNSIGNED _BYTE: param1 = fxpByte
            DIM cmd2 AS _UNSIGNED _BYTE: cmd2 = fxtByte AND &H0F
            DIM param2 AS _UNSIGNED _BYTE: param2 = f2pByte

            ' Check for Key-off special effect (50C / 5C0 in version >= 3)
            IF (cmd1 = &H05 _ANDALSO ((param1 AND &H0F) = &H0C _ORELSE (param1 AND &HF0) = &HC0) _ANDALSO version >= 3) _ORELSE _
               (cmd2 = &H05 _ANDALSO ((param2 AND &H0F) = &H0C _ORELSE (param2 AND &HF0) = &HC0) _ANDALSO version >= 3) THEN
                decNote = __MODPLAYER_NOTE_KEY_OFF
            END IF

            DIM eff1 AS _UNSIGNED _BYTE, op1 AS _UNSIGNED _BYTE, vol1 AS _UNSIGNED _BYTE
            DIM eff2 AS _UNSIGNED _BYTE, op2 AS _UNSIGNED _BYTE, vol2 AS _UNSIGNED _BYTE
            eff1 = 0: op1 = 0: vol1 = __MODPLAYER_NOTE_NO_VOLUME
            eff2 = 0: op2 = 0: vol2 = __MODPLAYER_NOTE_NO_VOLUME

            ' Special handling for dual/extended 9xx sample offset (1024*param1 + 4*param2 bytes)
            IF cmd1 = &H09 _ANDALSO cmd2 = &H09 THEN
                DIM combinedUnits AS LONG: combinedUnits = CLNG(param1) * 4 + (CLNG(param2) \ 64)
                eff1 = __MODPLAYER_FX_HIGH_OFFSET
                op1 = _SHR(combinedUnits, 8) AND &H0F
                eff2 = __MODPLAYER_FX_SAMPLE_OFFSET
                op2 = combinedUnits AND &HFF
            ELSE
                __ULTLoader_TranslateEffect cmd1, param1, version, eff1, op1, vol1
                __ULTLoader_TranslateEffect cmd2, param2, version, eff2, op2, vol2

                ' Preserve full >64KB offset for single 9xx when the second slot is free
                IF cmd1 = &H09 _ANDALSO (eff2 = 0 _ANDALSO op2 = 0) THEN
                    DIM fullOfs1 AS LONG: fullOfs1 = CLNG(param1) * 4
                    eff1 = __MODPLAYER_FX_HIGH_OFFSET
                    op1 = _SHR(fullOfs1, 8) AND &H0F
                    eff2 = __MODPLAYER_FX_SAMPLE_OFFSET
                    op2 = fullOfs1 AND &HFF
                ELSEIF cmd2 = &H09 _ANDALSO (eff1 = 0 _ANDALSO op1 = 0) THEN
                    DIM fullOfs2 AS LONG: fullOfs2 = CLNG(param2) * 4
                    eff1 = __MODPLAYER_FX_HIGH_OFFSET
                    op1 = _SHR(fullOfs2, 8) AND &H0F
                    eff2 = __MODPLAYER_FX_SAMPLE_OFFSET
                    op2 = fullOfs2 AND &HFF
                ELSEIF cmd1 = &H0F _ANDALSO param1 = 0 _ANDALSO (eff2 = 0 _ANDALSO op2 = 0) THEN
                    ' F00 resets both speed (6) and BPM (125)
                    eff1 = __MODPLAYER_FX_SPEED: op1 = 6
                    eff2 = __MODPLAYER_FX_TEMPO: op2 = 125
                ELSEIF cmd2 = &H0F _ANDALSO param2 = 0 _ANDALSO (eff1 = 0 _ANDALSO op1 = 0) THEN
                    eff1 = __MODPLAYER_FX_SPEED: op1 = 6
                    eff2 = __MODPLAYER_FX_TEMPO: op2 = 125
                END IF
            END IF

            ' Volume
            DIM decVol AS _UNSIGNED _BYTE: decVol = __MODPLAYER_NOTE_NO_VOLUME
            IF vol1 <= 64 THEN decVol = vol1
            IF vol2 <= 64 THEN decVol = vol2

            ' Store both effects directly on the same channel (never steal other channels)
            DIM decEff AS _UNSIGNED _BYTE: decEff = 0
            DIM decOp AS _UNSIGNED _BYTE: decOp = 0
            DIM decEff2 AS _UNSIGNED _BYTE: decEff2 = 0
            DIM decOp2 AS _UNSIGNED _BYTE: decOp2 = 0

            IF eff1 > 0 _ORELSE op1 > 0 THEN
                decEff = eff1: decOp = op1
                IF eff2 > 0 _ORELSE op2 > 0 THEN
                    decEff2 = eff2: decOp2 = op2
                END IF
            ELSEIF eff2 > 0 _ORELSE op2 > 0 THEN
                decEff = eff2: decOp = op2
            END IF

            ' Write to pattern note matrix across repeated rows (may span pattern boundary)
            DIM k AS LONG
            FOR k = 0 TO repeatCount - 1
                DIM absRow AS LONG: absRow = chRow + k
                DIM dstPat AS LONG: dstPat = absRow \ 64
                DIM dstRow AS LONG: dstRow = absRow AND 63
                player.pattern(dstPat).note(dstRow, ch).note = decNote
                player.pattern(dstPat).note(dstRow, ch).instrument = decIns
                player.pattern(dstPat).note(dstRow, ch).volume = decVol
                player.pattern(dstPat).note(dstRow, ch).effect(0) = decEff
                player.pattern(dstPat).note(dstRow, ch).operand(0) = decOp
                player.pattern(dstPat).note(dstRow, ch).effect(1) = decEff2
                player.pattern(dstPat).note(dstRow, ch).operand(1) = decOp2
            NEXT k

            chRow = chRow + repeatCount
        WEND
    NEXT ch

    ' Load sample PCM audio data into SoftSynth
    FOR s = 0 TO player.song.instruments - 1
        IF player.instrument(s).length > 0 THEN
            DIM bytesToRead AS _UNSIGNED LONG
            bytesToRead = player.instrument(s).length
            IF StringFile_GetPosition(memFile) + bytesToRead <= StringFile_GetSize(memFile) THEN
                DIM sampData AS STRING: sampData = StringFile_ReadString(memFile, bytesToRead)
                SoftSynth_LoadSound player.synth, s, sampData, player.instrument(s).bytesPerSample, 1
            ELSE
                ' Truncated sample data - read whatever is left
                DIM remainingBytes AS _UNSIGNED LONG
                remainingBytes = StringFile_GetSize(memFile) - StringFile_GetPosition(memFile)
                IF remainingBytes > 0 THEN
                    DIM partialData AS STRING: partialData = StringFile_ReadString(memFile, remainingBytes)
                    IF player.instrument(s).bytesPerSample = 2 THEN
                        remainingBytes = remainingBytes AND &HFFFFFFFE~&
                    END IF
                    player.instrument(s).length = remainingBytes
                    IF player.instrument(s).loopEnd > remainingBytes THEN player.instrument(s).loopEnd = remainingBytes
                    IF player.instrument(s).loopEnd <= player.instrument(s).loopStart THEN
                        player.instrument(s).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                        player.instrument(s).loopStart = 0
                        player.instrument(s).loopEnd = remainingBytes
                    END IF
                    SoftSynth_LoadSound player.synth, s, partialData, player.instrument(s).bytesPerSample, 1
                END IF
            END IF
        END IF
    NEXT s

    ' Setup master gain and voice panning
    DIM pcmPreAmp AS LONG: pcmPreAmp = _CLAMP(256 \ player.song.channels, 32, 64)
    player.song.pcmMasterGain = CSNG(pcmPreAmp) / 128.0!
    SoftSynth_SetTotalVoices player.synth, numChannels

    FOR ch = 0 TO numChannels - 1
        SoftSynth_SetVoiceBalance player.synth, ch, (CSNG(player.channel(ch).defaultPanning) / 255!) * 2! - 1!
    NEXT ch

    __MODPlayer_LoadTables
    player.initialized = _TRUE

    ULTLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads an UltraTracker (ULT) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION ULTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    ULTLoader_LoadFromDisk = ULTLoader_LoadFromMemory(player, buffer)
END FUNCTION
