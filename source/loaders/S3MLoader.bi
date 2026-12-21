'-----------------------------------------------------------------------------------------------------------------------
' Scream Tracker 3 (S3M) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'
'$INCLUDE:'../audio/SoftSynth.bi'
'$INCLUDE:'../common/String.bi'
'$INCLUDE:'../audio/AudioConv.bi'
'$INCLUDE:'../common/StringFile.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'../audio/Opal.bi'

''' @brief Parses and loads a Scream Tracker 3 (S3M) module from a memory buffer.
''' @param buffer Binary string containing the S3M module data.
''' @return _TRUE if the module was successfully parsed, _FALSE otherwise.
FUNCTION S3MLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
    ' Open the buffer as a StringFile
    DIM memFile AS StringFile
    StringFile_Create memFile, buffer

    ' An S3M file must be at least 48 bytes long to contain the SCRM signature at offset 44
    IF StringFile_GetSize(memFile) < 48 THEN EXIT FUNCTION

    ' Initialize the softsynth sample mixer
    IF NOT SoftSynth_Initialize(player.synth) THEN EXIT FUNCTION

    __MODPlayer_InitializeSong player ' just in case something is playing

    ' Seek to offset 44 (2Ch) in the file & read the file signature
    StringFile_Seek memFile, 44
    player.song.subtype = StringFile_ReadString(memFile, 4) ' 4 bytes

    ' Check if this is really an S3M file
    IF player.song.subtype <> "SCRM" THEN EXIT FUNCTION
    player.song.format = MODPLAYER_FORMAT_S3M
    player.song.hasVolumeColumn = _TRUE

    ' Seek to the beginning of the file and get the song title
    StringFile_Seek memFile, 0
    player.song.caption = String_MakePrintable(StringFile_ReadString(memFile, 28)) ' 28 bytes

    ' Skip past the DOS EOF marker byte, file type byte and expansion / reserved word
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4 ' 4 bytes

    ' Read the song orders (note that this count includes 254 & 255 marker orders)
    player.song.orders = StringFile_ReadInteger(memFile) ' count includes 254/255 markers; trailing 255s trimmed after order table load

    ' Read the number of instruments
    player.song.instruments = StringFile_ReadInteger(memFile)

    ' Read the number of patterns
    player.song.patterns = StringFile_ReadInteger(memFile) ' pattern parapointer count; empty/marker patterns are skipped

    ' Read the 16-bit flags
    DIM word1 AS _UNSIGNED INTEGER: word1 = StringFile_ReadInteger(memFile)

    ' Set individual flags (standard S3M header flags preserved for format fidelity and playback logic)
    player.song.useST2Vibrato = _READBIT(word1, 0)
    player.song.useST2Tempo = _READBIT(word1, 1)
    player.song.useAmigaSlides = _READBIT(word1, 2)
    player.song.useVolumeOptimization = _READBIT(word1, 3)
    player.song.useAmigaLimits = _READBIT(word1, 4)
    player.song.useFilterSFX = _READBIT(word1, 5)
    player.song.useST300VolumeSlides = _READBIT(word1, 6)
    player.song.hasSpecialCustomData = _READBIT(word1, 7)

    '_ECHO "useST2Vibrato =" + STR$(player.song.useST2Vibrato)
    '_ECHO "useST2Tempo =" + STR$(player.song.useST2Tempo)
    '_ECHO "useAmigaSlides =" + STR$(player.song.useAmigaSlides)
    '_ECHO "useVolumeOptimization =" + STR$(player.song.useVolumeOptimization)
    '_ECHO "useAmigaLimits =" + STR$(player.song.useAmigaLimits)
    '_ECHO "useFilterSFX =" + STR$(player.song.useFilterSFX)
    '_ECHO "useST300VolumeSlides =" + STR$(player.song.useST300VolumeSlides)
    '_ECHO "hasSpecialCustomData =" + STR$(player.song.hasSpecialCustomData)

    ' Read "Created with tracker / version" info
    DIM trackerVersion AS _UNSIGNED INTEGER: trackerVersion = StringFile_ReadInteger(memFile)
    '_ECHO "CWT/V = " + HEX$(trackerVersion)

    ' ST3.00 does volumeslides on EVERY tick. So we'll update the flag
    player.song.useST300VolumeSlides = player.song.useST300VolumeSlides _ORELSE (trackerVersion = &H1300)
    '_ECHO "useST300VolumeSlides =" + STR$(player.song.useST300VolumeSlides)

    ' Read the sample format type
    word1 = StringFile_ReadInteger(memFile)
    '_ECHO "Sample Format =" + STR$(word1)
    DIM isUnsignedFormat AS _BYTE: isUnsignedFormat = (word1 = 2)
    '_ECHO "isUnsignedFormat =" + STR$(isUnsignedFormat)

    ' Skip the 4 byte signature
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 4

    ' Read and set the global volume
    DIM byte1 AS _UNSIGNED _BYTE: byte1 = StringFile_ReadByte(memFile)
    '_ECHO "Global volume =" + STR$(byte1)
    IF byte1 > __MODPLAYER_S3M_GLOBAL_VOLUME_MAX THEN byte1 = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    player.song.globalVolume = byte1
    player.song.defaultGlobalVolume = byte1
    SoftSynth_SetGlobalVolume player.synth, byte1 / __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
    '_ECHO "SoftSynth global volume =" + STR$(SoftSynth_GetGlobalVolume)

    ' Read the initial speed value
    player.song.defaultSpeed = StringFile_ReadByte(memFile)
    IF player.song.defaultSpeed = 0 THEN player.song.defaultSpeed = __MODPLAYER_SONG_SPEED_DEFAULT
    '_ECHO "Initial speed =" + STR$(player.song.defaultSpeed)

    ' Read the initial BPM
    player.song.defaultBPM = StringFile_ReadByte(memFile)
    '_ECHO "Initial BPM =" + STR$(player.song.defaultBPM)
    IF player.song.defaultBPM < 32 THEN player.song.defaultBPM = __MODPLAYER_SONG_BPM_DEFAULT ' S3M tempo values below 32 are not BPM values

    ' Read SoundBlaster master volume crap and check if the stereo frag is set
    byte1 = StringFile_ReadByte(memFile)
    '_ECHO "SoundBlaster master volume =" + STR$(byte1)
    DIM isStereo AS _BYTE: isStereo = _READBIT(byte1, 7)
    '_ECHO "isStereo =" + STR$(isStereo)
    player.song.isStereo = isStereo

    DIM rawMasterVol AS _UNSIGNED _BYTE: rawMasterVol = byte1 AND &H7F
    DIM samplePreAmp AS SINGLE
    IF rawMasterVol = 0 THEN
        samplePreAmp = 48!
    ELSEIF rawMasterVol = 2 _ORELSE rawMasterVol = 18 THEN
        samplePreAmp = 32!
    ELSE
        IF rawMasterVol < 16 THEN samplePreAmp = 16! ELSE samplePreAmp = CSNG(rawMasterVol)
    END IF

    IF NOT isStereo THEN
        samplePreAmp = samplePreAmp * (8! / 11!)
        player.song.fmMasterGain = 8! / 11!
    ELSE
        player.song.fmMasterGain = 1.0!
    END IF

    DIM ultraClicks AS _UNSIGNED _BYTE: ultraClicks = StringFile_ReadByte(memFile)

    ' Read and store if we have to load default pan values later
    byte1 = StringFile_ReadByte(memFile)
    '_ECHO "Default panning =" + STR$(byte1)
    DIM useDefaultPanning AS _BYTE: useDefaultPanning = (byte1 = 252)
    '_ECHO "useDefaultPanning =" + STR$(useDefaultPanning)

    DIM trackerBuild AS _UNSIGNED INTEGER: trackerBuild = StringFile_ReadInteger(memFile)
    ' Skip the rest of the reserved area and the special parapointer.
    StringFile_Seek memFile, StringFile_GetPosition(memFile) + 8

    DIM trackerFamily AS _UNSIGNED INTEGER: trackerFamily = trackerVersion AND &HF000
    IF trackerFamily = &H1000 THEN
        ' Early exporters also wrote 1320h. ST3.20 songs with a pan table set ultra-click removal.
        IF trackerVersion <> &H1320 _ORELSE ultraClicks <> 0 _ORELSE NOT useDefaultPanning THEN
            player.song.useST3PortamentoAfterArpeggio = _TRUE
            player.song.useST3FMTonePortamento = (trackerVersion > &H1301)
        END IF
    ELSEIF (trackerVersion AND &HFF00) = &H5100 THEN
        ' OpenMPT adopted these ST3 behaviors in 1.27 and 1.31.00.13 respectively.
        player.song.useST3PortamentoAfterArpeggio = (trackerVersion >= &H5127)
        player.song.useST3FMTonePortamento = (trackerVersion > &H5131 _ORELSE (trackerVersion = &H5131 _ANDALSO trackerBuild >= &HD))
    END IF

    ' Load channel info and count total channels
    DIM channelInfo(0 TO __MODPLAYER_MTM_S3M_CHANNEL_MAX) AS _UNSIGNED _BYTE ' channel info that we'll use later

    DIM i AS LONG: FOR i = 0 TO __MODPLAYER_MTM_S3M_CHANNEL_MAX
        channelInfo(i) = StringFile_ReadByte(memFile)

        ' Check if the channel is enabled
        ' 0 <= x <= 7: Left PCM channel 1-8 (Lx)
        ' 8 <= x <= 15: Right PCM channel 1-8 (Rx)
        ' 16 <= x <= 24: Adlib/OPL2 #1 melody (Ax)
        ' 25 <= x <= 29: Adlib/OPL2 #1 drums (Ax)
        ' Channel is enabled if bit 7 is not set
        IF NOT _READBIT(channelInfo(i), 7) THEN player.song.channels = i + 1 ' change to count

        '_ECHO "Channel info" + STR$(i) + " =" + STR$(channelInfo(i))
    NEXT i

    '_ECHO "Channels =" + STR$(player.song.channels)

    ' Calculate PCM pre-amp attenuation based on channel count (matches OpenMPT PreAmpTable)
    STATIC preAmpTable(0 TO 15) AS _UNSIGNED _BYTE
    IF preAmpTable(0) = 0 THEN
        preAmpTable(0) = &H60: preAmpTable(1) = &H60: preAmpTable(2) = &H60: preAmpTable(3) = &H70
        preAmpTable(4) = &H80: preAmpTable(5) = &H88: preAmpTable(6) = &H90: preAmpTable(7) = &H98
        preAmpTable(8) = &HA0: preAmpTable(9) = &HA4: preAmpTable(10) = &HA8: preAmpTable(11) = &HAC
        preAmpTable(12) = &HB0: preAmpTable(13) = &HB4: preAmpTable(14) = &HB8: preAmpTable(15) = &HBC
    END IF

    DIM chIdx AS LONG
    chIdx = player.song.channels \ 2
    IF chIdx < 0 THEN chIdx = 0
    IF chIdx > 15 THEN chIdx = 15
    DIM attenuation AS SINGLE: attenuation = CSNG(preAmpTable(chIdx))
    IF attenuation < 1! THEN attenuation = 1!

    player.song.pcmMasterGain = samplePreAmp / attenuation

    ' Resize the channel array
    REDIM player.channel(0 TO player.song.channels - 1) AS __MODPLAYERCHANNEL

    ' Allocate the number of SoftSynth voices we need
    SoftSynth_SetTotalVoices player.synth, player.song.channels

    ' Set voice panning positions
    FOR i = 0 TO player.song.channels - 1
        player.channel(i).channelVolume = __MODPLAYER_S3M_GLOBAL_VOLUME_MAX
        player.channel(i).panning = 128
        player.channel(i).defaultPanning = 128

        ' 0 <= x <= 7: Left PCM channel 1-8 (Lx)
        ' 8 <= x <= 15: Right PCM channel 1-8 (Rx)
        ' 16 <= x <= 24: Adlib/OPL2 #1 melody (Ax)
        ' 25 <= x <= 29: Adlib/OPL2 #1 drums (Ax)
        SELECT CASE channelInfo(i)
            CASE 0 TO 7
                player.channel(i).panning = 0
                player.channel(i).defaultPanning = 0
                SoftSynth_SetVoiceBalance player.synth, i, -__MODPLAYER_STEREO_SEPARATION ' pan to the left
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_PCM

            CASE 8 TO 15
                player.channel(i).panning = 255
                player.channel(i).defaultPanning = 255
                SoftSynth_SetVoiceBalance player.synth, i, __MODPLAYER_STEREO_SEPARATION ' pan it to the right
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_PCM

            CASE 16 TO 24
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY ' FM melody channel
                player.channel(i).oplChannel = channelInfo(i) - 16
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64

            CASE 25
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_BASSDRUM
                player.channel(i).oplChannel = 6
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64

            CASE 26
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_SNAREDRUM
                player.channel(i).oplChannel = 7
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64

            CASE 27
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_TOMTOM
                player.channel(i).oplChannel = 8
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64

            CASE 28
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_CYMBAL
                player.channel(i).oplChannel = 8
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64

            CASE 29
                player.channel(i).panning = 128
                player.channel(i).defaultPanning = 128
                player.channel(i).subtype = __MODPLAYER_INSTRUMENT_FM_HIHAT
                player.channel(i).oplChannel = 7
                player.song.hasFMChannels = _TRUE
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64
        END SELECT

        '_ECHO "Channel " + STR$(i) + " enabled =" + STR$(NOT _READBIT(channelInfo(i), 7))
        '_ECHO "Channel " + STR$(i) + " panning =" + STR$(SoftSynth_GetVoiceBalance(i)) + " , subtype =" + STR$(player.channel(i).subtype)
    NEXT i

    ' Resize the order array
    REDIM player.order(0 TO player.song.orders - 1) AS _UNSIGNED INTEGER

    ' Read order list
    FOR i = 0 TO player.song.orders - 1
        player.order(i) = StringFile_ReadByte(memFile)
        '_ECHO "Order" + STR$(i) + " =" + STR$(player.order(i))
    NEXT i

    ' Trim trailing end-of-song markers (255) so orders matches actual song length
    DO WHILE player.song.orders > 0 _ANDALSO player.order(player.song.orders - 1) = __MODPLAYER_PATTERN_END
        player.song.orders = player.song.orders - 1
    LOOP
    IF player.song.orders = 0 THEN EXIT FUNCTION
    REDIM _PRESERVE player.order(0 TO player.song.orders - 1) AS _UNSIGNED INTEGER

    ' Load and convert instrument parapointers
    DIM instrumentPointer(0 TO player.song.instruments - 1) AS _UNSIGNED LONG

    FOR i = 0 TO player.song.instruments - 1
        instrumentPointer(i) = _SHL(StringFile_ReadInteger(memFile), 4) ' convert to real file offset (x 16)
        '_ECHO "Instrument" + STR$(i) + " is at" + STR$(instrumentPointer(i))
    NEXT i

    ' Load and convert pattern parapointers
    DIM patternPointer(0 TO player.song.patterns - 1) AS _UNSIGNED LONG

    FOR i = 0 TO player.song.patterns - 1
        patternPointer(i) = _SHL(StringFile_ReadInteger(memFile), 4) ' convert to real file offset (x 16)
        '_ECHO "Pattern" + STR$(i) + " is at" + STR$(patternPointer(i))
    NEXT i

    ' Load the panning table if it is present
    IF useDefaultPanning THEN
        ' We have a total of 32 pan positions in the file
        FOR i = 0 TO __MODPLAYER_MTM_S3M_CHANNEL_MAX
            byte1 = StringFile_ReadByte(memFile)

            ' Only set the pan position if the channel is there
            IF i < player.song.channels THEN
                IF _READBIT(byte1, 5) THEN ' if bit 5 is set (&H20) - custom pan position specified
                    player.channel(i).panning = (byte1 AND 15) * 17
                    player.channel(i).defaultPanning = player.channel(i).panning
                    SoftSynth_SetVoiceBalance player.synth, i, player.channel(i).panning / 255! * 2! - SOFTSYNTH_VOICE_PAN_RIGHT
                    IF __MODPlayer_IsFMChannel(player.channel(i).subtype) THEN
                        Opal_SetPan player.opl, player.channel(i).oplChannel, player.channel(i).panning \ 2
                    END IF
                    '_ECHO "Channel " + STR$(i) + " panning =" + STR$(SoftSynth_GetVoiceBalance(i))
                END IF
            END IF
        NEXT i
    END IF

    ' Set everything to mono if stereo flag is not set. This is so retarded! Sigh!
    IF NOT isStereo THEN
        FOR i = 0 TO player.song.channels - 1
            player.channel(i).panning = 128
            player.channel(i).defaultPanning = 128
            SoftSynth_SetVoiceBalance player.synth, i, 0!
            IF __MODPlayer_IsFMChannel(player.channel(i).subtype) THEN
                Opal_SetPan player.opl, player.channel(i).oplChannel, 64
            END IF
            '_ECHO "Channel " + STR$(i) + " panning =" + STR$(SoftSynth_GetVoiceBalance(i))
        NEXT i
    END IF

    ' Resize the instruments array
    REDIM player.instrument(0 TO player.song.instruments - 1) AS __MODPLAYERINSTRUMENT
    DIM isSampleCompressed(0 TO player.song.instruments - 1) AS _BYTE ' flags that tells us if we need to decode ADPCM samples

    ' Go through the instrument data and load whatever we need
    DIM s3mFileSize AS _UNSIGNED LONG: s3mFileSize = StringFile_GetSize(memFile)
    FOR i = 0 TO player.song.instruments - 1
        '_ECHO "Instrument:" + STR$(i)
        IF instrumentPointer(i) = 0 _ORELSE instrumentPointer(i) + 80 > s3mFileSize THEN
            player.instrument(i).subtype = 0
            player.instrument(i).length = 0
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            instrumentPointer(i) = 0
            _CONTINUE
        END IF

        ' Seek to the correct position in the file to read the instrument info
        StringFile_Seek memFile, instrumentPointer(i)

        ' Read the instrument type
        player.instrument(i).subtype = StringFile_ReadByte(memFile)
        '_ECHO " Type =" + STR$(player.instrument(i).subtype)

        ' Read the instrument file name. We'll replace it with the title later on if needed
        player.instrument(i).caption = String_MakePrintable(String_ConvertToBStr(StringFile_ReadString(memFile, 12)))
        '_ECHO " File name = " + player.instrument(i).caption

        IF player.instrument(i).subtype = 0 THEN
            ' Empty / comment-only slot: preserve the 28-byte caption without parsing garbage sample fields
            StringFile_Seek memFile, instrumentPointer(i) + 48
            DIM emptyInstName AS STRING: emptyInstName = String_MakePrintable(StringFile_ReadString(memFile, 28))
            IF LEN(_TRIM$(emptyInstName)) <> 0 THEN player.instrument(i).caption = emptyInstName
            player.instrument(i).length = 0
            player.instrument(i).loopStart = 0
            player.instrument(i).loopEnd = 0
            player.instrument(i).volume = 0
            player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            instrumentPointer(i) = 0
        ELSEIF player.instrument(i).subtype > __MODPLAYER_INSTRUMENT_PCM THEN ' this is an FM instrument
            ' Skip 3 reserved bytes (0Dh-0Fh) -> seek to offset 10h (16 bytes from instrument start)
            StringFile_Seek memFile, instrumentPointer(i) + 16

            ' Read 12 AdLib parameter bytes (D00-D0B)
            DIM adlibIdx AS LONG
            FOR adlibIdx = 0 TO 11
                player.instrument(i).adlib(adlibIdx) = StringFile_ReadByte(memFile)
            NEXT adlibIdx
            ' Some newer S3Ms use waveforms 4-7, which require OPL3 mode.
            DIM waveform AS _UNSIGNED _BYTE
            FOR adlibIdx = 8 TO 9
                waveform = player.instrument(i).adlib(adlibIdx)
                IF waveform >= 4 _ANDALSO waveform <= 7 THEN player.song.usesOPL3Waveforms = _TRUE
            NEXT adlibIdx

            ' Read volume (offset 1Ch)
            player.instrument(i).volume = StringFile_ReadByte(memFile)
            IF player.instrument(i).volume > __MODPLAYER_INSTRUMENT_VOLUME_MAX THEN player.instrument(i).volume = __MODPLAYER_INSTRUMENT_VOLUME_MAX

            ' Skip disk / reserved bytes (1Dh-1Fh) -> seek to offset 20h (32 bytes from instrument start)
            StringFile_Seek memFile, instrumentPointer(i) + 32

            ' Read C2SPD (offset 20h-23h, low 16-bits used)
            player.instrument(i).c2Spd = StringFile_ReadLong(memFile) AND &HFFFF
            IF player.instrument(i).c2Spd = 0 THEN player.instrument(i).c2Spd = 8363

            ' Skip 12 unused bytes (24h-2Fh) -> seek to offset 30h (48 bytes from instrument start)
            StringFile_Seek memFile, instrumentPointer(i) + 48

            ' Read instrument name (28 bytes)
            DIM fmInstName AS STRING: fmInstName = String_MakePrintable(StringFile_ReadString(memFile, 28))
            IF LEN(_TRIM$(fmInstName)) <> 0 THEN player.instrument(i).caption = fmInstName

            ' Read and verify the 'SCRI' label (offset 4Ch)
            DIM fmSig AS STRING: fmSig = StringFile_ReadString(memFile, 4)
            IF fmSig <> "SCRI" _ANDALSO fmSig <> "SCRS" THEN
                ' Non-fatal check: some files have trailing spaces or odd tags
            END IF
        ELSE ' this is a standard PCM or blank instrument
            ' Read and convert the actual address to the PCM instrument sample data
            ' Convert this to a long. Eww! WTF!
            byte1 = StringFile_ReadByte(memFile)
            word1 = StringFile_ReadInteger(memFile)
            instrumentPointer(i) = _SHL(_SHL(byte1, 16) + word1, 4) ' we'll re-use instrumentPointer array for this

            '_ECHO "Sample" + STR$(i) + " is at" + STR$(instrumentPointer(i))

            ' Read the length
            player.instrument(i).length = StringFile_ReadLong(memFile)
            '_ECHO " Length =" + STR$(player.instrument(i).length)

            ' Read loop start
            player.instrument(i).loopStart = StringFile_ReadLong(memFile)
            '_ECHO " Loop start =" + STR$(player.instrument(i).loopStart)

            ' Read loop end
            player.instrument(i).loopEnd = StringFile_ReadLong(memFile)
            '_ECHO " Loop end =" + STR$(player.instrument(i).loopEnd)

            ' Read volume
            player.instrument(i).volume = StringFile_ReadByte(memFile)
            IF player.instrument(i).volume > __MODPLAYER_INSTRUMENT_VOLUME_MAX THEN player.instrument(i).volume = __MODPLAYER_INSTRUMENT_VOLUME_MAX
            '_ECHO " Volume =" + STR$(player.instrument(i).volume)

            ' Skip 1 reserved byte
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1

            ' 0 = PCM, 1 = DP30ADPCM (WTF is this?), 3 = ADPCM (this is mostly ModPlug), 4 = also ADPCM (apparently; per milkyplay)
            isSampleCompressed(i) = StringFile_ReadByte(memFile) > 0 ' we'll attempt to decompress anything that is not PCM. Oh well...

            ' bits: 0 = loop, 1 = stereo (chans not interleaved! fuck fuck fuck), 2 = 16-bit samples (little endian)
            byte1 = StringFile_ReadByte(memFile)

            IF _READBIT(byte1, 0) THEN
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP
            ELSE
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
            END IF
            '_ECHO " Playmode =" + STR$(player.instrument(i).playMode)

            IF _READBIT(byte1, 1) THEN
                player.instrument(i).channels = 2
                isSampleCompressed(i) = _FALSE ' per OpenMPT stereo samples cannot be compressed
            ELSE
                player.instrument(i).channels = 1
            END IF
            '_ECHO " Channels =" + STR$(player.instrument(i).channels)

            IF _READBIT(byte1, 2) THEN
                player.instrument(i).bytesPerSample = _SIZE_OF_INTEGER
                isSampleCompressed(i) = _FALSE ' per OpenMPT 16-bit samples cannot be compressed
            ELSE
                player.instrument(i).bytesPerSample = _SIZE_OF_BYTE
            END IF
            '_ECHO " Bytes / sample =" + STR$(player.instrument(i).bytesPerSample)

            ' Read C2SPD (only the low word is used)
            player.instrument(i).c2Spd = StringFile_ReadLong(memFile) AND &HFFFF
            '_ECHO " C2SPD =" + STR$(player.instrument(i).c2Spd)

            ' Skip 12 useless bytes
            StringFile_Seek memFile, StringFile_GetPosition(memFile) + 12

            ' Store the instrument name if it is not empty
            DIM instrumentName AS STRING: instrumentName = String_MakePrintable(StringFile_ReadString(memFile, 28))
            IF LEN(_TRIM$(instrumentName)) <> 0 THEN player.instrument(i).caption = instrumentName
            '_ECHO " Instrument name = " + player.instrument(i).caption

            ' Read and verify the 'SCRS' label. This will ensure we are reading the file correctly somewhat until this point
            IF StringFile_ReadString(memFile, 4) <> "SCRS" _ANDALSO __MODPLAYER_INSTRUMENT_PCM = player.instrument(i).subtype THEN EXIT FUNCTION

            ' Validate a few things
            IF player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP _ANDALSO player.instrument(i).loopEnd > 2 THEN
                IF player.instrument(i).loopEnd > player.instrument(i).length THEN player.instrument(i).loopEnd = player.instrument(i).length
            ELSE
                player.instrument(i).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
                player.instrument(i).loopStart = 0
                player.instrument(i).loopEnd = player.instrument(i).length
            END IF
        END IF
    NEXT i

    ' Resize the pattern data array
    REDIM player.pattern(0 TO player.song.patterns - 1) AS __MODPLAYERPATTERN

    ' Load pattern data and convert it to MOD / MTM style
    FOR i = 0 TO player.song.patterns - 1
        player.pattern(i).rows = __MODPLAYER_MOD_S3M_ROWS
        REDIM player.pattern(i).note(0 TO __MODPLAYER_MOD_S3M_ROWS - 1, 0 TO player.song.channels - 1) AS __MODPLAYERNOTE

        ' Set the entire pattern to defaults first
        DIM row AS LONG: FOR row = 0 TO __MODPLAYER_MOD_S3M_ROWS - 1
            DIM chan AS LONG: FOR chan = 0 TO player.song.channels - 1
                player.pattern(i).note(row, chan).note = __MODPLAYER_NOTE_NONE
                player.pattern(i).note(row, chan).instrument = 0
                player.pattern(i).note(row, chan).effect(0) = 0
                player.pattern(i).note(row, chan).operand(0) = 0
                player.pattern(i).note(row, chan).volume = __MODPLAYER_NOTE_NO_VOLUME
            NEXT chan
        NEXT row

        IF patternPointer(i) = 0 _ORELSE patternPointer(i) + 2 > s3mFileSize THEN _CONTINUE

        ' Seek to the correct position in the file to read the pattern data
        StringFile_Seek memFile, patternPointer(i) + 2 ' + 2 here is for the packed data size that we'll conveniently ignore

        row = 0
        WHILE row < __MODPLAYER_MOD_S3M_ROWS
            DIM flags AS _UNSIGNED _BYTE: flags = StringFile_ReadByte(memFile)

            IF flags THEN ' we have some data; unpack it
                chan = flags AND 31 ' get the channel number

                IF chan >= player.song.channels _ORELSE _READBIT(channelInfo(chan), 7) THEN
                    ' Invalid channel: we'll ignore the remaining packed data
                    IF flags AND 32 THEN ' ignore the note
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2
                    END IF

                    IF flags AND 64 THEN ' ignore the volume data
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 1
                    END IF

                    IF flags AND 128 THEN ' ignore the effect data
                        StringFile_Seek memFile, StringFile_GetPosition(memFile) + 2
                    END IF
                ELSE
                    IF flags AND 32 THEN ' we have a note
                        word1 = StringFile_ReadByte(memFile)

                        SELECT CASE word1
                            CASE 255
                                player.pattern(i).note(row, chan).note = __MODPLAYER_NOTE_NONE

                            CASE 254
                                player.pattern(i).note(row, chan).note = __MODPLAYER_NOTE_KEY_OFF

                            CASE ELSE
                                IF (word1 AND &HF) < 12 THEN
                                    player.pattern(i).note(row, chan).note = _SHR(word1, 4) * 12 + (word1 AND &HF)
                                ELSE
                                    player.pattern(i).note(row, chan).note = __MODPLAYER_NOTE_NONE
                                END IF
                        END SELECT

                        player.pattern(i).note(row, chan).instrument = StringFile_ReadByte(memFile)

                        'IF player.pattern(i).note(row, chan).instrument >= player.song.instruments THEN _ECHO "Invalid instrument:" + STR$(player.pattern(i).note(row, chan).instrument)
                    END IF

                    IF flags AND 64 THEN ' we have volume data
                        player.pattern(i).note(row, chan).volume = StringFile_ReadByte(memFile)
                    END IF

                    IF flags AND 128 THEN ' we have effect data
                        player.pattern(i).note(row, chan).effect(0) = StringFile_ReadByte(memFile)
                        player.pattern(i).note(row, chan).operand(0) = StringFile_ReadByte(memFile)

                        ' Convert S3M effects to MOD effects
                        SELECT CASE player.pattern(i).note(row, chan).effect(0)
                            CASE &H0 ' None
                                player.pattern(i).note(row, chan).operand(0) = &H0 ' get rid of any false arpeggio if there is any param

                            CASE &H1 ' Axx Set Speed
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_SPEED

                            CASE &H2 ' Bxx Position Jumpp
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_POSITION_JUMP

                            CASE &H3 ' Cxx Pattern Break
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PATTERN_BREAK

                            CASE &H4 ' Dxy Volume Slide or Fine Volume Slide
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE

                            CASE &H5 ' Exx Portamento Down or Fine Portamento Down or Extra Fine Portamento Down
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN

                            CASE &H6 ' Fxx Portamento Up or Fine Portamento Up or Extra Fine Portamento Up
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP

                            CASE &H7 ' Gxx Tone Portamento
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PORTAMENTO

                            CASE &H8 ' Hxy Vibrato
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_VIBRATO

                            CASE &H9 ' Ixy Tremor
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_TREMOR

                            CASE &HA ' Jxy Arpeggio
                                IF player.pattern(i).note(row, chan).operand(0) = 0 THEN
                                    player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_ARPEGGIO_MEMORY
                                ELSE
                                    player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_ARPEGGIO
                                END IF

                            CASE &HB ' Kxy Volume Slide + Vibrato
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_VIBRATO_VOL_FINE_SLIDE

                            CASE &HC ' Lxy Volume Slide + Tone Portamento
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PORTA_VOL_FINE_SLIDE

                            CASE &HD ' Mxx Set Channel Volume
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_CHANNEL_VOLUME

                            CASE &HE ' Nxy Channel Volume Slide
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_CHANNEL_VOLUME_SLIDE

                            CASE &HF ' Oxx Sample Offset
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_SAMPLE_OFFSET

                            CASE &H10 ' Pxy Panning Slide or Fine Panning Slide
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PANNING_FINE_SLIDE

                            CASE &H11 ' Qxy Retrigger + Volume Slide
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE

                            CASE &H12 ' Rxy Tremolo
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_TREMOLO

                            CASE &H13 ' Sxy Special commands
                                SELECT CASE _SHR(player.pattern(i).note(row, chan).operand(0), 4)
                                    CASE &H0 ' S0x Set filter (not implemented by ST3)
                                        player.pattern(i).note(row, chan).effect(0) = &H0
                                        player.pattern(i).note(row, chan).operand(0) = &H0

                                    CASE &H1 ' S1x Glissando Control
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_GLISSANDO_CONTROL, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF)

                                    CASE &H2 ' S2x Set Finetune
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_FINETUNE, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF)

                                    CASE &H3 ' S3x Set Vibrato Waveform
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_VIBRATO_WAVEFORM, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF)

                                    CASE &H4 ' S4x Set Tremolo Waveform
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_TREMOLO_WAVEFORM, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF)

                                    CASE &H5 ' S5x Set Panbrello Waveform
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PANBRELLO_WAVEFORM
                                        player.pattern(i).note(row, chan).operand(0) = player.pattern(i).note(row, chan).operand(0) AND &HF

                                    CASE &H6 ' S6x Fine Pattern Delay
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PATTERN_FINE_DELAY
                                        player.pattern(i).note(row, chan).operand(0) = player.pattern(i).note(row, chan).operand(0) AND &HF

                                    CASE &H7 ' S7x instrument control (tracker-specific)
                                        player.pattern(i).note(row, chan).effect(0) = &H0
                                        player.pattern(i).note(row, chan).operand(0) = &H0

                                    CASE &H8 ' S8x Set Panning
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_PANNING_4, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF)

                                    CASE &H9 ' S9x Sound Control (tracker-specific)
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_SOUND_CONTROL
                                        player.pattern(i).note(row, chan).operand(0) = player.pattern(i).note(row, chan).operand(0) AND &HF

                                    CASE &HA ' SAx Legacy stereo/panning control
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_STEREO_CONTROL
                                        player.pattern(i).note(row, chan).operand(0) = player.pattern(i).note(row, chan).operand(0) AND &HF

                                    CASE &HB ' SB0 Pattern Loop Start
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_PATTERN_LOOP, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF) ' SBx

                                    CASE &HC ' SCx Note Cut
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_NOTE_CUT, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF) ' SCx

                                    CASE &HD ' SDx Note Delay
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_NOTE_DELAY, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF) ' SDx

                                    CASE &HE ' SEx Pattern Delay
                                        player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_EXT
                                        player.pattern(i).note(row, chan).operand(0) = _SHL(__MODPLAYER_FX_EXT_PATTERN_DELAY, 4) OR (player.pattern(i).note(row, chan).operand(0) AND &HF) ' SEx

                                    CASE &HF ' SFx Funk repeat is not implemented by ST3
                                        player.pattern(i).note(row, chan).effect(0) = &H0
                                        player.pattern(i).note(row, chan).operand(0) = &H0

                                    CASE ELSE
                                        player.pattern(i).note(row, chan).effect(0) = &H0
                                        player.pattern(i).note(row, chan).operand(0) = &H0
                                END SELECT

                            CASE &H14 ' Txx Tempo
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_TEMPO

                            CASE &H15 ' Uxy Fine Vibrato
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_VIBRATO_FINE

                            CASE &H16 ' Vxx Set Global Volume
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_GLOBAL_VOLUME

                            CASE &H17 ' Wxy Global Volume Slide
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_GLOBAL_VOLUME_SLIDE

                            CASE &H18 ' Xxx Set Panning
                                IF player.pattern(i).note(row, chan).operand(0) <= 128 THEN
                                    ' Ranges from 0 (left) to 128 (right)
                                    player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PANNING_8
                                    player.pattern(i).note(row, chan).operand(0) = (player.pattern(i).note(row, chan).operand(0) * 255&) \ 128&
                                ELSEIF player.pattern(i).note(row, chan).operand(0) = &HA4 THEN
                                    ' XA4 is surround mode in S3M (matching libxmp and OpenMPT)
                                    player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_SOUND_CONTROL
                                    player.pattern(i).note(row, chan).operand(0) = 1
                                ELSE
                                    ' If it is anything else, then we'll simply ignore the effect
                                    player.pattern(i).note(row, chan).effect(0) = &H0
                                    player.pattern(i).note(row, chan).operand(0) = &H0
                                END IF

                            CASE &H19 ' Yxy Panbrello
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_PANBRELLO

                            CASE &H1A ' Zxx MIDI Macro (26 = 'Z')
                                player.pattern(i).note(row, chan).effect(0) = __MODPLAYER_FX_MIDI_MACRO

                            CASE ELSE
                                ' Ignore reserved S3M effect numbers instead of interpreting them as another internal effect
                                player.pattern(i).note(row, chan).effect(0) = &H0
                                player.pattern(i).note(row, chan).operand(0) = &H0
                        END SELECT
                    END IF
                END IF
            ELSE ' end of row; move to the next one
                row = row + 1
            END IF
        WEND
    NEXT i

    ' Read the PCM instrument sample data
    FOR i = 0 TO player.song.instruments - 1
        IF player.instrument(i).subtype <> __MODPLAYER_INSTRUMENT_PCM _ORELSE player.instrument(i).length = 0 _ORELSE instrumentPointer(i) >= s3mFileSize THEN
            _CONTINUE
        ELSE
            ' Seek to the correct position in the file to read the PCM instrument sample data
            StringFile_Seek memFile, instrumentPointer(i)

            DIM sampBuf AS STRING

            ' Load the data
            IF isSampleCompressed(i) THEN
                ' Decode ADPCM samples before sending it to the SoftSynth!
                IF instrumentPointer(i) + 16 >= s3mFileSize THEN _CONTINUE
                DIM compressionTable AS STRING * 16: compressionTable = StringFile_ReadString(memFile, LEN(compressionTable))
                sampBuf = AudioConv_ConvertADPCM4ToS8(StringFile_ReadString(memFile, _SHR(player.instrument(i).length + 1, 1)), compressionTable)
                '_ECHO "Decompressed to S8:" + STR$(i)
            ELSE
                sampBuf = StringFile_ReadString(memFile, player.instrument(i).length)

                ' Convert unsigned samples to signed if unsigned flag was set
                ' This is not needed if the sample is ADPCM4 compressed
                IF isUnsignedFormat THEN
                    IF player.instrument(i).bytesPerSample = _SIZE_OF_INTEGER THEN
                        ' Apparently 16-bit audio data is also unsigned when the unsigned flag is set! Fuck!
                        AudioConv_ConvertU16ToS16 sampBuf
                        '_ECHO "Converted to S16:" + STR$(i)
                    ELSE
                        ' Else we'll assume these are 8-bit samples
                        AudioConv_ConvertU8ToS8 sampBuf
                        '_ECHO "Converted to S8:" + STR$(i)
                    END IF
                END IF

                ' Stereo sample data is not interleaved! This should be fixed before sending it to the SoftSynth!
                ' Again, this is not needed if the sample is ADPCM4 compressed
                IF player.instrument(i).channels = 2 THEN
                    IF player.instrument(i).bytesPerSample = _SIZE_OF_INTEGER THEN
                        sampBuf = AudioConv_ConvertDualMonoToStereoS16(sampBuf)
                        '_ECHO "Fixed S16 stereo data:" + STR$(i)
                    ELSE
                        sampBuf = AudioConv_ConvertDualMonoToStereoS8(sampBuf)
                        '_ECHO "Fixed S8 stereo data:" + STR$(i)
                    END IF
                END IF
            END IF

            ' Load sample size bytes of data and send it to our softsynth sample manager
            ' Sounds with zero frames will not cause any issues
            SoftSynth_LoadSound player.synth, i, sampBuf, player.instrument(i).bytesPerSample, player.instrument(i).channels
        END IF
    NEXT i

    ' Load all needed LUTs
    __MODPlayer_LoadTables

    ' What a fucked up format!
    player.initialized = _TRUE
    S3MLoader_LoadFromMemory = _TRUE
END FUNCTION

''' @brief Loads a Scream Tracker 3 (S3M) module from a file on disk or URL.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
FUNCTION S3MLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
    IF NOT _FILEEXISTS(fileName) THEN EXIT FUNCTION
    S3MLoader_LoadFromDisk = S3MLoader_LoadFromMemory(player, File_Load(fileName))
END FUNCTION
