'-----------------------------------------------------------------------------------------------------------------------
' SoundFX v1.3 / v2.0 (SFX) Module Loader
' Supports 15-sample (v1.3) and 31-sample (v2.0) Amiga SoundFX modules with full effect translation
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../common/String.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../audio/MODPlayer.bi'

CONST __SFXLOADER_CHANNELS = 4
CONST __SFXLOADER_ROWS = 64

''' @brief Reads a big-endian unsigned 16-bit integer from a StringFile.
FUNCTION __SFXLoader_ReadBE16 (sf AS StringFile) AS _UNSIGNED INTEGER
    DIM b1 AS _UNSIGNED _BYTE: b1 = StringFile_ReadByte(sf)
    DIM b2 AS _UNSIGNED _BYTE: b2 = StringFile_ReadByte(sf)
    __SFXLoader_ReadBE16 = _SHL(CLNG(b1), 8) OR CLNG(b2)
END FUNCTION

''' @brief Reads a big-endian unsigned 32-bit integer from a StringFile.
FUNCTION __SFXLoader_ReadBE32 (sf AS StringFile) AS _UNSIGNED LONG
    DIM b1 AS _UNSIGNED _BYTE: b1 = StringFile_ReadByte(sf)
    DIM b2 AS _UNSIGNED _BYTE: b2 = StringFile_ReadByte(sf)
    DIM b3 AS _UNSIGNED _BYTE: b3 = StringFile_ReadByte(sf)
    DIM b4 AS _UNSIGNED _BYTE: b4 = StringFile_ReadByte(sf)
    __SFXLoader_ReadBE32 = _SHL(_CAST(_UNSIGNED LONG, b1), 24) OR _SHL(_CAST(_UNSIGNED LONG, b2), 16) OR _SHL(_CAST(_UNSIGNED LONG, b3), 8) OR _CAST(_UNSIGNED LONG, b4)
END FUNCTION

''' @brief Attempts to load a SoundFX v1.3 (15 samples) or v2.0 (31 samples) module.
FUNCTION __SFXLoader_LoadVariant (player AS MODPlayer, buffer AS STRING, nIns AS LONG) AS _BYTE
    SHARED __MODPlayer_PeriodTable() AS _UNSIGNED INTEGER
    DIM fileSize AS _UNSIGNED LONG: fileSize = LEN(buffer)
    DIM magicOfs AS _UNSIGNED LONG: magicOfs = nIns * 4
    DIM minHeader AS _UNSIGNED LONG: minHeader = magicOfs + 20 + nIns * 30 + 130
    IF fileSize < minHeader THEN EXIT FUNCTION
    IF MID$(buffer, magicOfs + 1, 4) <> "SONG" THEN EXIT FUNCTION

    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    DIM insSize(0 TO 30) AS _UNSIGNED LONG
    DIM i AS LONG
    FOR i = 0 TO nIns - 1
        insSize(i) = __SFXLoader_ReadBE32(memFile)
    NEXT i

    StringFile_Seek memFile, magicOfs + 4
    DIM delayVal AS _UNSIGNED INTEGER: delayVal = __SFXLoader_ReadBE16(memFile)
    IF delayVal < 178 THEN EXIT FUNCTION
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 14 ' unknown bytes

    DIM bpm AS LONG: bpm = _CLAMP((14565& * 122&) \ CLNG(delayVal), 32, 255)

    DIM smpName(0 TO 30) AS STRING
    DIM smpFt(0 TO 30) AS _UNSIGNED _BYTE
    DIM smpVol(0 TO 30) AS _UNSIGNED _BYTE
    DIM smpLoopStart(0 TO 30) AS _UNSIGNED LONG
    DIM smpLoopLen(0 TO 30) AS _UNSIGNED LONG

    FOR i = 0 TO nIns - 1
        smpName(i) = String_MakePrintable(StringFile_ReadString(memFile, 22))
        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2 ' length words (insSize table is authoritative)
        smpFt(i) = StringFile_ReadByte(memFile)
        smpVol(i) = _MIN(StringFile_ReadByte(memFile), __MODPLAYER_INSTRUMENT_VOLUME_MAX)
        smpLoopStart(i) = __SFXLoader_ReadBE16(memFile) ' bytes
        smpLoopLen(i) = CLNG(__SFXLoader_ReadBE16(memFile)) * 2 ' words -> bytes
    NEXT i

    DIM songLen AS _UNSIGNED _BYTE: songLen = StringFile_ReadByte(memFile)
    DIM restartPos AS _UNSIGNED _BYTE: restartPos = StringFile_ReadByte(memFile)
    IF songLen = 0 _ORELSE songLen > 127 THEN EXIT FUNCTION

    DIM orders(0 TO 127) AS _UNSIGNED _BYTE
    DIM numPats AS LONG: numPats = 0
    FOR i = 0 TO 127
        orders(i) = StringFile_ReadByte(memFile)
        IF i < songLen _ANDALSO orders(i) > numPats THEN numPats = orders(i)
    NEXT i
    numPats = numPats + 1

    IF StringFile_GetPosition(memFile) + CLNG(numPats) * 1024& > fileSize THEN EXIT FUNCTION

    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION
    __MODPlayer_InitializeSong player
    __MODPlayer_LoadTables

    player.song.format = MODPLAYER_FORMAT_SFX
    IF nIns = 15 THEN player.song.subtype = "SFX1" ELSE player.song.subtype = "SFX2"
    player.song.channels = __SFXLOADER_CHANNELS
    player.song.isStereo = _TRUE
    player.song.instruments = nIns
    player.song.patterns = numPats
    player.song.orders = songLen
    IF restartPos < songLen THEN player.song.endJumpOrder = restartPos
    player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.speed = __MODPLAYER_SONG_SPEED_DEFAULT
    player.song.defaultBPM = bpm
    player.song.BPM = bpm
    player.song.useAmigaLimits = _TRUE
    player.song.pcmMasterGain = 0.5!

    SoftSynth_SetTotalVoices player.synth, __SFXLOADER_CHANNELS
    REDIM player.channel(0 TO __SFXLOADER_CHANNELS - 1) AS __MODPLAYERCHANNEL
    DIM ch AS LONG
    FOR ch = 0 TO __SFXLOADER_CHANNELS - 1
        player.channel(ch).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.channel(ch).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        IF ch = 0 _ORELSE ch = 3 THEN
            player.channel(ch).defaultPanning = 64
        ELSE
            player.channel(ch).defaultPanning = 192
        END IF
        player.channel(ch).panning = player.channel(ch).defaultPanning
        __MODPlayer_SetChannelPanning player, ch, player.channel(ch).panning
    NEXT ch

    REDIM player.order(0 TO CLNG(songLen) - 1) AS _UNSIGNED INTEGER
    FOR i = 0 TO CLNG(songLen) - 1
        player.order(i) = orders(i)
    NEXT i

    ' Decode patterns (4 bytes per ProTracker-style cell)
    REDIM player.pattern(0 TO numPats - 1) AS __MODPLAYERPATTERN
    DIM p AS LONG, r AS LONG, c AS LONG, period AS _UNSIGNED INTEGER
    DIM e0 AS _UNSIGNED _BYTE, e1 AS _UNSIGNED _BYTE, e2 AS _UNSIGNED _BYTE, e3 AS _UNSIGNED _BYTE
    FOR p = 0 TO numPats - 1
        player.pattern(p).rows = __SFXLOADER_ROWS
        REDIM player.pattern(p).note(0 TO __SFXLOADER_ROWS - 1, 0 TO __SFXLOADER_CHANNELS - 1) AS __MODPLAYERNOTE
        FOR r = 0 TO __SFXLOADER_ROWS - 1
            FOR ch = 0 TO __SFXLOADER_CHANNELS - 1
                e0 = StringFile_ReadByte(memFile)
                e1 = StringFile_ReadByte(memFile)
                e2 = StringFile_ReadByte(memFile)
                e3 = StringFile_ReadByte(memFile)

                DIM nInsCell AS _UNSIGNED _BYTE: nInsCell = (e0 AND &HF0) OR _SHR(e2, 4)
                IF nInsCell > nIns THEN nInsCell = 0
                period = _SHL(CLNG(e0 AND &H0F), 8) OR e1

                DIM nNote AS _UNSIGNED _BYTE: nNote = __MODPLAYER_NOTE_NONE
                IF period > 0 THEN
                    FOR c = 0 TO 107
                        IF period >= __MODPlayer_PeriodTable(c + 24) THEN
                            nNote = c
                            EXIT FOR
                        END IF
                    NEXT c
                END IF

                DIM nFx AS _UNSIGNED _BYTE: nFx = 0
                DIM nOp AS _UNSIGNED _BYTE: nOp = 0
                SELECT CASE e2 AND &H0F
                    CASE 1 ' Arpeggio
                        nFx = __MODPLAYER_FX_ARPEGGIO
                        nOp = e3
                    CASE 2 ' Pitch bend (high nibble = down, low nibble = up)
                        IF _SHR(e3, 4) > 0 THEN
                            nFx = __MODPLAYER_FX_PORTAMENTO_DOWN
                            nOp = _SHR(e3, 4)
                        ELSEIF (e3 AND &H0F) > 0 THEN
                            nFx = __MODPLAYER_FX_PORTAMENTO_UP
                            nOp = e3 AND &H0F
                        END IF
                    CASE 3 ' LED filter on
                        nFx = __MODPLAYER_FX_EXT
                        nOp = &H01
                    CASE 4 ' LED filter off
                        nFx = __MODPLAYER_FX_EXT
                        nOp = &H00
                    CASE 5 ' Add to instrument volume
                        nFx = __MODPLAYER_FX_SFX_VOL_ADD
                        nOp = e3
                    CASE 6 ' Subtract from instrument volume
                        nFx = __MODPLAYER_FX_SFX_VOL_SUB
                        nOp = e3
                    CASE 7 ' Add value to period (pitch slide down toward base + xx)
                        nFx = __MODPLAYER_FX_SFX_PITCH_ADD
                        nOp = e3
                    CASE 8 ' Subtract value from period (pitch slide up toward base - xx)
                        nFx = __MODPLAYER_FX_SFX_PITCH_SUB
                        nOp = e3
                END SELECT

                player.pattern(p).note(r, ch).note = nNote
                player.pattern(p).note(r, ch).instrument = nInsCell
                player.pattern(p).note(r, ch).volume = __MODPLAYER_NOTE_NO_VOLUME
                player.pattern(p).note(r, ch).effect(0) = nFx
                player.pattern(p).note(r, ch).operand(0) = nOp
            NEXT ch
        NEXT r
    NEXT p

    ' Configure instruments and load signed 8-bit PCM samples (skip insSize <= 2 per sfx_load.c)
    REDIM player.instrument(0 TO nIns - 1) AS __MODPLAYERINSTRUMENT
    FOR i = 0 TO nIns - 1
        player.instrument(i).caption = smpName(i)
        player.instrument(i).subtype = __MODPLAYER_INSTRUMENT_PCM
        player.instrument(i).c2Spd = __MODPlayer_GetC2Spd(smpFt(i) AND &H0F)
        player.instrument(i).volume = smpVol(i)
        player.instrument(i).bytesPerSample = 1
        player.instrument(i).channels = 1
        player.instrument(i).length = insSize(i)

        IF smpLoopLen(i) > 2 _ANDALSO smpLoopStart(i) + smpLoopLen(i) <= insSize(i) THEN
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            player.instrument(i).loopStart = smpLoopStart(i)
            player.instrument(i).loopEnd = smpLoopStart(i) + smpLoopLen(i)
        ELSE
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = insSize(i)
        END IF

        IF insSize(i) > 2 _ANDALSO StringFile_GetPosition(memFile) < fileSize THEN
            DIM readLen AS _UNSIGNED LONG: readLen = _MIN(insSize(i), fileSize - StringFile_GetPosition(memFile))
            DIM rawSmp AS STRING: rawSmp = StringFile_ReadString(memFile, readLen)
            SoftSynth_LoadSound player.synth, i, rawSmp, 1, 1
            player.instrument(i).length = readLen
            IF player.instrument(i).loopEnd > readLen THEN player.instrument(i).loopEnd = readLen
        ELSE
            player.instrument(i).length = 0
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = 0
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
        END IF
    NEXT i

    player.initialized = _TRUE
    __SFXLoader_LoadVariant = _TRUE
END FUNCTION

''' @brief Parses and loads a SoundFX v1.3 or v2.0 (.SFX) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the SFX file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION SFXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    IF __SFXLoader_LoadVariant(player, buffer, 15) THEN
        SFXLoader_LoadFromMemory = _TRUE
        EXIT FUNCTION
    END IF
    SFXLoader_LoadFromMemory = __SFXLoader_LoadVariant(player, buffer, 31)
END FUNCTION

''' @brief Loads a SoundFX (.SFX) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION SFXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    DIM buffer AS STRING: buffer = File_Load(fileName)
    IF LEN(buffer) = 0 THEN EXIT FUNCTION
    SFXLoader_LoadFromDisk = SFXLoader_LoadFromMemory(player, buffer)
END FUNCTION
