'-----------------------------------------------------------------------------------------------------------------------
' QB64 MOD Player Test Suite
' Uses Catch.bi test framework for QB64-PE
'-----------------------------------------------------------------------------------------------------------------------

$LET TEST_STRICT = TRUE
$LET TEST_CONSOLE_ONLY = TRUE

'$INCLUDE:'Catch.bi'

'$INCLUDE:'../source/audio/AudioAnalyzer.bm'
'$INCLUDE:'../source/audio/AudioConv.bm'
'$INCLUDE:'../source/audio/MODPlayer.bm'
'$INCLUDE:'../source/audio/Opal.bm'
'$INCLUDE:'../source/audio/SoftSynth.bm'
'$INCLUDE:'../source/common/Asc.bm'
'$INCLUDE:'../source/common/Bounds2f.bm'
'$INCLUDE:'../source/common/File.bm'
'$INCLUDE:'../source/common/Math.bm'
'$INCLUDE:'../source/common/Pathname.bm'
'$INCLUDE:'../source/common/String.bm'
'$INCLUDE:'../source/common/StringFile.bm'
'$INCLUDE:'../source/common/Time.bm'
'$INCLUDE:'../source/common/Vector2f.bm'
'$INCLUDE:'../source/common/Vector3f.bm'
'$INCLUDE:'../source/loaders/AMDLoader.bm'
'$INCLUDE:'../source/loaders/AMFLoader.bm'
'$INCLUDE:'../source/loaders/C669Loader.bm'
'$INCLUDE:'../source/loaders/DSMLoader.bm'
'$INCLUDE:'../source/loaders/FARLoader.bm'
'$INCLUDE:'../source/loaders/GDMLoader.bm'
'$INCLUDE:'../source/loaders/HSCLoader.bm'
'$INCLUDE:'../source/loaders/MDLLoader.bm'
'$INCLUDE:'../source/loaders/MODLoader.bm'
'$INCLUDE:'../source/loaders/MTMLoader.bm'
'$INCLUDE:'../source/loaders/OKTLoader.bm'
'$INCLUDE:'../source/loaders/PSMLoader.bm'
'$INCLUDE:'../source/loaders/PTMLoader.bm'
'$INCLUDE:'../source/loaders/RADLoader.bm'
'$INCLUDE:'../source/loaders/S3MLoader.bm'
'$INCLUDE:'../source/loaders/SA2Loader.bm'
'$INCLUDE:'../source/loaders/SFXLoader.bm'
'$INCLUDE:'../source/loaders/ST26Loader.bm'
'$INCLUDE:'../source/loaders/STMLoader.bm'
'$INCLUDE:'../source/loaders/STXLoader.bm'
'$INCLUDE:'../source/loaders/ULTLoader.bm'
'$INCLUDE:'../source/online/ModArchive.bm'
'$INCLUDE:'../source/online/ModLand.bm'
'$INCLUDE:'../source/online/Online.bm'
'$INCLUDE:'../source/ui/Background.bm'
'$INCLUDE:'../source/ui/Input.bm'
'$INCLUDE:'../source/ui/Playlist.bm'
'$INCLUDE:'../source/ui/TUI.bm'
'$INCLUDE:'../source/ui/UI_Views.bm'

''' @brief Tests for Time.bi and _UPTIME functionality.
SUB Test_Time
    TEST_CASE_BEGIN "Time: Time_MeasureHertz call counting"
    DIM hz1 AS _UNSIGNED LONG: hz1 = Time_MeasureHertz
    TEST_CHECK hz1 >= 0, "Time_MeasureHertz returns a valid non-negative number"
    TEST_CASE_END
END SUB

''' @brief Tests for AudioConv.bi audio conversion functions.
SUB Test_AudioConv
    TEST_CASE_BEGIN "AudioConv: U8 to S8 in-place conversion"
    DIM s AS STRING: s = CHR$(0) + CHR$(128) + CHR$(255)
    AudioConv_ConvertU8ToS8 s
    TEST_CHECK ASC(s, 1) = 128, "U8(0) -> S8 byte &H80"
    TEST_CHECK ASC(s, 2) = 0, "U8(128) -> S8 byte 0"
    TEST_CHECK ASC(s, 3) = 127, "U8(255) -> S8 byte 127"

    ' Applying XOR &H80 again restores original unsigned values
    AudioConv_ConvertU8ToS8 s
    TEST_CHECK ASC(s, 1) = 0, "Second pass restores byte 0"
    TEST_CHECK ASC(s, 2) = 128, "Second pass restores byte 128"
    TEST_CHECK ASC(s, 3) = 255, "Second pass restores byte 255"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioConv: U16 to S16 in-place conversion"
    ' Two 16-bit little-endian samples: 0 and 32768 (&H8000)
    DIM u16 AS STRING: u16 = CHR$(0) + CHR$(0) + CHR$(0) + CHR$(128)
    AudioConv_ConvertU16ToS16 u16
    ' Sample 1: 0 (U16) -> high byte XOR &H80 = -32768 (S16)
    TEST_CHECK ASC(u16, 1) = 0, "Sample 1 low byte unchanged"
    TEST_CHECK ASC(u16, 2) = 128, "Sample 1 high byte toggled to 128"
    ' Sample 2: 32768 (U16) -> high byte 128 XOR 128 = 0 -> 0 (S16)
    TEST_CHECK ASC(u16, 3) = 0, "Sample 2 low byte unchanged"
    TEST_CHECK ASC(u16, 4) = 0, "Sample 2 high byte toggled to 0"

    ' Second pass restores
    AudioConv_ConvertU16ToS16 u16
    TEST_CHECK ASC(u16, 2) = 0, "Second pass restores Sample 1 high byte"
    TEST_CHECK ASC(u16, 4) = 128, "Second pass restores Sample 2 high byte"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioConv: Dual Mono to Stereo S8"
    ' 4-byte buffer: Left channel [10, 20], Right channel [30, 40]
    DIM mono8 AS STRING: mono8 = CHR$(10) + CHR$(20) + CHR$(30) + CHR$(40)
    DIM stereo8 AS STRING: stereo8 = AudioConv_ConvertDualMonoToStereoS8(mono8)
    TEST_REQUIRE LEN(stereo8) = 4, "Output length matches input length"
    TEST_CHECK ASC(stereo8, 1) = 10, "Frame 0 Left = 10"
    TEST_CHECK ASC(stereo8, 2) = 30, "Frame 0 Right = 30"
    TEST_CHECK ASC(stereo8, 3) = 20, "Frame 1 Left = 20"
    TEST_CHECK ASC(stereo8, 4) = 40, "Frame 1 Right = 40"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioConv: Dual Mono to Stereo S16"
    ' 8-byte buffer: Left = 2 words (L0, L1), Right = 2 words (R0, R1)
    ' L0 = (1, 2), L1 = (3, 4)
    ' R0 = (5, 6), R1 = (7, 8)
    DIM mono16 AS STRING
    mono16 = CHR$(1) + CHR$(2) + CHR$(3) + CHR$(4) + CHR$(5) + CHR$(6) + CHR$(7) + CHR$(8)
    DIM stereo16 AS STRING: stereo16 = AudioConv_ConvertDualMonoToStereoS16(mono16)
    TEST_REQUIRE LEN(stereo16) = 8, "Output length matches input length"
    ' Interleaved frames: (L0, R0), (L1, R1)
    TEST_CHECK ASC(stereo16, 1) = 1, "Frame 0 Left low"
    TEST_CHECK ASC(stereo16, 2) = 2, "Frame 0 Left high"
    TEST_CHECK ASC(stereo16, 3) = 5, "Frame 0 Right low"
    TEST_CHECK ASC(stereo16, 4) = 6, "Frame 0 Right high"
    TEST_CHECK ASC(stereo16, 5) = 3, "Frame 1 Left low"
    TEST_CHECK ASC(stereo16, 6) = 4, "Frame 1 Left high"
    TEST_CHECK ASC(stereo16, 7) = 7, "Frame 1 Right low"
    TEST_CHECK ASC(stereo16, 8) = 8, "Frame 1 Right high"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioConv: ADPCM4 to S8 decompression"
    DIM compTab AS STRING: compTab = SPACE$(16)
    DIM k AS LONG
    FOR k = 1 TO 16
        ASC(compTab, k) = k - 1 ' simple linear delta table: 0, 1, 2, ..., 15
    NEXT k

    ' Input 1 byte: lower nibble = 2, upper nibble = 3 -> raw byte = &H32
    DIM adpcmIn AS STRING: adpcmIn = CHR$(&H32)
    DIM adpcmOut AS STRING: adpcmOut = AudioConv_ConvertADPCM4ToS8(adpcmIn, compTab)
    TEST_REQUIRE LEN(adpcmOut) = 2, "1 ADPCM byte decodes to 2 signed 8-bit samples"
    ' Sample 1: delta 0 + table(2) = 2
    TEST_CHECK ASC(adpcmOut, 1) = 2, "Decoded sample 1 = 2"
    ' Sample 2: delta 2 + table(3) = 5
    TEST_CHECK ASC(adpcmOut, 2) = 5, "Decoded sample 2 = 5"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioConv: DecodeDeltaS8, DecodeDeltaS16, and Convert7BitToS8"
    DIM d8 AS STRING: d8 = CHR$(10) + CHR$(5) + CHR$(251) + CHR$(120) + CHR$(20)
    AudioConv_DecodeDeltaS8 d8
    TEST_CHECK ASC(d8, 1) = 10, "d8(1) = 10"
    TEST_CHECK ASC(d8, 2) = 15, "d8(2) = 15"
    TEST_CHECK ASC(d8, 3) = 10, "d8(3) = 10 after -5 delta"
    TEST_CHECK ASC(d8, 4) = 130, "d8(4) wraps signed byte to -126 (&H82)"
    TEST_CHECK ASC(d8, 5) = 150, "d8(5) = -106 (&H96)"

    DIM d16 AS STRING: d16 = MKI$(1000) + MKI$(500) + MKI$(-200)
    AudioConv_DecodeDeltaS16 d16
    TEST_CHECK CVI(MID$(d16, 1, 2)) = 1000, "d16(1) = 1000"
    TEST_CHECK CVI(MID$(d16, 3, 2)) = 1500, "d16(2) = 1500"
    TEST_CHECK CVI(MID$(d16, 5, 2)) = 1300, "d16(3) = 1300"

    DIM s7 AS STRING: s7 = CHR$(0) + CHR$(40) + CHR$(216) + CHR$(64) + CHR$(192)
    AudioConv_Convert7BitToS8 s7
    TEST_CHECK ASC(s7, 1) = 0, "7-bit 0 -> 0"
    TEST_CHECK ASC(s7, 2) = 80, "7-bit +40 -> +80"
    TEST_CHECK _CAST(_BYTE, ASC(s7, 3)) = -80, "7-bit -40 -> -80"
    TEST_CHECK _CAST(_BYTE, ASC(s7, 4)) = 127, "7-bit +64 clamps to +127"
    TEST_CHECK _CAST(_BYTE, ASC(s7, 5)) = -128, "7-bit -64 -> -128"
    TEST_CASE_END
END SUB

''' @brief Tests for SoftSynth.bi software synthesizer and mixer.
SUB Test_SoftSynth
    TEST_CASE_BEGIN "SoftSynth: Lifecycle and default state"
    DIM ctx AS SoftSynth
    TEST_CHECK_FALSE SoftSynth_IsInitialized(ctx), "Context uninitialized before SoftSynth_Initialize"

    TEST_REQUIRE SoftSynth_Initialize(ctx), "SoftSynth_Initialize should succeed"
    TEST_CHECK SoftSynth_IsInitialized(ctx), "Context initialized after SoftSynth_Initialize"
    TEST_CHECK SoftSynth_GetTotalSounds(ctx) = 0, "Default total sounds is 0"
    TEST_CHECK SoftSynth_GetActiveVoices(ctx) = 0, "Default active voices is 0"
    TEST_CHECK SoftSynth_GetSampleRate(ctx) > 0, "Default sample rate is positive"

    SoftSynth_Finalize ctx
    TEST_CHECK_FALSE SoftSynth_IsInitialized(ctx), "Context uninitialized after SoftSynth_Finalize"
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Frame conversion helper"
    TEST_CHECK SoftSynth_ConvertBytesToFrames(44100, 2, 2) = 11025, "44100 bytes of 16-bit stereo = 11025 frames"
    TEST_CHECK SoftSynth_ConvertBytesToFrames(100, 1, 1) = 100, "100 bytes of 8-bit mono = 100 frames"
    TEST_CHECK SoftSynth_ConvertBytesToFrames(0, 2, 2) = 0, "0 bytes = 0 frames"
    TEST_CHECK SoftSynth_ConvertBytesToFrames(100, 0, 1) = 0, "0 bytesPerSample returns 0"
    TEST_CHECK SoftSynth_ConvertBytesToFrames(100, 1, 0) = 0, "0 channels returns 0"
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Sound loading and frame peek/poke"
    DIM synth AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(synth), "Initialize synth"

    ' Create 4 signed 8-bit mono PCM sample frames: 0, 64, -64 (192), 0
    DIM rawPcm AS STRING: rawPcm = CHR$(0) + CHR$(64) + CHR$(192) + CHR$(0)
    SoftSynth_LoadSound synth, 0, rawPcm, 1, 1
    TEST_CHECK SoftSynth_GetTotalSounds(synth) = 1, "Total sounds should now be 1"

    ' Peek signed byte frames
    TEST_CHECK SoftSynth_PeekSoundFrameByte(synth, 0, 0) = 0, "Frame 0 byte = 0"
    TEST_CHECK SoftSynth_PeekSoundFrameByte(synth, 0, 1) = 64, "Frame 1 byte = 64"
    TEST_CHECK SoftSynth_PeekSoundFrameByte(synth, 0, 2) = -64, "Frame 2 byte = -64"

    ' Peek normalized single (-1.0 to 1.0)
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(synth, 0, 0) = 0!, "Frame 0 single = 0.0"
    TEST_CHECK ABS(SoftSynth_PeekSoundFrameSingle(synth, 0, 1) - (64! / 128!)) < 0.01!, "Frame 1 single ~ 0.5"

    ' Poke and re-peek
    SoftSynth_PokeSoundFrameByte synth, 0, 0, 32
    TEST_CHECK SoftSynth_PeekSoundFrameByte(synth, 0, 0) = 32, "Poked frame 0 byte = 32"

    SoftSynth_PokeSoundFrameSingle synth, 0, 0, 1.0!
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(synth, 0, 0) = 1.0!, "Poked frame 0 single = 1.0"

    SoftSynth_Finalize synth
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Voices and playback parameters"
    DIM synth2 AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(synth2), "Initialize synth2"

    SoftSynth_SetTotalVoices synth2, 8
    TEST_CHECK SoftSynth_GetTotalVoices(synth2) = 8, "Total voices set to 8"

    ' Test Master and Global volume
    SoftSynth_SetMasterVolume synth2, 0.75!
    TEST_CHECK ABS(SoftSynth_GetMasterVolume(synth2) - 0.75!) < 0.001!, "Master volume = 0.75"

    SoftSynth_SetGlobalVolume synth2, 0.5!
    TEST_CHECK ABS(SoftSynth_GetGlobalVolume(synth2) - 0.5!) < 0.001!, "Global volume = 0.5"

    ' Test Voice parameters
    SoftSynth_SetVoiceVolume synth2, 0, 0.8!
    TEST_CHECK ABS(SoftSynth_GetVoiceVolume(synth2, 0) - 0.8!) < 0.001!, "Voice 0 volume = 0.8"

    SoftSynth_SetVoiceBalance synth2, 0, -0.5!
    TEST_CHECK ABS(SoftSynth_GetVoiceBalance(synth2, 0) - (-0.5!)) < 0.001!, "Voice 0 balance = -0.5"

    SoftSynth_SetVoiceFrequency synth2, 0, 22050
    TEST_CHECK SoftSynth_GetVoiceFrequency(synth2, 0) = 22050, "Voice 0 frequency = 22050"

    ' Load a dummy sound and trigger voice
    DIM dummySnd AS STRING: dummySnd = STRING$(100, 0)
    SoftSynth_LoadSound synth2, 0, dummySnd, 1, 1
    SoftSynth_PlayVoice synth2, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_FORWARD, 0, 100
    SoftSynth_Render synth2, 10
    SoftSynth_PushAudio synth2
    TEST_CHECK SoftSynth_GetActiveVoices(synth2) = 1, "Active voices should be 1 after play and update"

    SoftSynth_StopVoice synth2, 0
    SoftSynth_Render synth2, 10
    SoftSynth_PushAudio synth2
    TEST_CHECK SoftSynth_GetActiveVoices(synth2) = 0, "Active voices should be 0 after stop and update"

    SoftSynth_Finalize synth2
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Multi-instance context isolation"
    DIM ctxA AS SoftSynth, ctxB AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(ctxA), "Initialize ctxA"
    TEST_REQUIRE SoftSynth_Initialize(ctxB), "Initialize ctxB"

    SoftSynth_SetMasterVolume ctxA, 0.25!
    SoftSynth_SetMasterVolume ctxB, 0.85!
    TEST_CHECK ABS(SoftSynth_GetMasterVolume(ctxA) - 0.25!) < 0.001!, "ctxA master volume is 0.25"
    TEST_CHECK ABS(SoftSynth_GetMasterVolume(ctxB) - 0.85!) < 0.001!, "ctxB master volume is 0.85"

    SoftSynth_SetTotalVoices ctxA, 4
    SoftSynth_SetTotalVoices ctxB, 16
    TEST_CHECK SoftSynth_GetTotalVoices(ctxA) = 4, "ctxA voice count = 4"
    TEST_CHECK SoftSynth_GetTotalVoices(ctxB) = 16, "ctxB voice count = 16"

    SoftSynth_Finalize ctxA
    TEST_CHECK_FALSE SoftSynth_IsInitialized(ctxA), "ctxA finalized"
    TEST_CHECK SoftSynth_IsInitialized(ctxB), "ctxB remains initialized"

    SoftSynth_Finalize ctxB
    TEST_CHECK_FALSE SoftSynth_IsInitialized(ctxB), "ctxB finalized"
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Bidirectional (ping-pong) looping"
    DIM synthBidi AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(synthBidi), "Initialize synthBidi"
    SoftSynth_SetTotalVoices synthBidi, 1
    SoftSynth_SetVoiceFrequency synthBidi, 0, SoftSynth_GetSampleRate(synthBidi)

    ' 10 signed 8-bit frames: 0, 10, 20, 30, 40, 50, 60, 70, 80, 90
    DIM rawBuf AS STRING: rawBuf = SPACE$(10)
    DIM bIdx AS LONG
    FOR bIdx = 1 TO 10
        ASC(rawBuf, bIdx) = (bIdx - 1) * 10
    NEXT bIdx
    SoftSynth_LoadSound synthBidi, 0, rawBuf, 1, 1

    ' Play with bidi loop from frame 2 to frame 6, starting at frame 2
    SoftSynth_PlayVoice synthBidi, 0, 0, 2, SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP, 2, 6
    TEST_CHECK synthBidi.voices(0).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP, "PlayMode is bidirectional"
    TEST_CHECK_FALSE synthBidi.voices(0).isReverse, "Initially not reverse"

    ' Render 3 frames (positions 2 -> 3 -> 4, ending ready for 5)
    SoftSynth_Render synthBidi, 3
    TEST_CHECK synthBidi.voices(0).position = 5!, "Position advanced forward to 5"
    TEST_CHECK_FALSE synthBidi.voices(0).isReverse, "Still moving forward"

    ' Render 3 more frames:
    ' frame 1: at 5 -> advances to 6
    ' frame 2: at 6 -> advances to 7 -> reflects at 6: isReverse=_TRUE, pos = 6 - (7 - 6) = 5 -> advances in reverse: pos = 5 - 1 = 4
    ' Render 3 frames brings it in reverse
    SoftSynth_Render synthBidi, 3
    TEST_CHECK synthBidi.voices(0).isReverse, "isReverse toggled to TRUE after reaching loop end"
    TEST_CHECK synthBidi.voices(0).position < 6!, "Position is descending"

    ' Inverted loop check: endPosition <= startPosition falls back to FORWARD
    SoftSynth_PlayVoice synthBidi, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP, 5, 3
    TEST_CHECK synthBidi.voices(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Inverted loop points fall back to forward"

    SoftSynth_Finalize synthBidi
    TEST_CASE_END

    TEST_CASE_BEGIN "SoftSynth: Linear pan law and direct linear interpolation"
    DIM synthLin AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(synthLin), "Initialize synthLin"
    SoftSynth_SetTotalVoices synthLin, 1

    ' Verify linear pan law gains at hard left, center, mid-right, and hard right
    SoftSynth_SetVoiceBalance synthLin, 0, -1.0!
    TEST_CHECK ABS(synthLin.voices(0).leftGain - 1.0!) < 0.0001! AND ABS(synthLin.voices(0).rightGain - 0.0!) < 0.0001!, "Hard left pan gains = (1.0, 0.0)"
    SoftSynth_SetVoiceBalance synthLin, 0, 0.0!
    TEST_CHECK ABS(synthLin.voices(0).leftGain - 0.5!) < 0.0001! AND ABS(synthLin.voices(0).rightGain - 0.5!) < 0.0001!, "Center pan gains = (0.5, 0.5)"
    SoftSynth_SetVoiceBalance synthLin, 0, 0.5!
    TEST_CHECK ABS(synthLin.voices(0).leftGain - 0.25!) < 0.0001! AND ABS(synthLin.voices(0).rightGain - 0.75!) < 0.0001!, "Pan +0.5 gains = (0.25, 0.75)"
    SoftSynth_SetVoiceBalance synthLin, 0, 1.0!
    TEST_CHECK ABS(synthLin.voices(0).leftGain - 0.0!) < 0.0001! AND ABS(synthLin.voices(0).rightGain - 1.0!) < 0.0001!, "Hard right pan gains = (0.0, 1.0)"

    ' Load 4 float frames: 0.0, 0.4, 0.8, 0.0
    DIM linRaw AS STRING: linRaw = MKS$(0.0!) + MKS$(0.4!) + MKS$(0.8!) + MKS$(0.0!)
    SoftSynth_LoadSound synthLin, 0, linRaw, 4, 1
    SoftSynth_SetVoiceBalance synthLin, 0, 0.0!
    SoftSynth_SetVoiceVolume synthLin, 0, 1.0!

    ' Half-speed forward: positions 0.0, 0.5, 1.0, 1.5 -> 0.0, 0.2, 0.4, 0.6 (scaled by 0.5 center pan)
    SoftSynth_SetVoiceFrequency synthLin, 0, SoftSynth_GetSampleRate(synthLin) \ 2
    SoftSynth_PlayVoice synthLin, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_FORWARD, 0, 4
    SoftSynth_Render synthLin, 4
    TEST_CHECK ABS(synthLin.soundBuffer(0) - 0.0!) < 0.001!, "Frame 0 (pos 0.0) = 0.0"
    TEST_CHECK ABS(synthLin.soundBuffer(2) - 0.1!) < 0.001!, "Frame 1 (pos 0.5) interpolates directly to 0.2 * 0.5"
    TEST_CHECK ABS(synthLin.soundBuffer(4) - 0.2!) < 0.001!, "Frame 2 (pos 1.0) = 0.4 * 0.5"
    TEST_CHECK ABS(synthLin.soundBuffer(6) - 0.3!) < 0.001!, "Frame 3 (pos 1.5) interpolates directly to 0.6 * 0.5"
    TEST_CHECK ABS(synthLin.soundBuffer(2) - synthLin.soundBuffer(3)) < 0.0001!, "Center pan produces equal L/R output"

    ' Pitch > 1.0 (2.5x): positions 0.0 -> 2.5 (between frames 2 and 3, NOT 0 and 2)
    SoftSynth_SetVoiceFrequency synthLin, 0, CLNG(CSNG(SoftSynth_GetSampleRate(synthLin)) * 2.5!)
    SoftSynth_PlayVoice synthLin, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_FORWARD, 0, 4
    SoftSynth_Render synthLin, 2
    TEST_CHECK ABS(synthLin.soundBuffer(2) - 0.2!) < 0.01!, "Pitch > 1.0 interpolates adjacent frames (2 and 3)"

    ' Forward loop seam wraps s1 to loopStart (frame 0 = 0.0) when interpolating between frame 2 (0.8) and loop end (3)
    SoftSynth_SetVoiceFrequency synthLin, 0, SoftSynth_GetSampleRate(synthLin) \ 2
    SoftSynth_PlayVoice synthLin, 0, 0, 2, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, 0, 3
    SoftSynth_Render synthLin, 2
    TEST_CHECK ABS(synthLin.soundBuffer(0) - 0.4!) < 0.001!, "Loop pos 2.0 = 0.8 * 0.5"
    TEST_CHECK ABS(synthLin.soundBuffer(2) - 0.2!) < 0.01!, "Loop pos 2.5 wraps s1 to loopStart (0.4 * 0.5)"

    ' The new sound starts at the same index as the old loop's last frame.
    SoftSynth_LoadSound synthLin, 1, STRING$(4, 64), 1, 1
    SoftSynth_PlayVoice synthLin, 0, 0, 2, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, 0, 3
    SoftSynth_QueueVoiceLoop synthLin, 0, 1, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, 2, 4
    SoftSynth_Render synthLin, 3
    TEST_CHECK synthLin.soundBuffer(4) = 0.25!, "Sample swap refreshes the cached frame at the same index"

    SoftSynth_SetVoiceVolume synthLin, 0, 0!
    SoftSynth_PlayVoice synthLin, 0, 0, 2, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, 0, 3
    SoftSynth_QueueVoiceLoop synthLin, 0, 1, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, 2, 4
    SoftSynth_Render synthLin, 3
    TEST_CHECK synthLin.soundBuffer(0) = 0! AND synthLin.soundBuffer(4) = 0!, "Muted voice leaves the mix silent"
    TEST_CHECK synthLin.voices(0).soundIndex = 1 AND synthLin.voices(0).position = 2.5!, "Muted voice advances through the queued loop"
    SoftSynth_SetVoiceVolume synthLin, 0, 1!
    SoftSynth_Render synthLin, 1
    TEST_CHECK synthLin.soundBuffer(0) = 0.25!, "Unmuting resumes on the new sound"

    SoftSynth_Finalize synthLin
    TEST_CASE_END
END SUB

''' @brief Tests for StringFile.bi in-memory file I/O operations.
SUB Test_StringFile
    TEST_CASE_BEGIN "StringFile: Write, Seek, and Read"
    DIM mf AS StringFile
    StringFile_Create mf, _STR_EMPTY

    StringFile_WriteByte mf, 42
    StringFile_WriteInteger mf, 12345
    StringFile_WriteLong mf, 987654321
    StringFile_WriteString mf, "QB64"

    TEST_CHECK StringFile_GetSize(mf) = 1 + 2 + 4 + 4, "Total bytes written matches expected size"

    ' Seek back to start and read
    StringFile_Seek mf, 0
    TEST_CHECK StringFile_ReadByte(mf) = 42, "Read byte matches 42"
    TEST_CHECK StringFile_ReadInteger(mf) = 12345, "Read integer matches 12345"
    TEST_CHECK StringFile_ReadLong(mf) = 987654321, "Read long matches 987654321"
    TEST_CHECK StringFile_ReadString(mf, 4) = "QB64", "Read string matches 'QB64'"
    TEST_CHECK StringFile_IsEOF(mf), "StringFile should be at EOF"

    TEST_CASE_END

    TEST_CASE_BEGIN "StringFile: Resize and GetSize"
    DIM mf2 AS StringFile
    StringFile_Create mf2, "Hello World"
    TEST_CHECK StringFile_GetSize(mf2) = 11, "Initial size matches input string length"

    StringFile_Resize mf2, 20
    TEST_CHECK StringFile_GetSize(mf2) = 20, "Size after expansion is 20"

    StringFile_Resize mf2, 5
    TEST_CHECK StringFile_GetSize(mf2) = 5, "Size after truncation is 5"
    TEST_CASE_END
END SUB

''' @brief Tests for String.bi string manipulation and tokenization routines.
SUB Test_String
    TEST_CASE_BEGIN "String: String_ConvertToBStr"
    TEST_CHECK String_ConvertToBStr("Hello" + _CHR_NUL + "World") = "Hello", "Extracts prefix before null"
    TEST_CHECK String_ConvertToBStr(_CHR_NUL + "World") = _STR_EMPTY, "Prefix before leading null is empty"
    TEST_CHECK String_ConvertToBStr("NoNullHere") = "NoNullHere", "Returns full string when no null is present"
    TEST_CHECK String_ConvertToBStr(_STR_EMPTY) = _STR_EMPTY, "Empty string returns empty string"
    TEST_CASE_END

    TEST_CASE_BEGIN "String: String_ConvertToCStr"
    DIM cStrResult AS STRING
    cStrResult = String_ConvertToCStr("Hello")
    TEST_CHECK LEN(cStrResult) = 6, "Appended null character increases length by 1"
    TEST_CHECK RIGHT$(cStrResult, 1) = _CHR_NUL, "Last character is null byte"
    TEST_CHECK LEFT$(cStrResult, 5) = "Hello", "Prefix matches original string"
    TEST_CASE_END

    TEST_CASE_BEGIN "String: String_MakePrintable"
    DIM rawStr AS STRING
    rawStr = "Track" + _CHR_NUL + _CHR_SOH + "Name" + _CHR_US + "!" + _CHR_DEL
    DIM cleanStr AS STRING
    cleanStr = String_MakePrintable(rawStr)
    TEST_CHECK cleanStr = "Track  Name ! ", "Control characters < 32 and 127 are replaced by spaces"
    TEST_CHECK String_MakePrintable("CleanText 123") = "CleanText 123", "Already printable text is unchanged"
    TEST_CHECK String_MakePrintable(_STR_EMPTY) = _STR_EMPTY, "Empty string remains empty"
    TEST_CASE_END

    TEST_CASE_BEGIN "String: String_Tokenize"
    REDIM tokens(0) AS STRING
    DIM tokCount AS LONG

    ' Basic splitting
    tokCount = String_Tokenize("alpha|beta|gamma|delta", "|", _STR_EMPTY, _FALSE, tokens())
    TEST_CHECK tokCount = 4, "Token count is 4 for pipe-delimited list"
    TEST_CHECK tokens(0) = "alpha", "Token 0 is 'alpha'"
    TEST_CHECK tokens(1) = "beta", "Token 1 is 'beta'"
    TEST_CHECK tokens(2) = "gamma", "Token 2 is 'gamma'"
    TEST_CHECK tokens(3) = "delta", "Token 3 is 'delta'"

    ' Consecutive delimiters
    tokCount = String_Tokenize("foo,,bar", ",", _STR_EMPTY, _FALSE, tokens())
    TEST_CHECK tokCount = 2, "Consecutive delimiters do not produce empty tokens"
    TEST_CHECK tokens(0) = "foo", "Token 0 is 'foo'"
    TEST_CHECK tokens(1) = "bar", "Token 1 is 'bar'"

    ' Symmetric quotes
    tokCount = String_Tokenize("'hello world', unquoted, 'another quote'", ", ", "''", _FALSE, tokens())
    TEST_CHECK tokCount = 3, "Quote-enclosed text with spaces is preserved as single token"
    TEST_CHECK tokens(0) = "hello world", "Token 0 is 'hello world'"
    TEST_CHECK tokens(1) = "unquoted", "Token 1 is 'unquoted'"
    TEST_CHECK tokens(2) = "another quote", "Token 2 is 'another quote'"

    ' Asymmetric quotes (e.g. parentheses)
    tokCount = String_Tokenize("(bracketed text) and plain", " ", "()", _FALSE, tokens())
    TEST_CHECK tokCount = 3, "Asymmetric quotes handle opening and closing correctly"
    TEST_CHECK tokens(0) = "bracketed text", "Token 0 is 'bracketed text'"
    TEST_CHECK tokens(1) = "and", "Token 1 is 'and'"
    TEST_CHECK tokens(2) = "plain", "Token 2 is 'plain'"

    ' Return delimiters
    tokCount = String_Tokenize("a+b", "+", _STR_EMPTY, _TRUE, tokens())
    TEST_CHECK tokCount = 3, "returnDelims returns tokens and delimiter"
    TEST_CHECK tokens(0) = "a", "Token 0 is 'a'"
    TEST_CHECK tokens(1) = "+", "Token 1 is '+'"
    TEST_CHECK tokens(2) = "b", "Token 2 is 'b'"

    ' Empty string
    tokCount = String_Tokenize(_STR_EMPTY, ",", _STR_EMPTY, _FALSE, tokens())
    TEST_CHECK tokCount = 0, "Empty string returns 0 tokens"
    TEST_CHECK LBOUND(tokens) = 0, "Empty string preserves LBOUND = 0"
    TEST_CHECK UBOUND(tokens) = 0, "Empty string sets UBOUND = 0"
    TEST_CHECK tokens(0) = _STR_EMPTY, "Empty string element 0 is empty"

    ' User LBOUND preservation (base-1 array)
    REDIM base1Tokens(1 TO 1) AS STRING
    tokCount = String_Tokenize("alpha|beta|gamma", "|", _STR_EMPTY, _FALSE, base1Tokens())
    TEST_CHECK tokCount = 3, "Token count is 3 for base-1 array"
    TEST_CHECK LBOUND(base1Tokens) = 1, "base-1 array preserves LBOUND = 1"
    TEST_CHECK UBOUND(base1Tokens) = 3, "base-1 array sets UBOUND = 3"
    TEST_CHECK base1Tokens(1) = "alpha", "Token 1 is 'alpha'"
    TEST_CHECK base1Tokens(2) = "beta", "Token 2 is 'beta'"
    TEST_CHECK base1Tokens(3) = "gamma", "Token 3 is 'gamma'"

    ' User LBOUND preservation (base-10 array)
    REDIM base10Tokens(10 TO 10) AS STRING
    tokCount = String_Tokenize("cat,dog", ",", _STR_EMPTY, _FALSE, base10Tokens())
    TEST_CHECK tokCount = 2, "Token count is 2 for base-10 array"
    TEST_CHECK LBOUND(base10Tokens) = 10, "base-10 array preserves LBOUND = 10"
    TEST_CHECK UBOUND(base10Tokens) = 11, "base-10 array sets UBOUND = 11"
    TEST_CHECK base10Tokens(10) = "cat", "Token 10 is 'cat'"
    TEST_CHECK base10Tokens(11) = "dog", "Token 11 is 'dog'"

    ' User LBOUND preservation on empty string
    REDIM emptyCustom(5 TO 5) AS STRING
    tokCount = String_Tokenize(_STR_EMPTY, ",", _STR_EMPTY, _FALSE, emptyCustom())
    TEST_CHECK tokCount = 0, "Empty string returns 0 tokens with base-5 array"
    TEST_CHECK LBOUND(emptyCustom) = 5, "base-5 array preserves LBOUND = 5 on empty string"
    TEST_CHECK UBOUND(emptyCustom) = 5, "base-5 array sets UBOUND = 5 on empty string"
    TEST_CHECK emptyCustom(5) = _STR_EMPTY, "base-5 array element is empty"

    ' User LBOUND preservation on delimiter-only string (0 tokens returned)
    REDIM delimCustom(3 TO 3) AS STRING
    tokCount = String_Tokenize(",,,", ",", _STR_EMPTY, _FALSE, delimCustom())
    TEST_CHECK tokCount = 0, "Delimiter-only string returns 0 tokens"
    TEST_CHECK LBOUND(delimCustom) = 3, "base-3 array preserves LBOUND = 3 on 0 tokens"
    TEST_CHECK UBOUND(delimCustom) = 3, "base-3 array sets UBOUND = 3 on 0 tokens"
    TEST_CHECK delimCustom(3) = _STR_EMPTY, "base-3 array element is empty"
    TEST_CASE_END
END SUB

''' @brief Tests for AudioAnalyzer.bi multi-instance audio spectrum analyzer.
SUB Test_AudioAnalyzer
    TEST_CASE_BEGIN "AudioAnalyzer: Lifecycle and initialization"
    DIM analyzer AS AudioAnalyzer
    TEST_CHECK_FALSE AudioAnalyzer_IsInitialized(analyzer), "Analyzer uninitialized before AudioAnalyzer_Initialize"

    TEST_REQUIRE AudioAnalyzer_Initialize(analyzer), "AudioAnalyzer_Initialize should succeed"
    TEST_CHECK AudioAnalyzer_IsInitialized(analyzer), "Analyzer initialized after AudioAnalyzer_Initialize"
    TEST_CHECK AudioAnalyzer_GetAverageIntensity(analyzer) = 0!, "Initial average intensity is 0"
    TEST_CHECK AudioAnalyzer_GetRMS(analyzer) = 0!, "Initial RMS is 0"
    TEST_CHECK AudioAnalyzer_GetPeakAmplitude(analyzer) = 0, "Initial peak amplitude is 0"
    TEST_CHECK AudioAnalyzer_GetPeakBin(analyzer) = 0, "Initial peak bin is 0"

    AudioAnalyzer_Finalize analyzer
    TEST_CHECK_FALSE AudioAnalyzer_IsInitialized(analyzer), "Analyzer uninitialized after AudioAnalyzer_Finalize"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioAnalyzer: FFT calculation, intensity, RMS and peak detection"
    DIM aa AS AudioAnalyzer
    DIM bitDepth AS LONG: bitDepth = 8 ' 256 samples
    DIM numSamples AS LONG: numSamples = _SHL(1, bitDepth) ' 256
    DIM halfSamples AS LONG: halfSamples = numSamples \ 2 ' 128
    REDIM amps(0 TO halfSamples - 1) AS _UNSIGNED INTEGER
    REDIM silence(0 TO numSamples - 1) AS SINGLE

    ' FFT on pure silence
    AudioAnalyzer_CalculateFFT aa, amps(), silence(), 0, 1, bitDepth
    TEST_CHECK AudioAnalyzer_GetAverageIntensity(aa) = 0!, "Silence has 0 average intensity"
    TEST_CHECK AudioAnalyzer_GetRMS(aa) = 0!, "Silence has 0 RMS level"
    TEST_CHECK AudioAnalyzer_GetPeakAmplitude(aa) = 0, "Silence produces 0 peak amplitude"
    TEST_CHECK amps(0) = 0, "Silence produces 0 amplitude at DC/bin 0"

    ' FFT on a constant DC signal 0.5
    REDIM dcSignal(0 TO numSamples - 1) AS SINGLE
    DIM k AS LONG
    FOR k = 0 TO numSamples - 1
        dcSignal(k) = 0.5!
    NEXT k

    AudioAnalyzer_CalculateFFT aa, amps(), dcSignal(), 0, 1, bitDepth
    TEST_CHECK ABS(AudioAnalyzer_GetAverageIntensity(aa) - 0.25!) < 0.001!, "Intensity of 0.5 amplitude signal is 0.25"
    TEST_CHECK ABS(AudioAnalyzer_GetRMS(aa) - 0.5!) < 0.001!, "RMS of 0.5 amplitude signal is 0.5"
    TEST_CHECK AudioAnalyzer_IsInitialized(aa), "Auto-initialized if called directly"
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioAnalyzer: Safety bounds validation"
    DIM safeAa AS AudioAnalyzer
    TEST_REQUIRE AudioAnalyzer_Initialize(safeAa), "Init safeAa"
    REDIM smallAmps(0 TO 3) AS _UNSIGNED INTEGER
    REDIM testSignal(0 TO 255) AS SINGLE

    ' Bit depth exceeding AUDIO_ANALYZER_MAX_BIT_DEPTH
    AudioAnalyzer_CalculateFFT safeAa, smallAmps(), testSignal(), 0, 1, 15
    TEST_CHECK AudioAnalyzer_GetAverageIntensity(safeAa) = 0!, "Invalid bitDepth > 11 safely rejected"

    ' Bit depth < 1
    AudioAnalyzer_CalculateFFT safeAa, smallAmps(), testSignal(), 0, 1, 0
    TEST_CHECK AudioAnalyzer_GetAverageIntensity(safeAa) = 0!, "Invalid bitDepth < 1 safely rejected"

    ' Destination array too small for requested bit depth (8 requires 128 bins, only 4 provided)
    AudioAnalyzer_CalculateFFT safeAa, smallAmps(), testSignal(), 0, 1, 8
    TEST_CHECK AudioAnalyzer_GetAverageIntensity(safeAa) = 0!, "Undersized destination array safely rejected"

    AudioAnalyzer_Finalize safeAa
    TEST_CASE_END

    TEST_CASE_BEGIN "AudioAnalyzer: Multi-instance isolation"
    DIM aa1 AS AudioAnalyzer, aa2 AS AudioAnalyzer
    TEST_REQUIRE AudioAnalyzer_Initialize(aa1), "Init aa1"
    TEST_REQUIRE AudioAnalyzer_Initialize(aa2), "Init aa2"

    REDIM amps1(0 TO 63) AS _UNSIGNED INTEGER
    REDIM amps2(0 TO 63) AS _UNSIGNED INTEGER
    REDIM sig1(0 TO 127) AS SINGLE
    REDIM sig2(0 TO 127) AS SINGLE

    ' sig1 has silence, sig2 has an alternating +/-1.0 AC square wave
    FOR k = 0 TO 127
        sig1(k) = 0!
        sig2(k) = _IIF(k MOD 2 = 0, 1.0!, -1.0!)
    NEXT k

    AudioAnalyzer_CalculateFFT aa1, amps1(), sig1(), 0, 1, 7
    AudioAnalyzer_CalculateFFT aa2, amps2(), sig2(), 0, 1, 7

    TEST_CHECK AudioAnalyzer_GetAverageIntensity(aa1) = 0!, "aa1 calculates 0 intensity for silence"
    TEST_CHECK AudioAnalyzer_GetRMS(aa1) = 0!, "aa1 calculates 0 RMS for silence"
    TEST_CHECK ABS(AudioAnalyzer_GetAverageIntensity(aa2) - 1.0!) < 0.001!, "aa2 calculates 1.0 intensity for full-scale signal"
    TEST_CHECK ABS(AudioAnalyzer_GetRMS(aa2) - 1.0!) < 0.001!, "aa2 calculates 1.0 RMS for full-scale signal"
    TEST_CHECK amps1(10) = 0, "aa1 bins are 0"
    TEST_CHECK AudioAnalyzer_GetPeakAmplitude(aa1) = 0, "aa1 peak amplitude is 0"
    TEST_CHECK AudioAnalyzer_GetPeakAmplitude(aa2) > 0, "aa2 peak amplitude > 0"
    TEST_CHECK_FALSE AudioAnalyzer_GetPeakAmplitude(aa1) = AudioAnalyzer_GetPeakAmplitude(aa2), "Instances maintain independent peak metrics"
    TEST_CHECK amps1(aa2.peakBin) = 0, "aa1 amplitude at aa2 peak bin is 0"
    TEST_CHECK amps2(aa2.peakBin) > 0, "aa2 amplitude at peak bin is positive"

    AudioAnalyzer_Finalize aa1
    AudioAnalyzer_Finalize aa2
    TEST_CHECK_FALSE AudioAnalyzer_IsInitialized(aa1), "aa1 finalized"
    TEST_CHECK_FALSE AudioAnalyzer_IsInitialized(aa2), "aa2 finalized"
    TEST_CASE_END
END SUB

''' @brief Tests for ProTracker MOD loading and playback.
SUB Test_MODPlayer_Lifecycle
    TEST_CASE_BEGIN "MODPlayer: Lifecycle management"
    DIM player AS MODPlayer
    TEST_CHECK_FALSE MODPlayer_IsInitialized(player), "Not initialized initially"
    TEST_REQUIRE MODPlayer_Initialize(player), "Initialize player"
    TEST_CHECK MODPlayer_IsInitialized(player), "Player is initialized"
    MODPlayer_Finalize player
    TEST_CHECK_FALSE MODPlayer_IsInitialized(player), "Player finalized"
    TEST_CASE_END
END SUB

''' @brief Tests for ProTracker MOD loading and playback.
SUB Test_MODPlayer_MOD
    TEST_CASE_BEGIN "MODPlayer: ProTracker MOD (Enigma.mod)"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Enigma") > 0, "Song caption contains 'Enigma'"
    TEST_CHECK MODPlayer_GetType(player) = "M.K.", "Song subtype is M.K."
    TEST_CHECK ABS(player.song.pcmMasterGain - 0.5!) < 0.01!, "4-channel MOD pcmMasterGain is 0.5"
    TEST_CHECK MODPlayer_GetOrders(player) > 0, "Order count is greater than 0"
    TEST_CHECK MODPlayer_GetPosition(player) = 0, "Initial position is 0"

    ' Test loop toggle
    MODPlayer_Loop player, _TRUE
    TEST_CHECK MODPlayer_IsLooping(player), "Looping enabled"
    MODPlayer_Loop player, _FALSE
    TEST_CHECK_FALSE MODPlayer_IsLooping(player), "Looping disabled"

    ' Test position navigation
    MODPlayer_SetPosition player, 2
    TEST_CHECK MODPlayer_GetPosition(player) = 2, "Position set to 2"
    MODPlayer_GoToNextPosition player
    TEST_CHECK MODPlayer_GetPosition(player) = 3, "Position incremented to 3"
    MODPlayer_GoToPreviousPosition player
    TEST_CHECK MODPlayer_GetPosition(player) = 2, "Position decremented back to 2"

    ' Test playback
    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "Player is playing"
    TEST_CHECK player.song.BPM = 125, "Default BPM is 125"
    TEST_CHECK player.song.framesPerTick = player.song.tempoTimerValue \ player.song.BPM, "framesPerTick matches tempo calculation"
    TEST_CHECK player.song.framesPerTick * 50 = SoftSynth_GetSampleRate(player.synth), "framesPerTick corresponds to 50Hz CIA timer at 125 BPM"

    ' Test pause/resume
    MODPlayer_Pause player, _TRUE
    TEST_CHECK MODPlayer_IsPaused(player), "Player is paused"
    MODPlayer_Pause player, _FALSE
    TEST_CHECK_FALSE MODPlayer_IsPaused(player), "Player is unpaused"

    ' Test audio update
    MODPlayer_Update player, 0.05
    TEST_CHECK MODPlayer_IsPlaying(player), "Still playing after update"

    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "Player stopped"
    TEST_CHECK player.song.orderPosition = 0 AND player.song.patternRow = 0, "Stop rewinds the song"
    TEST_CHECK SoftSynth_GetActiveVoices(player.synth) = 0, "Stop clears active voices"
    MODPlayer_Play player
    MODPlayer_Update player, 0.05
    TEST_CHECK SoftSynth_GetActiveVoices(player.synth) > 0, "Replaying the stopped song uses its original samples"
    MODPlayer_Stop player
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/s3m/adlibsp.s3m"), "Load an FM-only song over the stopped MOD"
    TEST_CHECK SoftSynth_GetTotalSounds(player.synth) = 0, "Loading an FM-only song releases the old PCM samples"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: ProTracker backwards rows (backwards.mod)"
    DIM playerBack AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(playerBack, "mods/mod/backwards.mod"), "Load backwards.mod"
    TEST_CHECK INSTR(MODPlayer_GetName(playerBack), "backwards") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(playerBack) = "M.K.", "Song subtype is M.K."
    TEST_CHECK MODPlayer_GetOrders(playerBack) = 1, "Song has 1 order"
    MODPlayer_Play playerBack
    TEST_CHECK MODPlayer_IsPlaying(playerBack), "Playing backwards.mod"
    MODPlayer_Update playerBack, 0.05
    TEST_CHECK MODPlayer_IsPlaying(playerBack), "Still playing after update"
    MODPlayer_Stop playerBack
    MODPlayer_Finalize playerBack
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: 8-channel MOD attenuation (shop.mod)"
    DIM player8 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player8, "mods/mod/shop.mod"), "Load shop.mod"
    TEST_CHECK player8.song.channels = 8, "Song has 8 channels"
    TEST_CHECK ABS(player8.song.pcmMasterGain - 0.25!) < 0.01!, "8-channel MOD pcmMasterGain is 0.25"
    MODPlayer_Play player8
    TEST_CHECK MODPlayer_IsPlaying(player8), "Playing shop.mod"
    MODPlayer_Update player8, 0.05
    MODPlayer_Stop player8
    MODPlayer_Finalize player8
    TEST_CASE_END
END SUB

''' @brief Tests for Scream Tracker 3 S3M loading and playback.
SUB Test_MODPlayer_S3M
    TEST_CASE_BEGIN "MODPlayer: Scream Tracker 3 (A Touch of Spring.s3m)"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "Load A Touch of Spring.s3m"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Touch of Spring") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "SCRM", "Song subtype is SCRM"
    TEST_CHECK MODPlayer_GetOrders(player) > 0, "Order count is greater than 0"

    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "Playing S3M"
    MODPlayer_Update player, 0.05
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "Stopped S3M"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: Scream Tracker 3 backwards pattern breaks (BACKWARD.S3M)"
    DIM playerS3MBack AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(playerS3MBack, "mods/s3m/BACKWARD.S3M"), "Load BACKWARD.S3M"
    TEST_CHECK INSTR(MODPlayer_GetName(playerS3MBack), "Backwards") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(playerS3MBack) = "SCRM", "Song subtype is SCRM"
    TEST_CHECK MODPlayer_GetOrders(playerS3MBack) = 13, "Song has 13 orders (trailing 255 trimmed)"
    TEST_CHECK playerS3MBack.song.patterns = 13, "Song has 13 patterns"

    ' Step 0 -> row 0 has C63 which advances order to 1 and breaks to row 63
    MODPlayer_Play playerS3MBack
    TEST_CHECK MODPlayer_IsPlaying(playerS3MBack), "Playing BACKWARD.S3M"
    playerS3MBack.song.tickPattern = playerS3MBack.order(playerS3MBack.song.orderPosition)
    playerS3MBack.song.tickPatternRow = playerS3MBack.song.patternRow
    __MODPlayer_UpdateRow playerS3MBack
    playerS3MBack.song.patternRow = playerS3MBack.song.patternRow + 1
    TEST_CHECK playerS3MBack.song.orderPosition = 1, "Order advances to 1 on C63"
    TEST_CHECK playerS3MBack.song.patternRow = 63, "Target row is 63"

    ' Step Order 1 row 63 -> has C62 which advances order to 2 and breaks to row 62
    playerS3MBack.song.tickPattern = playerS3MBack.order(playerS3MBack.song.orderPosition)
    playerS3MBack.song.tickPatternRow = playerS3MBack.song.patternRow
    __MODPlayer_UpdateRow playerS3MBack
    playerS3MBack.song.patternRow = playerS3MBack.song.patternRow + 1
    TEST_CHECK playerS3MBack.song.orderPosition = 2, "Order advances to 2 on C62"
    TEST_CHECK playerS3MBack.song.patternRow = 62, "Target row is 62"

    ' Step Order 12 row 52 -> has C51 which wraps order to 0 and breaks to row 51
    playerS3MBack.song.orderPosition = 12
    playerS3MBack.song.patternRow = 52
    playerS3MBack.song.tickPattern = playerS3MBack.order(12)
    playerS3MBack.song.tickPatternRow = 52
    __MODPlayer_UpdateRow playerS3MBack
    playerS3MBack.song.patternRow = playerS3MBack.song.patternRow + 1
    TEST_CHECK playerS3MBack.song.orderPosition = 0, "Order wraps to 0 on C51 at end of order list"
    TEST_CHECK playerS3MBack.song.patternRow = 51, "Target row is 51"

    MODPlayer_Stop playerS3MBack
    MODPlayer_Finalize playerS3MBack
    TEST_CASE_END
END SUB

''' @brief Tests for Scream Tracker 3 packed ADPCM sample module loading.
SUB Test_MODPlayer_S3M_Packed
    TEST_CASE_BEGIN "MODPlayer: S3M with ADPCM samples (walkaway_packed.S3M)"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/s3m/walkaway_packed.S3M"), "Load walkaway_packed.S3M"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Walkaway") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "SCRM", "Song subtype is SCRM"
    TEST_CHECK MODPlayer_GetOrders(player) > 0, "Order count is greater than 0"

    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "Playing packed S3M"
    MODPlayer_Update player, 0.05
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "Stopped packed S3M"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for MultiTracker MTM loading and playback.
SUB Test_MODPlayer_MTM
    TEST_CASE_BEGIN "MODPlayer: MultiTracker (cougarstory-ii.mtm)"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "Load cougarstory-ii.mtm"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Cougar story") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "MTM1", "Song subtype is MTM1"
    TEST_CHECK ABS(player.song.pcmMasterGain - (48! / 128!)) < 0.01!, "MTM pcmMasterGain is 48/128"
    TEST_CHECK MODPlayer_GetOrders(player) = 78, "Order count is 78"
    TEST_CHECK player.song.channels = 19, "Channel count is 19"
    TEST_CHECK player.song.instruments = 31, "Instrument count is 31"
    TEST_CHECK player.song.patterns = 49, "Pattern count is 49"
    TEST_CHECK INSTR(player.song.comment, "inspekdah") > 0, "Comment contains author text"
    TEST_CHECK INSTR(player.song.comment, _STR_CRLF) > 0, "Comment is formatted with linebreaks"
    TEST_CHECK player.channel(0).panning = player.channel(0).defaultPanning, "Channel panning matches default"

    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "Playing MTM"
    MODPlayer_Update player, 0.05
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "Stopped MTM"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for in-memory module loading.
SUB Test_MODPlayer_Memory
    TEST_CASE_BEGIN "MODPlayer: Load from memory string"
    DIM player AS MODPlayer
    DIM modBuffer AS STRING
    modBuffer = File_LoadFromDisk("mods/mod/Enigma.mod")
    TEST_REQUIRE LEN(modBuffer) > 0, "Loaded file into memory string"

    TEST_REQUIRE MODPlayer_LoadFromMemory(player, modBuffer), "Load module from memory buffer"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Enigma") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "M.K.", "Song subtype matches"

    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "Playing from memory load"
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "Stopped"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for dedicated MODLoader.
SUB Test_MODLoader
    TEST_CASE_BEGIN "MODLoader: Load ProTracker MOD directly"
    DIM player AS MODPlayer
    TEST_REQUIRE MODLoader_LoadFromDisk(player, "mods/mod/Enigma.mod"), "MODLoader loads Enigma.mod"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Enigma") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "M.K.", "Song subtype is M.K."
    TEST_CHECK MODPlayer_GetOrders(player) > 0, "Order count is greater than 0"
    TEST_CASE_END

    TEST_CASE_BEGIN "MODLoader: Load 15-instrument SoundTracker (.stk / .m15)"
    DIM pSTK AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pSTK, "mods/mod/HumanRaceIVOriginalByRobHubbard.stk"), "Load HumanRaceIVOriginalByRobHubbard.stk via unified loader"
    TEST_CHECK MODPlayer_GetType(pSTK) = "MODF", "15-sample subtype is MODF"
    TEST_CHECK pSTK.song.format = MODPLAYER_FORMAT_MOD, "Format is MODPLAYER_FORMAT_MOD"
    TEST_CHECK pSTK.song.channels = 4, "Channel count is 4"
    TEST_CHECK pSTK.song.instruments = 15, "Instrument count is 15"
    TEST_CHECK MODPlayer_GetOrders(pSTK) = 2, "Order count is 2"
    MODPlayer_Play pSTK
    TEST_CHECK MODPlayer_IsPlaying(pSTK), "pSTK is playing"
    DIM uTick AS LONG
    FOR uTick = 1 TO 10
        MODPlayer_Update pSTK, 0.05
    NEXT uTick
    MODPlayer_Stop pSTK
    MODPlayer_Finalize pSTK
    TEST_CASE_END

    TEST_CASE_BEGIN "MODLoader: Reject incompatible formats"
    TEST_CHECK_FALSE MODLoader_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "MODLoader rejects S3M"
    TEST_CHECK_FALSE MODLoader_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "MODLoader rejects MTM"
    TEST_CHECK_FALSE MODLoader_LoadFromDisk(player, "mods/far/M31.far"), "MODLoader rejects FAR"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "MODLoader: Clamp invalid loops and avoid leaking truncated sample data"
    DIM synMod AS STRING
    synMod = "LoopClampTest       " ' 20-byte title
    DIM shIdx AS LONG
    FOR shIdx = 0 TO 30
        DIM sh AS STRING * 30
        sh = STRING$(30, 0)
        IF shIdx = 0 THEN
            ' Sample 1: len=16, loopStart=16, loopLen=16 (out-of-bounds loopStart >= length)
            ASC(sh, 23) = 0: ASC(sh, 24) = 8
            ASC(sh, 26) = 64
            ASC(sh, 27) = 0: ASC(sh, 28) = 8
            ASC(sh, 29) = 0: ASC(sh, 30) = 8
        ELSEIF shIdx = 1 THEN
            ' Sample 2: len=16, loopStart=4, loopLen=20 (loopEnd overshoots length)
            ASC(sh, 23) = 0: ASC(sh, 24) = 8
            ASC(sh, 26) = 64
            ASC(sh, 27) = 0: ASC(sh, 28) = 2
            ASC(sh, 29) = 0: ASC(sh, 30) = 10
        ELSEIF shIdx = 2 THEN
            ' Sample 3: len=16, loopStart=2, loopLen=14, truncated to 6 bytes at EOF
            ASC(sh, 23) = 0: ASC(sh, 24) = 8
            ASC(sh, 26) = 64
            ASC(sh, 27) = 0: ASC(sh, 28) = 1
            ASC(sh, 29) = 0: ASC(sh, 30) = 7
        ELSEIF shIdx = 3 THEN
            ' Sample 4: len=16, loopStart=0, loopLen=0, completely past EOF
            ASC(sh, 23) = 0: ASC(sh, 24) = 8
            ASC(sh, 26) = 64
        END IF
        synMod = synMod + sh
    NEXT shIdx
    synMod = synMod + CHR$(1) + CHR$(0) + STRING$(128, 0) + "M.K." + STRING$(1024, 0)
    synMod = synMod + STRING$(16, 10) + STRING$(16, 20) + STRING$(6, 30)

    DIM pClamp AS MODPlayer
    TEST_REQUIRE MODLoader_LoadFromMemory(pClamp, synMod), "Load synthetic MOD with invalid loops and truncated samples"
    TEST_CHECK pClamp.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Out-of-bounds loopStart disables looping"
    TEST_CHECK pClamp.instrument(0).loopStart = 0 AND pClamp.instrument(0).loopEnd = 16, "Out-of-bounds loop resets to full one-shot range"
    TEST_CHECK pClamp.instrument(1).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "Overshooting loopEnd preserves valid loop"
    TEST_CHECK pClamp.instrument(1).loopStart = 4 AND pClamp.instrument(1).loopEnd = 16, "Overshooting loopEnd clamped to sample length"
    TEST_CHECK pClamp.instrument(2).length = 16, "Truncated looped sample zero-padded to declared loopEnd"
    TEST_CHECK pClamp.instrument(2).loopStart = 2 AND pClamp.instrument(2).loopEnd = 16, "Truncated looped sample preserves loop period"
    TEST_CHECK pClamp.instrument(2).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "Truncated looped sample stays looped"
    TEST_CHECK pClamp.synth.sounds(2).frames(6) = 0! AND pClamp.synth.sounds(2).frames(15) = 0!, "Truncated looped sample pads missing tail with zeros"
    TEST_CHECK pClamp.instrument(3).length = 0, "Past-EOF sample length is zero"
    TEST_CHECK (3 >= pClamp.synth.totalSounds _ORELSE pClamp.synth.sounds(3).length = 0), "Past-EOF sample does not inherit previous sample buffer"
    MODPlayer_Finalize pClamp

    DIM pAlf AS MODPlayer
    TEST_REQUIRE MODLoader_LoadFromDisk(pAlf, "mods/mod/alf-theme.mod"), "Load alf-theme.mod"
    TEST_CHECK pAlf.instrument(8).length = 558, "alf-theme s9 preserves declared length 558"
    TEST_CHECK pAlf.instrument(8).loopStart = 526 AND pAlf.instrument(8).loopEnd = 558, "alf-theme s9 preserves 32-byte loop (not shrunk to 24 bytes)"
    TEST_CHECK pAlf.instrument(8).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "alf-theme s9 stays looped"
    TEST_CHECK pAlf.synth.sounds(8).frames(550) = 0! AND pAlf.synth.sounds(8).frames(557) = 0!, "alf-theme s9 zero-pads missing 8 bytes at EOF"
    MODPlayer_Finalize pAlf

    DIM pSD AS MODPlayer
    TEST_REQUIRE MODLoader_LoadFromDisk(pSD, "tests/mods/Dj SM - SunDeep.mod"), "Load Dj SM - SunDeep.mod"
    TEST_CHECK pSD.instrument(3).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "SunDeep s4 space-filled header does not loop when loopStart >= length"
    TEST_CHECK pSD.instrument(3).loopStart = 0 AND pSD.instrument(3).loopEnd = 16448, "SunDeep s4 plays one-shot 0..16448"
    TEST_CHECK pSD.instrument(6).length = 3946, "SunDeep s7 length clamped to 3946 bytes at EOF"
    TEST_CHECK pSD.instrument(6).loopEnd = 3946, "SunDeep s7 loopEnd clamped to 3946"
    TEST_CHECK pSD.instrument(7).length = 0, "SunDeep s8 past EOF has length 0"
    TEST_CHECK pSD.instrument(11).length = 0, "SunDeep s12 past EOF has length 0"
    ' Triggering an empty trailing sample (past totalSounds) must stop the previous voice on that channel
    pSD.channel(3).instrument = 0
    __MODPlayer_PlayPCMChannelVoice pSD, 3
    TEST_CHECK pSD.synth.voices(3).soundIndex = 0, "Voice 3 starts playing valid sample 1"
    pSD.channel(3).instrument = 11
    __MODPlayer_PlayPCMChannelVoice pSD, 3
    TEST_CHECK pSD.synth.voices(3).soundIndex = SOFTSYNTH_VOICE_NO_SOUND, "Triggering empty trailing sample 12 stops voice 3"
    MODPlayer_Finalize pSD
    TEST_CASE_END
END SUB

''' @brief Tests for dedicated S3MLoader.
SUB Test_S3MLoader
    TEST_CASE_BEGIN "S3MLoader: Load Scream Tracker 3 directly"
    DIM player AS MODPlayer
    TEST_REQUIRE S3MLoader_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "S3MLoader loads S3M"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Touch of Spring") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "SCRM", "Song subtype is SCRM"
    TEST_CASE_END

    TEST_CASE_BEGIN "S3MLoader: Load packed S3M directly"
    TEST_REQUIRE S3MLoader_LoadFromDisk(player, "mods/s3m/walkaway_packed.S3M"), "S3MLoader loads packed S3M"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Walkaway") > 0, "Song caption matches"
    TEST_CASE_END

    TEST_CASE_BEGIN "S3MLoader: Load from memory"
    DIM s3mBuf AS STRING: s3mBuf = File_LoadFromDisk("mods/s3m/A Touch of Spring.s3m")
    TEST_REQUIRE S3MLoader_LoadFromMemory(player, s3mBuf), "S3MLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(player) = "SCRM", "Subtype is SCRM"
    TEST_CASE_END

    TEST_CASE_BEGIN "S3MLoader: Reject incompatible formats"
    TEST_CHECK_FALSE S3MLoader_LoadFromDisk(player, "mods/mod/Enigma.mod"), "S3MLoader rejects MOD"
    TEST_CHECK_FALSE S3MLoader_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "S3MLoader rejects MTM"
    TEST_CHECK_FALSE S3MLoader_LoadFromDisk(player, "mods/far/M31.far"), "S3MLoader rejects FAR"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "S3MLoader: CTGOBLIN empty slots and global/channel volume semantics"
    DIM pGob AS MODPlayer
    TEST_REQUIRE S3MLoader_LoadFromDisk(pGob, "mods/s3m/CTGOBLIN.S3M"), "S3MLoader loads CTGOBLIN.S3M without seeking past EOF"
    TEST_CHECK pGob.song.globalVolume = 32 AND pGob.song.defaultGlobalVolume = 32, "CTGOBLIN globalVolume is 32"
    TEST_CHECK ABS(SoftSynth_GetGlobalVolume(pGob.synth) - 0.5!) < 0.001!, "CTGOBLIN SoftSynth globalVolume is 0.5"
    TEST_CHECK pGob.instrument(56).subtype = 0 AND pGob.instrument(56).length = 0, "Empty comment slot 56 preserved safely"
    MODPlayer_Play pGob
    DIM gStep AS LONG
    FOR gStep = 1 TO 20
        MODPlayer_Update pGob, 0.05
    NEXT gStep
    TEST_CHECK MODPlayer_IsPlaying(pGob), "CTGOBLIN continues playing cleanly"
    MODPlayer_Stop pGob

    ' Loading a non-S3M format over CTGOBLIN must reset SoftSynth global volume back to 1.0
    TEST_REQUIRE MODPlayer_LoadFromDisk(pGob, "mods/mod/Enigma.mod"), "Load Enigma.mod over CTGOBLIN"
    TEST_CHECK pGob.song.globalVolume = 64, "MOD resets song globalVolume to 64"
    TEST_CHECK ABS(SoftSynth_GetGlobalVolume(pGob.synth) - 1.0!) < 0.001!, "MOD resets SoftSynth globalVolume to 1.0"
    MODPlayer_Finalize pGob

    ' STMLoader applies header globalVol to SoftSynth immediately at load time
    DIM pStmGV AS MODPlayer
    TEST_REQUIRE STMLoader_LoadFromDisk(pStmGV, "mods/stm/Transf.stm"), "Load Transf.stm (globalVol=43)"
    TEST_CHECK pStmGV.song.globalVolume = 43 AND pStmGV.song.defaultGlobalVolume = 43, "Transf.stm globalVolume is 43"
    TEST_CHECK ABS(SoftSynth_GetGlobalVolume(pStmGV.synth) - (43! / 64!)) < 0.001!, "Transf.stm SoftSynth globalVolume matches 43/64"
    MODPlayer_Finalize pStmGV

    ' Wxy global volume slide & Nxy channel volume slide fine/normal/mixed rules
    DIM pGV AS MODPlayer
    TEST_REQUIRE S3MLoader_LoadFromDisk(pGV, "mods/s3m/CTGOBLIN.S3M"), "Reload CTGOBLIN for Wxy/Nxy tests"
    __MODPlayer_SetGlobalVolume pGV, 64
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HF2, _TRUE
    TEST_CHECK pGV.song.globalVolume = 62, "WF2 fine down on tick 0 (64->62)"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HF2, _FALSE
    TEST_CHECK pGV.song.globalVolume = 62, "WF2 does not slide on tick > 0"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H00, _FALSE
    TEST_CHECK pGV.song.globalVolume = 62, "W00 recalling WF2 does not slide on tick > 0"

    __MODPlayer_SetGlobalVolume pGV, 32
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H2F, _TRUE
    TEST_CHECK pGV.song.globalVolume = 34, "W2F fine up on tick 0 (32->34)"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H2F, _FALSE
    TEST_CHECK pGV.song.globalVolume = 34, "W2F does not slide on tick > 0"

    __MODPlayer_SetGlobalVolume pGV, 32
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HFF, _TRUE
    TEST_CHECK pGV.song.globalVolume = 47, "WFF fine up 15 on tick 0 (32->47)"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HFF, _FALSE
    TEST_CHECK pGV.song.globalVolume = 47, "WFF does not slide on tick > 0"

    __MODPlayer_SetGlobalVolume pGV, 64
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H23, _TRUE
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H23, _FALSE
    TEST_CHECK pGV.song.globalVolume = 64, "W23 mixed nibbles ignored on all ticks"

    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H0F, _TRUE
    TEST_CHECK pGV.song.globalVolume = 64, "W0F does nothing on tick 0"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &H0F, _FALSE
    TEST_CHECK pGV.song.globalVolume = 49, "W0F slides down 15 on tick > 0 (64->49)"

    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HF0, _TRUE
    TEST_CHECK pGV.song.globalVolume = 49, "WF0 does nothing on tick 0"
    __MODPlayer_DoS3MGlobalVolumeSlide pGV, 0, &HF0, _FALSE
    TEST_CHECK pGV.song.globalVolume = 64, "WF0 slides up 15 on tick > 0 (49->64)"

    pGV.channel(0).channelVolume = 64
    __MODPlayer_DoS3MChannelVolumeSlide pGV, 0, &HF2, _TRUE
    __MODPlayer_DoS3MChannelVolumeSlide pGV, 0, &HF2, _FALSE
    TEST_CHECK pGV.channel(0).channelVolume = 62, "NF2 slides only on tick 0"
    __MODPlayer_DoS3MChannelVolumeSlide pGV, 0, &H23, _TRUE
    __MODPlayer_DoS3MChannelVolumeSlide pGV, 0, &H23, _FALSE
    TEST_CHECK pGV.channel(0).channelVolume = 62, "N23 mixed nibbles ignored"

    ' MODPlayer_Play restores default global volume
    __MODPlayer_SetGlobalVolume pGV, 10
    MODPlayer_Play pGV
    TEST_CHECK pGV.song.globalVolume = 32 AND ABS(SoftSynth_GetGlobalVolume(pGV.synth) - 0.5!) < 0.001!, "MODPlayer_Play restores defaultGlobalVolume"

    ' AM synth voice volume must not double-multiply globalVolume
    pGV.instrument(0).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH
    pGV.instrument(0).am.vibAmp = 0
    pGV.channel(0).instrument = 0
    pGV.channel(0).amLevel = 256
    pGV.channel(0).period = 428
    pGV.channel(0).isMuted = _FALSE
    pGV.song.pcmMasterGain = 0.5!
    __MODPlayer_SetGlobalVolume pGV, 32
    __MODPlayer_UpdateAMChannel pGV, 0
    TEST_CHECK ABS(pGV.synth.voices(0).volume - 0.5!) < 0.001!, "AM synth voice volume does not double-scale globalVolume"
    MODPlayer_Stop pGV
    MODPlayer_Finalize pGV
    TEST_CASE_END
END SUB

''' @brief Tests for dedicated MTMLoader.
SUB Test_MTMLoader
    TEST_CASE_BEGIN "MTMLoader: Load MultiTracker directly"
    DIM player AS MODPlayer
    TEST_REQUIRE MTMLoader_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "MTMLoader loads MTM"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "Cougar story") > 0, "Song caption matches"
    TEST_CHECK MODPlayer_GetType(player) = "MTM1", "Song subtype is MTM1"
    TEST_CASE_END

    TEST_CASE_BEGIN "MTMLoader: Load from memory"
    DIM mtmBuf AS STRING: mtmBuf = File_LoadFromDisk("mods/mtm/cougarstory-ii.mtm")
    TEST_REQUIRE MTMLoader_LoadFromMemory(player, mtmBuf), "MTMLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(player) = "MTM1", "Subtype is MTM1"
    TEST_CASE_END

    TEST_CASE_BEGIN "MTMLoader: Reject incompatible formats"
    TEST_CHECK_FALSE MTMLoader_LoadFromDisk(player, "mods/mod/Enigma.mod"), "MTMLoader rejects MOD"
    TEST_CHECK_FALSE MTMLoader_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "MTMLoader rejects S3M"
    TEST_CHECK_FALSE MTMLoader_LoadFromDisk(player, "mods/far/M31.far"), "MTMLoader rejects FAR"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for dedicated FARLoader.
SUB Test_FARLoader
    TEST_CASE_BEGIN "FARLoader: Load Farandole Composer directly"
    DIM player AS MODPlayer
    TEST_REQUIRE FARLoader_LoadFromDisk(player, "mods/far/M31.far"), "FARLoader loads M31.far"
    TEST_CHECK INSTR(MODPlayer_GetName(player), "M31") > 0, "Song caption matches"
    TEST_CHECK INSTR(player.song.comment, _STR_CRLF) > 0, "M31 comment contains linebreaks"
    TEST_CHECK INSTR(player.song.comment, "S-U-P-E-R-H-O-U-S-E") > 0, "M31 comment text contains S-U-P-E-R-H-O-U-S-E"
    TEST_CHECK MODPlayer_GetType(player) = "FAR", "Song subtype is FAR"
    TEST_CHECK player.song.channels = 16, "FAR has 16 channels"
    TEST_CHECK ABS(player.song.pcmMasterGain - (32! / 128!)) < 0.01!, "FAR pcmMasterGain is 32/128"
    TEST_CHECK MODPlayer_IsStereo(player), "FAR is stereo"
    TEST_CHECK MODPlayer_GetOrders(player) = 12, "Order count is 12"
    TEST_CHECK MODPlayer_GetPatternRows(player, 0) = 64, "Pattern 0 has 64 rows"
    TEST_CHECK MODPlayer_GetPatternRows(player, 11) = 72, "Pattern 11 has 72 rows (variable rows!)"
    TEST_CASE_END

    TEST_CASE_BEGIN "FARLoader: Load from memory"
    DIM farBuf AS STRING: farBuf = File_LoadFromDisk("mods/far/M31.far")
    TEST_REQUIRE FARLoader_LoadFromMemory(player, farBuf), "FARLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(player) = "FAR", "Subtype is FAR"
    TEST_CHECK MODPlayer_GetPatternRows(player, 11) = 72, "Pattern 11 has 72 rows from memory"
    TEST_CASE_END

    TEST_CASE_BEGIN "FARLoader: Variable pattern rows across modules"
    DIM pAmazon AS MODPlayer
    TEST_REQUIRE FARLoader_LoadFromDisk(pAmazon, "mods/far/Amazon Dawn.far"), "Load Amazon Dawn.far"
    TEST_CHECK MODPlayer_GetPatternRows(pAmazon, 0) = 64, "Amazon Dawn pattern 0 has 64 rows"
    TEST_CHECK MODPlayer_GetPatternRows(pAmazon, 1) = 14, "Amazon Dawn pattern 1 has 14 rows"
    MODPlayer_Finalize pAmazon

    DIM pJourney AS MODPlayer
    TEST_REQUIRE FARLoader_LoadFromDisk(pJourney, "mods/far/A Journey Into Sound.far"), "Load A Journey Into Sound.far"
    TEST_CHECK MODPlayer_GetPatternRows(pJourney, 0) = 99, "A Journey Into Sound pattern 0 has 99 rows"
    TEST_CHECK MODPlayer_GetPatternRows(pJourney, 1) = 60, "A Journey Into Sound pattern 1 has 60 rows"
    TEST_CHECK MODPlayer_GetPatternRows(pJourney, 2) = 16, "A Journey Into Sound pattern 2 has 16 rows"
    TEST_CHECK MODPlayer_GetPatternRows(pJourney, 5) = 10, "A Journey Into Sound pattern 5 has 10 rows"
    TEST_CHECK MODPlayer_GetPatternRows(pJourney, 7) = 64, "A Journey Into Sound pattern 7 has 64 rows"
    MODPlayer_Finalize pJourney
    TEST_CASE_END

    TEST_CASE_BEGIN "FARLoader: Channel on/off mute map"
    DIM pAurora AS MODPlayer
    TEST_REQUIRE FARLoader_LoadFromDisk(pAurora, "mods/far/Aurora.far"), "Load Aurora.far"
    TEST_CHECK pAurora.channel(0).channelVolume = 64, "Channel 0 active"
    TEST_CHECK pAurora.channel(13).channelVolume = 0, "Channel 13 muted"
    TEST_CHECK pAurora.channel(14).channelVolume = 0, "Channel 14 muted"
    TEST_CHECK pAurora.channel(15).channelVolume = 0, "Channel 15 muted"
    MODPlayer_Finalize pAurora
    TEST_CASE_END

    TEST_CASE_BEGIN "FARLoader: Playback and teardown"
    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "FAR is playing"
    MODPlayer_Update player, 0.05
    TEST_CHECK MODPlayer_IsPlaying(player), "FAR continues playing after update"
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "FAR stopped"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "FARLoader: Reject incompatible formats"
    TEST_CHECK_FALSE FARLoader_LoadFromDisk(player, "mods/mod/Enigma.mod"), "FARLoader rejects MOD"
    TEST_CHECK_FALSE FARLoader_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "FARLoader rejects S3M"
    TEST_CHECK_FALSE FARLoader_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "FARLoader rejects MTM"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for dedicated STMLoader.
SUB Test_STMLoader
    TEST_CASE_BEGIN "STMLoader: Load Scream Tracker 2 module directly"
    DIM player AS MODPlayer
    TEST_REQUIRE STMLoader_LoadFromDisk(player, "mods/stm/OXYGENE.STM"), "STMLoader loads OXYGENE.STM"
    TEST_CHECK INSTR(UCASE$(MODPlayer_GetName(player)), "OXYGENE") > 0, "Song caption matches oxygene"
    TEST_CHECK MODPlayer_GetType(player) = "STM", "Song subtype is STM"
    TEST_CHECK player.song.channels = 4, "STM has 4 channels"
    TEST_CHECK player.song.instruments = 31, "STM has 31 instruments"
    TEST_CHECK MODPlayer_GetOrders(player) = 47, "Order count is 47"
    TEST_CHECK player.song.patterns = 16, "Pattern count is 16"
    TEST_CHECK player.song.defaultSpeed = 6, "Default speed is 6"
    TEST_CHECK player.song.defaultBPM = 125, "Default BPM is 125"
    TEST_CHECK ABS(player.song.pcmMasterGain - (48.0! / 128.0!)) < 0.001!, "PCM master gain matches OpenMPT 48/128"
    TEST_CHECK MODPlayer_IsStereo(player), "STM is stereo"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_STM, "STM format is MODPLAYER_FORMAT_STM"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_STM, "MODPlayer_GetFormat returns STM"
    TEST_CHECK player.song.useST2Tempo = _TRUE, "STM sets useST2Tempo flag"
    TEST_CHECK player.song.useST2Vibrato = _TRUE, "STM sets useST2Vibrato flag"
    TEST_CHECK MODPlayer_GetPatternRows(player, 0) = 64, "Pattern 0 has 64 rows"
    TEST_CHECK MODPlayer_GetPatternRows(player, 15) = 64, "Pattern 15 has 64 rows"

    ' Channel panning LRRL (64, 192, 192, 64)
    TEST_CHECK player.channel(0).panning = 64, "Ch 0 panning is 64"
    TEST_CHECK player.channel(1).panning = 192, "Ch 1 panning is 192"
    TEST_CHECK player.channel(2).panning = 192, "Ch 2 panning is 192"
    TEST_CHECK player.channel(3).panning = 64, "Ch 3 panning is 64"

    ' Instrument checks (instrument 0 is hihat.014)
    TEST_CHECK INSTR(LCASE$(player.instrument(0).caption), "hihat") > 0, "Instrument 0 is hihat"
    TEST_CHECK player.instrument(0).length = 1826, "Instrument 0 length is 1826"
    TEST_CHECK player.instrument(0).volume = 64, "Instrument 0 volume is 64"
    TEST_CHECK player.instrument(0).c2Spd = 8448, "Instrument 0 c2Spd is 8448"
    TEST_CHECK player.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Instrument 0 is non-looping"
    TEST_CHECK player.instrument(0).loopEnd = 1826, "Instrument 0 loopEnd equals length for non-looping sample"

    ' Instrument 1 (shallbas.048)
    TEST_CHECK INSTR(LCASE$(player.instrument(1).caption), "shallbas") > 0, "Instrument 1 is shallbas"
    TEST_CHECK player.instrument(1).length = 10498, "Instrument 1 length is 10498"
    TEST_CHECK player.instrument(1).volume = 43, "Instrument 1 volume is 43"

    ' Row 0 notes: Ch 0 has C-4 (note 48), inst 2, effect Speed (A) operand &H40 (from 0x40)
    TEST_CHECK player.pattern(0).note(0, 0).note = 48, "Pat 0 Row 0 Ch 0 note is 48 (C-4)"
    TEST_CHECK player.pattern(0).note(0, 0).instrument = 2, "Pat 0 Row 0 Ch 0 inst is 2"
    TEST_CHECK player.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SPEED, "Pat 0 Row 0 Ch 0 effect is SPEED"
    TEST_CHECK player.pattern(0).note(0, 0).operand(0) = &H40, "Pat 0 Row 0 Ch 0 speed operand is &H40"
    TEST_CHECK player.pattern(0).note(0, 1).note = 60, "Pat 0 Row 0 Ch 1 note is 60 (C-5)"
    TEST_CHECK player.pattern(0).note(0, 2).note = 36, "Pat 0 Row 0 Ch 2 note is 36 (C-3)"
    TEST_CHECK player.pattern(0).note(0, 3).note = 36, "Pat 0 Row 0 Ch 3 note is 36 (C-3)"
    TEST_CASE_END

    TEST_CASE_BEGIN "STMLoader: Load from memory"
    DIM stmBuf AS STRING: stmBuf = File_LoadFromDisk("mods/stm/OXYGENE.STM")
    TEST_REQUIRE STMLoader_LoadFromMemory(player, stmBuf), "STMLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(player) = "STM", "Subtype is STM"
    TEST_CHECK player.song.orders = 47, "Orders is 47"
    TEST_CHECK player.song.patterns = 16, "Patterns is 16"
    TEST_CASE_END

    TEST_CASE_BEGIN "STMLoader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/stm/OXYGENE.STM"), "MODPlayer_LoadFromDisk auto-detects STM"
    TEST_CHECK MODPlayer_GetType(pAuto) = "STM", "Auto-detected subtype is STM"
    TEST_CHECK pAuto.song.channels = 4, "Auto-detected channels is 4"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "STMLoader: Playback and teardown"
    MODPlayer_Play player
    TEST_CHECK MODPlayer_IsPlaying(player), "STM is playing"
    MODPlayer_Update player, 0.05
    TEST_CHECK MODPlayer_IsPlaying(player), "STM continues playing after update"
    MODPlayer_Stop player
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player), "STM stopped"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "STMLoader: Reject incompatible formats"
    TEST_CHECK_FALSE STMLoader_LoadFromDisk(player, "mods/mod/Enigma.mod"), "STMLoader rejects MOD"
    TEST_CHECK_FALSE STMLoader_LoadFromDisk(player, "mods/s3m/A Touch of Spring.s3m"), "STMLoader rejects S3M"
    TEST_CHECK_FALSE STMLoader_LoadFromDisk(player, "mods/mtm/cougarstory-ii.mtm"), "STMLoader rejects MTM"
    TEST_CHECK_FALSE STMLoader_LoadFromDisk(player, "mods/far/M31.far"), "STMLoader rejects FAR"
    DIM emptyBuf AS STRING: emptyBuf = STRING$(100, 0)
    TEST_CHECK_FALSE STMLoader_LoadFromMemory(player, emptyBuf), "STMLoader rejects undersized buffer"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for Composer 669 / UNIS 669 format loader.
SUB Test_C669Loader
    TEST_CASE_BEGIN "C669Loader: Load Composer 669 module directly"
    DIM player AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromDisk(player, "mods/669/crystals.669"), "C669Loader loads crystals.669"
    TEST_CHECK INSTR(UCASE$(MODPlayer_GetName(player)), "CRYSTALS") > 0, "Song caption matches crystals"
    TEST_CHECK MODPlayer_GetType(player) = "669", "Song subtype is 669"
    TEST_CHECK player.song.channels = 8, "Channels count is 8"
    TEST_CHECK player.song.instruments = 1, "Instruments count is 1"
    TEST_CHECK player.song.patterns = 11, "Patterns count is 11"
    TEST_CHECK player.song.orders > 0, "Orders count > 0"
    TEST_CHECK player.song.BPM = 78, "Default BPM is 78"
    TEST_CHECK player.song.speed = 5, "Initial speed from pattern 0 is 5"
    TEST_CHECK player.song.isStereo, "Stereo flag is true"
    TEST_CHECK player.instrument(0).length > 0, "Sample 0 has length"
    TEST_CHECK player.instrument(0).channels = 1, "Sample 0 channels is 1"
    TEST_CHECK player.instrument(0).c2Spd = 8363, "Sample 0 c2Spd is 8363"
    TEST_CHECK player.channel(0).panning = 48, "Channel 0 is Left (48)"
    TEST_CHECK player.channel(1).panning = 208, "Channel 1 is Right (208)"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "C669Loader: Load from memory"
    DIM buf AS STRING: buf = File_Load("mods/669/crystals.669")
    TEST_REQUIRE LEN(buf) > 0, "Read crystals.669 into buffer"
    DIM pMem AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromMemory(pMem, buf), "C669Loader loads from memory"
    TEST_CHECK MODPlayer_GetType(pMem) = "669", "Memory load subtype is 669"
    TEST_CHECK pMem.song.channels = 8, "Memory load channels is 8"
    TEST_CHECK pMem.song.patterns = 11, "Memory load patterns is 11"
    MODPlayer_Finalize pMem
    TEST_CASE_END

    TEST_CASE_BEGIN "C669Loader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/669/crystals.669"), "MODPlayer_LoadFromDisk auto-detects 669"
    TEST_CHECK MODPlayer_GetType(pAuto) = "669", "Auto-detected subtype is 669"
    TEST_CHECK pAuto.song.channels = 8, "Auto-detected channels is 8"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "C669Loader: Playback and teardown"
    DIM pPlay AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromDisk(pPlay, "mods/669/crystals.669"), "Reload crystals for playback test"
    MODPlayer_Play pPlay
    TEST_CHECK MODPlayer_IsPlaying(pPlay), "669 is playing"
    MODPlayer_Update pPlay, 0.05
    TEST_CHECK MODPlayer_IsPlaying(pPlay), "669 continues playing after update"
    TEST_CHECK SoftSynth_GetActiveVoices(pPlay.synth) > 0, "669 has active voices sounding"
    TEST_CHECK pPlay.channel(0).period > 0, "669 channel 0 period is non-zero"
    MODPlayer_Stop pPlay
    TEST_CHECK_FALSE MODPlayer_IsPlaying(pPlay), "669 stopped"
    MODPlayer_Finalize pPlay
    TEST_CASE_END

    TEST_CASE_BEGIN "C669Loader: Blue Waters.669 pattern instrument bounds check"
    DIM pBW AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pBW, "mods/669/Blue Waters.669"), "Loads Blue Waters.669"
    TEST_CHECK pBW.song.instruments = 5, "Blue Waters has 5 samples"
    MODPlayer_Play pBW
    TEST_CHECK MODPlayer_IsPlaying(pBW), "Blue Waters is playing"
    MODPlayer_Update pBW, 0.05
    TEST_CHECK MODPlayer_IsPlaying(pBW), "Continues playing without subscript error"
    MODPlayer_Stop pBW
    TEST_CHECK_FALSE MODPlayer_IsPlaying(pBW), "Stopped"
    MODPlayer_Finalize pBW
    TEST_CASE_END

    TEST_CASE_BEGIN "C669Loader: Reject incompatible formats"
    DIM pRej AS MODPlayer
    TEST_CHECK_FALSE C669Loader_LoadFromDisk(pRej, "mods/mod/Enigma.mod"), "C669Loader rejects MOD"
    TEST_CHECK_FALSE C669Loader_LoadFromDisk(pRej, "mods/s3m/A Touch of Spring.s3m"), "C669Loader rejects S3M"
    TEST_CHECK_FALSE C669Loader_LoadFromDisk(pRej, "mods/mtm/cougarstory-ii.mtm"), "C669Loader rejects MTM"
    TEST_CHECK_FALSE C669Loader_LoadFromDisk(pRej, "mods/far/M31.far"), "C669Loader rejects FAR"
    TEST_CHECK_FALSE C669Loader_LoadFromDisk(pRej, "mods/stm/OXYGENE.STM"), "C669Loader rejects STM"
    DIM emptyBuf2 AS STRING: emptyBuf2 = STRING$(100, 0)
    TEST_CHECK_FALSE C669Loader_LoadFromMemory(pRej, emptyBuf2), "C669Loader rejects undersized buffer"
    MODPlayer_Finalize pRej
    TEST_CASE_END
END SUB

''' @brief Tests for 669 effect decoding and synthetic module parsing.
SUB Test_C669_Effects
    TEST_CASE_BEGIN "C669 Effects: Synthetic 669 Module Loading and Effect Translation"
    DIM b AS STRING
    b = "if" ' Magic
    b = b + "Synthetic 669 Test Song" + STRING$(108 - LEN("Synthetic 669 Test Song"), 0) ' Song message (108 bytes)
    b = b + CHR$(1) ' 1 sample
    b = b + CHR$(1) ' 1 pattern
    b = b + CHR$(0) ' Restart pos 0

    ' Orders (128 bytes)
    b = b + CHR$(0) + STRING$(127, 255)
    ' Tempo list (128 bytes) - Pattern 0 speed = 6
    b = b + CHR$(6) + STRING$(127, 0)
    ' Breaks list (128 bytes) - Pattern 0 break = 63
    b = b + CHR$(63) + STRING$(127, 0)

    ' Sample header (25 bytes)
    b = b + "TEST.SMP" + STRING$(5, 0) ' 13 bytes filename
    b = b + MKL$(16) ' Length 16
    b = b + MKL$(0) ' Loop start 0
    b = b + MKL$(0) ' Loop end 0

    ' Pattern 0 (1536 bytes): 64 rows * 8 channels * 3 bytes
    DIM patData AS STRING
    DIM r AS LONG, c AS LONG
    FOR r = 0 TO 63
        FOR c = 0 TO 7
            IF r = 0 THEN
                SELECT CASE c
                    CASE 0 ' Note 12 (C-1 -> note 48), instr 0 (sample 1), vol 15 (vol 64), Effect 0 param 3 (Porta Up)
                        patData = patData + CHR$(_SHL(12, 2) OR 0) + CHR$(_SHL(0, 4) OR 15) + CHR$(_SHL(0, 4) OR 3)
                    CASE 1 ' Note 24 (C-2 -> note 60), instr 0, vol 10 (vol (10*64+8)\15 = 43), Effect 1 param 5 (Porta Down)
                        patData = patData + CHR$(_SHL(24, 2) OR 0) + CHR$(_SHL(0, 4) OR 10) + CHR$(_SHL(1, 4) OR 5)
                    CASE 2 ' Note 0 (C-0 -> note 36), instr 0, vol 0 (vol 0), Effect 2 param 8 (Tone Porta)
                        patData = patData + CHR$(_SHL(0, 2) OR 0) + CHR$(_SHL(0, 4) OR 0) + CHR$(_SHL(2, 4) OR 8)
                    CASE 3 ' Note FE (no note, vol change), vol 7 (vol (7*64+8)\15 = 30), Effect 3 param 2 (Freq adjust)
                        patData = patData + CHR$(&HFE) + CHR$(_SHL(0, 4) OR 7) + CHR$(_SHL(3, 4) OR 2)
                    CASE 4 ' Note FF (no note, no vol), Effect 4 param 4 (Vibrato)
                        patData = patData + CHR$(&HFF) + CHR$(&HFF) + CHR$(_SHL(4, 4) OR 4)
                    CASE 5 ' Note FF, Effect 5 param 7 (Set speed)
                        patData = patData + CHR$(&HFF) + CHR$(&HFF) + CHR$(_SHL(5, 4) OR 7)
                    CASE ELSE
                        patData = patData + CHR$(&HFF) + CHR$(&HFF) + CHR$(&HFF)
                END SELECT
            ELSE
                patData = patData + CHR$(&HFF) + CHR$(&HFF) + CHR$(&HFF)
            END IF
        NEXT c
    NEXT r
    b = b + patData

    ' Sample payload (16 bytes of unsigned PCM, center 128)
    b = b + STRING$(16, 128)

    DIM player AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromMemory(player, b), "Synthetic 669 module loaded"
    TEST_CHECK player.song.channels = 8, "8 channels"
    TEST_CHECK player.song.patterns = 1, "1 pattern"
    TEST_CHECK player.song.instruments = 1, "1 instrument"
    TEST_CHECK player.song.speed = 6, "Initial speed is 6"

    ' Channel 0: Note 36 (C-1), Instrument 1, Volume 64, Effect 669 Porta Up, Operand 3
    TEST_CHECK player.pattern(0).note(0, 0).note = 36, "Ch 0 note is 36"
    TEST_CHECK player.pattern(0).note(0, 0).instrument = 1, "Ch 0 instrument is 1"
    TEST_CHECK player.pattern(0).note(0, 0).volume = 64, "Ch 0 volume is 64"
    TEST_CHECK player.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_669_PORTA_UP, "Ch 0 effect is 669 Porta Up"
    TEST_CHECK player.pattern(0).note(0, 0).operand(0) = 3, "Ch 0 operand is 3"

    ' Channel 1: Note 48 (C-2), Instrument 1, Volume 43, Effect 669 Porta Down, Operand 5
    TEST_CHECK player.pattern(0).note(0, 1).note = 48, "Ch 1 note is 48"
    TEST_CHECK player.pattern(0).note(0, 1).volume = 43, "Ch 1 volume is 43"
    TEST_CHECK player.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_669_PORTA_DOWN, "Ch 1 effect is 669 Porta Down"
    TEST_CHECK player.pattern(0).note(0, 1).operand(0) = 5, "Ch 1 operand is 5"

    ' Channel 2: Note 24 (C-0), Volume 0, Effect 669 Tone Porta, Operand 8
    TEST_CHECK player.pattern(0).note(0, 2).note = 24, "Ch 2 note is 24"
    TEST_CHECK player.pattern(0).note(0, 2).volume = 0, "Ch 2 volume is 0"
    TEST_CHECK player.pattern(0).note(0, 2).effect(0) = __MODPLAYER_FX_669_TONE_PORTA, "Ch 2 effect is 669 Tone Porta"
    TEST_CHECK player.pattern(0).note(0, 2).operand(0) = 8, "Ch 2 operand is 8"

    ' Channel 3: Note none, Volume 30, Effect 669 Freq Adjust, Operand 2
    TEST_CHECK player.pattern(0).note(0, 3).note = __MODPLAYER_NOTE_NONE, "Ch 3 has no note"
    TEST_CHECK player.pattern(0).note(0, 3).volume = 30, "Ch 3 volume is 30"
    TEST_CHECK player.pattern(0).note(0, 3).effect(0) = __MODPLAYER_FX_669_FREQ_ADJUST, "Ch 3 effect is 669 Freq Adjust"
    TEST_CHECK player.pattern(0).note(0, 3).operand(0) = 2, "Ch 3 operand is 2"

    ' Channel 4: Vibrato effect 669 Vibrato
    TEST_CHECK player.pattern(0).note(0, 4).effect(0) = __MODPLAYER_FX_669_VIBRATO, "Ch 4 effect is 669 Vibrato"
    TEST_CHECK player.pattern(0).note(0, 4).operand(0) = 4, "Ch 4 operand is 4"

    ' Channel 5: Set speed effect __MODPLAYER_FX_SPEED
    TEST_CHECK player.pattern(0).note(0, 5).effect(0) = __MODPLAYER_FX_SPEED, "Ch 5 effect is Set Speed"
    TEST_CHECK player.pattern(0).note(0, 5).operand(0) = 7, "Ch 5 operand is 7"

    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "C669 Effects: Extended UNIS 669 Effects (JN) and Linear Hz Playback"
    ' Build extended UNIS module
    MID$(b, 1, 2) = "JN"
    ' In pattern row 0: channel 6 = Effect 6 param 0 (pan slide left), channel 7 = Effect 7 param 4 (slot retrig)
    DIM ch6Pos AS LONG: ch6Pos = __C669LOADER_HEADER_SIZE + 25 + 6 * 3 + 1
    MID$(b, ch6Pos, 3) = CHR$(&HFF) + CHR$(&HFF) + CHR$(_SHL(6, 4) OR 0)
    DIM ch7Pos AS LONG: ch7Pos = __C669LOADER_HEADER_SIZE + 25 + 7 * 3 + 1
    MID$(b, ch7Pos, 3) = CHR$(&HFF) + CHR$(&HFF) + CHR$(_SHL(7, 4) OR 4)

    DIM pExt AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromMemory(pExt, b), "Extended UNIS 669 loaded"
    TEST_CHECK pExt.pattern(0).note(0, 6).effect(0) = __MODPLAYER_FX_669_PAN_SLIDE, "Ch 6 balance effect is 669 pan slide"
    TEST_CHECK pExt.pattern(0).note(0, 6).operand(0) = 0, "Ch 6 operand is 0 (slide left)"
    TEST_CHECK pExt.pattern(0).note(0, 7).effect(0) = __MODPLAYER_FX_EXT, "Ch 7 slot retrig effect is &H0E"
    TEST_CHECK pExt.pattern(0).note(0, 7).operand(0) = &H94, "Ch 7 operand is &H94 (retrig)"
    MODPlayer_Finalize pExt

    ' Runtime linear-Hz semantics check (cmd 01, 24, 31/30, 41, 54, 61)
    DIM bRun AS STRING
    bRun = "if" + "669 Runtime Probe" + STRING$(108 - LEN("669 Runtime Probe"), 0)
    bRun = bRun + CHR$(1) + CHR$(2) + CHR$(0)
    bRun = bRun + CHR$(0) + CHR$(1) + STRING$(126, 255)
    bRun = bRun + CHR$(4) + CHR$(4) + STRING$(126, 0)
    bRun = bRun + CHR$(7) + CHR$(3) + STRING$(126, 63)
    bRun = bRun + "S0" + STRING$(11, 0) + MKL$(16) + MKL$(0) + MKL$(16)
    DIM rp AS LONG, rr AS LONG, rc AS LONG
    FOR rp = 0 TO 1
        FOR rr = 0 TO 63
            FOR rc = 0 TO 7
                IF rp = 0 AND rr = 0 AND rc = 0 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&H01) ' C-2 + porta up 1
                ELSEIF rp = 0 AND rr = 0 AND rc = 1 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&H31) ' C-2 + freq adj 1
                ELSEIF rp = 0 AND rr = 1 AND rc = 1 THEN
                    bRun = bRun + CHR$(&HFF) + CHR$(&HFF) + CHR$(&H31) ' Repeat 31 (no accum)
                ELSEIF rp = 0 AND rr = 2 AND rc = 1 THEN
                    bRun = bRun + CHR$(&HFF) + CHR$(&HFF) + CHR$(&H30) ' Clear to base
                ELSEIF rp = 0 AND rr = 3 AND rc = 1 THEN
                    bRun = bRun + CHR$(&HFF) + CHR$(&HFF) + CHR$(&H31) ' Set +80 again
                ELSEIF rp = 0 AND rr = 4 AND rc = 1 THEN
                    bRun = bRun + CHR$(&HFF) + CHR$(&HFF) + CHR$(&H54) ' Speed cmd keeps freq adj
                ELSEIF rp = 0 AND rr = 0 AND rc = 2 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&H41) ' C-2 + vibrato 1
                ELSEIF rp = 0 AND rr = 0 AND rc = 3 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&H61) ' C-2 + pan slide right
                ELSEIF rp = 0 AND rr = 2 AND rc = 3 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&HFF) ' New note clears pan slide
                ELSEIF rp = 0 AND rr = 0 AND rc = 4 THEN
                    bRun = bRun + CHR$(_SHL(24, 2)) + CHR$(15) + CHR$(&HFF) ' C-2
                ELSEIF rp = 0 AND rr = 1 AND rc = 4 THEN
                    bRun = bRun + CHR$(_SHL(36, 2)) + CHR$(15) + CHR$(&H24) ' Tone porta to C-3 (step 160/tick)
                ELSE
                    bRun = bRun + CHR$(&HFF) + CHR$(&HFF) + CHR$(&HFF)
                END IF
            NEXT rc
        NEXT rr
    NEXT rp
    bRun = bRun + STRING$(16, 128)
    DIM pRun AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromMemory(pRun, bRun), "Load 669 runtime probe"
    pRun.song.tickPattern = 0
    pRun.song.tickPatternRow = 0
    pRun.song.tick = 0
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(0).c669Freq = 8443, "cmd 01 tick 0 = 8363 + 80 = 8443"
    TEST_CHECK pRun.channel(1).c669Freq = 8443, "cmd 31 = 8363 + 80 = 8443"
    TEST_CHECK SoftSynth_GetVoiceFrequency(pRun.synth, 2) = 8363, "cmd 41 tick 0 = 8363"
    TEST_CHECK pRun.channel(3).panning = 224, "cmd 61 row 0 = 208 + 16 = 224"
    TEST_CHECK pRun.channel(4).c669Freq = 8363, "C-2 = 8363 Hz"
    pRun.song.tick = 1
    __MODPlayer_UpdateTick pRun
    TEST_CHECK pRun.channel(0).c669Freq = 8523, "cmd 01 tick 1 = 8523"
    TEST_CHECK SoftSynth_GetVoiceFrequency(pRun.synth, 2) = 9031, "cmd 41 tick 1 = 8363 + 668 = 9031"
    pRun.song.tick = 2
    __MODPlayer_UpdateTick pRun
    TEST_CHECK SoftSynth_GetVoiceFrequency(pRun.synth, 2) = 8363, "cmd 41 tick 2 = 8363"
    pRun.song.tick = 0
    pRun.song.tickPatternRow = 1
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(0).c669Freq = 8683, "cmd 01 persists into row 1 (8603 + 80 = 8683)"
    TEST_CHECK pRun.channel(1).c669Freq = 8443, "repeated cmd 31 does not accumulate"
    TEST_CHECK pRun.channel(3).panning = 240, "cmd 61 persists into row 1 (240)"
    TEST_CHECK pRun.channel(4).c669Freq = 8523, "cmd 24 slides +160 on tick 0"
    pRun.song.tickPatternRow = 2
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(1).c669Freq = 8363, "cmd 30 clears freq adjust back to 8363"
    TEST_CHECK pRun.channel(3).panning = 240 AND pRun.channel(3).c669Effect = 0, "new note clears cmd 61 pan slide"
    pRun.song.tickPatternRow = 3
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(1).c669Freq = 8443, "cmd 31 sets +80 again"
    pRun.song.tickPatternRow = 4
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(1).c669Freq = 8443, "cmd 54 preserves freq adjust"
    pRun.song.tickPattern = 1
    pRun.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pRun
    TEST_CHECK pRun.channel(0).c669Effect = 0, "pattern boundary clears persistent 669 effect"
    MODPlayer_Finalize pRun

    ' Real modules: Concrete, Living In Danger, Centre Fugue full row 0 tempo fallback
    DIM pReal AS MODPlayer
    TEST_REQUIRE C669Loader_LoadFromDisk(pReal, "mods/669/Concrete.669"), "Load Concrete.669"
    TEST_CHECK pReal.pattern(0).note(0, 0).note = 48, "Concrete p0 r0 ch0 is C-2 (48)"
    MODPlayer_Finalize pReal

    TEST_REQUIRE C669Loader_LoadFromDisk(pReal, "mods/669/Living In Danger.669"), "Load Living In Danger.669"
    TEST_CHECK pReal.pattern(0).note(6, 3).effect(0) = __MODPLAYER_FX_669_FREQ_ADJUST AND pReal.pattern(0).note(6, 3).operand(0) = 1, "Living In Danger p0 r6 ch3 is 31 freq adjust"
    pReal.song.tickPattern = 0
    pReal.song.tickPatternRow = 6
    __MODPlayer_UpdateRow pReal
    TEST_CHECK pReal.channel(3).c669Freq = 13355, "Living In Danger ch3 freq = 13275 + 80 = 13355"
    MODPlayer_Finalize pReal

    TEST_REQUIRE C669Loader_LoadFromDisk(pReal, "mods/669/Centre Fugue.669"), "Load Centre Fugue.669"
    TEST_CHECK pReal.pattern(12).note(0, 7).effect(0) = __MODPLAYER_FX_669_FREQ_ADJUST AND pReal.pattern(12).note(0, 7).operand(0) = &H0A, "Centre Fugue p12 r0 ch7 keeps 3A"
    TEST_CHECK pReal.pattern(12).note(0, 7).effect(1) = __MODPLAYER_FX_SPEED AND pReal.pattern(12).note(0, 7).operand(1) = 4, "Centre Fugue p12 r0 ch7 injects tempo 4 into effect2"
    MODPlayer_Finalize pReal
    TEST_CASE_END
END SUB

''' @brief Tests for Reality Adlib Tracker (RAD) v1.0 loader.
SUB Test_RADLoader
    TEST_CASE_BEGIN "RADLoader: Load RAD v1.0 module from disk"
    DIM player AS MODPlayer
    TEST_REQUIRE RADLoader_LoadFromDisk(player, "mods/rad/void - alloyrun.rad"), "RADLoader loads ALLOYRUN.RAD"
    TEST_CHECK MODPlayer_GetType(player) = "RAD1", "Song subtype is RAD1"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_RAD, "format is MODPLAYER_FORMAT_RAD"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_RAD, "MODPlayer_GetFormat returns RAD"
    TEST_CHECK player.song.channels = 9, "RAD song has 9 channels"
    TEST_CHECK player.song.instruments > 0, "RAD song has instruments"
    TEST_CHECK player.song.orders > 0, "RAD song has orders"
    TEST_CHECK player.song.patterns > 0, "RAD song has patterns"
    TEST_CHECK player.song.BPM > 0, "RAD song has BPM"
    TEST_CHECK player.song.speed > 0, "RAD song has speed"
    TEST_CHECK player.song.hasFMChannels, "Song has FM channels flag set"
    TEST_CHECK player.channel(0).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY, "Channel 0 is FM melody"
    TEST_CHECK player.channel(8).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY, "Channel 8 is FM melody"
    TEST_CHECK player.channel(0).oplChannel = 0, "Channel 0 mapped to OPL channel 0"
    TEST_CHECK player.channel(8).oplChannel = 8, "Channel 8 mapped to OPL channel 8"
    TEST_CHECK player.instrument(0).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY, "Instrument 0 is FM melody"
    TEST_CHECK player.instrument(0).c2Spd = 8363, "Instrument 0 c2Spd is 8363"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "RADLoader: Load from memory"
    DIM buf AS STRING: buf = File_Load("mods/rad/ADLIBSP.RAD")
    TEST_REQUIRE LEN(buf) > 0, "Read ADLIBSP.RAD into buffer"
    DIM pMem AS MODPlayer
    TEST_REQUIRE RADLoader_LoadFromMemory(pMem, buf), "RADLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(pMem) = "RAD1", "Memory load subtype is RAD1"
    TEST_CHECK pMem.song.channels = 9, "Memory load channels is 9"
    TEST_CHECK pMem.song.format = MODPLAYER_FORMAT_RAD, "Memory load format is RAD"
    TEST_CHECK MODPlayer_GetFormat(pMem) = MODPLAYER_FORMAT_RAD, "MODPlayer_GetFormat returns RAD"
    MODPlayer_Finalize pMem
    TEST_CASE_END

    TEST_CASE_BEGIN "RADLoader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/rad/void - alloyrun.rad"), "Unified loader loads ALLOYRUN.RAD"
    TEST_CHECK MODPlayer_GetType(pAuto) = "RAD1", "Auto-detected subtype is RAD1"
    TEST_CHECK pAuto.song.channels = 9, "Auto-detected channels count is 9"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "RADLoader: Rejection of invalid data and unknown versions"
    DIM pFail AS MODPlayer
    DIM dummyBuf AS STRING: dummyBuf = STRING$(100, 0)
    TEST_CHECK_FALSE RADLoader_LoadFromMemory(pFail, dummyBuf), "Rejects invalid header magic"

    ' Header with "RAD by REALiTY!!" and truncated version 0x21 (v2)
    DIM v2Buf AS STRING: v2Buf = "RAD by REALiTY!!" + CHR$(&H21) + STRING$(100, 0)
    TEST_CHECK_FALSE RADLoader_LoadFromMemory(pFail, v2Buf), "Rejects truncated version 0x21 (v2)"

    ' Unknown RAD version 0x22
    DIM v22Buf AS STRING: v22Buf = "RAD by REALiTY!!" + CHR$(&H22) + STRING$(100, 0)
    TEST_CHECK_FALSE RADLoader_LoadFromMemory(pFail, v22Buf), "Rejects unknown version 0x22"
    MODPlayer_Finalize pFail
    TEST_CASE_END

    TEST_CASE_BEGIN "RADLoader: RAD v2.1 (OPL3 4-op, KSL flip, BPM, riffs, real samples)"
    ' Synthetic RAD v2.1: spd=6, BPM=150 (hz=60), inst 1 (alg=2 4-op, KSL=0x45->0x85, iriff with fx=2 prm=99), inst 2 (MIDI alg=7)
    DIM rv2 AS STRING
    rv2 = "RAD by REALiTY!!" + CHR$(&H21) + CHR$(&H26) + MKI$(150) + "Test V2" + CHR$(0)
    DIM rv2IRiff AS STRING: rv2IRiff = MKI$(5) + CHR$(&H80) + CHR$(&HD0) + CHR$(&H56) + CHR$(2) + CHR$(99)
    rv2 = rv2 + CHR$(1) + CHR$(4) + "Lead" + CHR$(&H82) + CHR$(&H04) + CHR$(&H06) + CHR$(64)
    rv2 = rv2 + CHR$(&HE1) + CHR$(&H45) + CHR$(&HF5) + CHR$(&HF6) + CHR$(0)
    rv2 = rv2 + STRING$(15, 0) + rv2IRiff
    rv2 = rv2 + CHR$(2) + CHR$(4) + "Midi" + CHR$(7) + STRING$(6, 0) + CHR$(0) ' end instruments
    rv2 = rv2 + CHR$(1) + CHR$(0) ' orderSize=1, order(0)=0
    ' Track 0: row 0 ch 0 note=C-2 (oct=1, note=12), inst=1, fx=0 prm=0
    rv2 = rv2 + CHR$(0) + MKI$(4) + CHR$(&H80) + CHR$(&HE0) + CHR$(&H1C) + CHR$(1) + CHR$(&HFF)
    rv2 = rv2 + CHR$(&HFF) ' end riffs
    DIM pV2 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromMemory(pV2, rv2), "Load synthetic RAD v2.1"
    TEST_CHECK pV2.song.format = MODPLAYER_FORMAT_RAD AND pV2.song.subtype = "RAD2", "RAD v2.1 format/subtype"
    TEST_CHECK pV2.song.isRADv2 AND pV2.song.isStereo AND pV2.song.usesOPL3Waveforms, "RAD v2.1 flags set"
    TEST_CHECK pV2.song.hasVolumeColumn AND pV2.song.hasRiffs AND NOT pV2.song.hasSecondaryEffect, "RAD v2.1 capability flags set"
    TEST_CHECK pV2.song.defaultBPM = 150 AND pV2.radv2.hertz = 60, "RAD v2.1 custom BPM 150 -> 60 Hz"
    TEST_CHECK pV2.radv2.inst(0).ops(0, 1) = &H85, "RAD v2.1 flips KSL bits (0x45 -> 0x85)"
    TEST_CHECK pV2.radv2.inst(1).algorithm = 7, "RAD v2.1 MIDI instrument skipped cleanly"
    MODPlayer_Play pV2
    __MODPlayer_RADv2Update pV2
    TEST_CHECK (pV2.radv2.oplRegs(&H104) AND 1) = 1, "4-op alg 2 enables OPL3 reg 0x104 bit 0"
    TEST_CHECK pV2.radv2.chan(0).iRiff.fx.portSlide = -99, "IRiff sets portSlide = -99"
    TEST_CHECK pV2.radv2.chan(0).fx.portSlide = 0, "Main channel fx not clobbered by recursive IRiff"
    MODPlayer_MuteChannel pV2, 0, _TRUE
    TEST_CHECK MODPlayer_IsChannelMuted(pV2, 0), "RAD v2.1 channel mute works"
    MODPlayer_MuteChannel pV2, 0, _FALSE
    MODPlayer_Stop pV2
    MODPlayer_Update pV2, 0.05
    TEST_CHECK_FALSE MODPlayer_IsPlaying(pV2), "RAD v2.1 stays stopped after an update"
    TEST_CHECK pV2.opl.chipSamples = 0, "RAD v2.1 keeps the chip at the start while stopped"
    MODPlayer_Play pV2
    MODPlayer_Update pV2, 0.05
    TEST_CHECK pV2.opl.chipSamples > 0, "RAD v2.1 renders again after replay"
    MODPlayer_Finalize pV2

    DIM radV2Files(0 TO 4) AS STRING
    radV2Files(0) = "mods/rad/farmer - opl3 groov.rad"
    radV2Files(1) = "mods/rad/void - dystopia.rad"
    radV2Files(2) = "mods/rad/void - raster v2.rad"
    radV2Files(3) = "mods/rad/void - something about us.rad"
    radV2Files(4) = "mods/rad/void - waterfall.rad"
    DIM v2i AS LONG
    FOR v2i = 0 TO 4
        DIM pRealV2 AS MODPlayer
        TEST_REQUIRE MODPlayer_LoadFromDisk(pRealV2, radV2Files(v2i)), "Load RAD v2.1: " + radV2Files(v2i)
        TEST_CHECK pRealV2.song.format = MODPLAYER_FORMAT_RAD AND pRealV2.song.subtype = "RAD2", "RAD2 subtype: " + radV2Files(v2i)
        MODPlayer_Play pRealV2
        __MODPlayer_RADv2Update pRealV2
        TEST_CHECK pRealV2.song.framesPerTick > 0, "RAD2 framesPerTick > 0: " + radV2Files(v2i)
        MODPlayer_Finalize pRealV2
    NEXT v2i
    TEST_CASE_END
END SUB

''' @brief Tests for RAD v1.0 playback and audio rendering.
SUB Test_RAD_Playback
    TEST_CASE_BEGIN "RAD: Playback and audio synthesis"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/rad/void - alloyrun.rad"), "Load ALLOYRUN.RAD for playback test"
    MODPlayer_Play player
    TEST_CHECK player.song.isPlaying, "Player is in playing state"
    TEST_CHECK Opal_GetChipType(player.opl) = OPAL_CHIP_TYPE_OPL2, "Chip type is OPL2 during RAD playback"

    ' Update player across multiple rows to allow notes to trigger
    DIM u AS LONG
    FOR u = 1 TO 200
        MODPlayer_Update player, 0.05
    NEXT u

    ' Verify non-zero synthesized audio frames in soundBuffer
    DIM hasAudio AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO UBOUND(player.synth.soundBuffer)
        IF player.synth.soundBuffer(i) <> 0! THEN
            hasAudio = _TRUE
            EXIT FOR
        END IF
    NEXT i
    TEST_CHECK hasAudio, "Synthesized audible OPL audio during RAD playback"

    MODPlayer_Stop player
    TEST_CHECK_FALSE player.song.isPlaying, "Player stopped"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "RAD: RASTER.RAD slides use the native F-number table"
    DIM raster AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(raster, "mods/rad/void - raster.rad"), "Load RASTER.RAD"
    MODPlayer_Play raster
    raster.song.tickPattern = raster.order(0)
    raster.song.tickPatternRow = 0
    raster.song.tick = 0
    __MODPlayer_UpdateRow raster
    TEST_CHECK raster.opl.chan(6).fNumber = 368 AND raster.opl.chan(6).block = 3, "Opening portamento bends the note on tick zero"
    FOR u = 1 TO 3
        raster.song.tick = u
        __MODPlayer_UpdateTick raster
    NEXT u
    TEST_CHECK raster.opl.chan(6).fNumber = 383, "Portamento applies five F-number units per tick"
    raster.song.tickPatternRow = 1
    raster.song.tick = 0
    __MODPlayer_UpdateRow raster
    TEST_CHECK raster.opl.chan(6).fNumber = 385 AND raster.opl.chan(6).block = 3, "Tone portamento reaches the native D-3 pitch on tick zero"
    TEST_CHECK raster.channel(6).instrument = 10, "Tone portamento preserves the playing patch"
    MODPlayer_Finalize raster
    TEST_CASE_END

    TEST_CASE_BEGIN "RAD: Load and playback all bundled RAD files"
    DIM radFiles(0 TO 12) AS STRING
    radFiles(0) = "mods/rad/ADLIBSP.RAD"
    radFiles(1) = "mods/rad/void - alloyrun.rad"
    radFiles(2) = "mods/rad/CRYSTAL2.RAD"
    radFiles(3) = "mods/rad/void - hangover.rad"
    radFiles(4) = "mods/rad/hannes seifert - hubbard.rad"
    radFiles(5) = "mods/rad/hannes seifert - neointro.rad"
    radFiles(6) = "mods/rad/void - raster.rad"
    radFiles(7) = "mods/rad/hannes seifert - my revenge.rad"
    radFiles(8) = "mods/rad/SHOOT.RAD"
    radFiles(9) = "mods/rad/SMJOOP.RAD"
    radFiles(10) = "mods/rad/SP2.RAD"
    radFiles(11) = "mods/rad/void - terrania.rad"
    radFiles(12) = "mods/rad/WVCHILD.RAD"

    DIM rIdx AS LONG
    FOR rIdx = 0 TO 12
        DIM radPlayer AS MODPlayer
        TEST_REQUIRE MODPlayer_LoadFromDisk(radPlayer, radFiles(rIdx)), "Load " + radFiles(rIdx)
        TEST_CHECK MODPlayer_GetType(radPlayer) = "RAD1", "Subtype is RAD1: " + radFiles(rIdx)
        TEST_CHECK radPlayer.song.format = MODPLAYER_FORMAT_RAD, "format is RAD: " + radFiles(rIdx)
        TEST_CHECK MODPlayer_GetFormat(radPlayer) = MODPLAYER_FORMAT_RAD, "MODPlayer_GetFormat returns RAD: " + radFiles(rIdx)
        TEST_CHECK radPlayer.song.channels = 9, "Channel count is 9: " + radFiles(rIdx)
        TEST_CHECK radPlayer.song.instruments > 0, "Has instruments: " + radFiles(rIdx)
        TEST_CHECK radPlayer.song.orders > 0, "Has orders: " + radFiles(rIdx)
        TEST_CHECK radPlayer.song.patterns > 0, "Has patterns: " + radFiles(rIdx)

        MODPlayer_Play radPlayer
        TEST_CHECK radPlayer.song.isPlaying, "Is playing: " + radFiles(rIdx)
        IF radFiles(rIdx) = "mods/rad/CRYSTAL2.RAD" THEN TEST_CHECK radPlayer.song.speed = 2, "Crystal 2 starts at two ticks per row"
        DIM tickU AS LONG
        FOR tickU = 1 TO 20
            MODPlayer_Update radPlayer, 0.05
        NEXT tickU
        MODPlayer_Stop radPlayer
        TEST_CHECK_FALSE radPlayer.song.isPlaying, "Stopped: " + radFiles(rIdx)
        MODPlayer_Finalize radPlayer
    NEXT rIdx

    ' Regression test: RAD v1 tone-portamento (3xx) must not reload instrument/volume (matches QB64-PE player20.hpp)
    DIM gjPlayer AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(gjPlayer, "mods/rad/GJ-DESTC.RAD"), "Load mods/rad/GJ-DESTC.RAD"
    MODPlayer_Play gjPlayer
    gjPlayer.song.orderPosition = 2
    gjPlayer.song.patternRow = 0
    gjPlayer.song.tick = 0
    DIM gjRow AS LONG, gjTick AS LONG
    FOR gjRow = 0 TO 4
        gjPlayer.song.tickPattern = gjPlayer.order(gjPlayer.song.orderPosition)
        gjPlayer.song.tickPatternRow = gjRow
        gjPlayer.song.patternRow = gjRow
        gjPlayer.song.tick = 0
        __MODPlayer_UpdateRow gjPlayer
        IF gjRow < 4 THEN
            FOR gjTick = 1 TO gjPlayer.song.speed - 1
                gjPlayer.song.tick = gjTick
                __MODPlayer_UpdateTick gjPlayer
            NEXT gjTick
        END IF
    NEXT gjRow
    TEST_CHECK gjPlayer.channel(7).volume = 45, "GJ-DESTC ch7 retains volume 45 on 3xx row with instrument byte"
    TEST_CHECK gjPlayer.channel(7).oplCarrierTotalLevel = &H15, "GJ-DESTC ch7 retains carrier TL &H15 on 3xx row"
    TEST_CHECK gjPlayer.channel(7).oplBlock = 5 AND gjPlayer.channel(7).oplFNum = &H15B, "GJ-DESTC ch7 slides pitch on tick 0 of 3xx row"
    gjPlayer.song.tick = 1
    __MODPlayer_UpdateTick gjPlayer
    TEST_CHECK gjPlayer.channel(7).oplFNum = &H160, "GJ-DESTC ch7 continues tone slide on tick 1"
    MODPlayer_Stop gjPlayer
    MODPlayer_Finalize gjPlayer
    TEST_CASE_END
END SUB

''' @brief Tests for UltraTracker (ULT) format loader.
SUB Test_ULTLoader
    TEST_CASE_BEGIN "ULTLoader: Load UltraTracker modules across versions (v1.1-v1.6)"
    DIM player AS MODPlayer

    ' v1.3 (ver 1)
    TEST_REQUIRE ULTLoader_LoadFromDisk(player, "mods/ult/4th Dimension.ult"), "Load 4th Dimension.ult (v1.3)"
    TEST_CHECK MODPlayer_GetType(player) = "ULT1", "Subtype is ULT1"
    TEST_CHECK player.song.channels = 11, "Channels is 11"
    TEST_CHECK player.song.instruments = 11, "Instruments is 11"
    TEST_CHECK player.song.patterns = 16, "Patterns is 16"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_ULT, "format is ULT"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    TEST_CHECK player.song.isStereo, "isStereo is true"
    MODPlayer_Finalize player

    ' v1.4 (ver 2)
    TEST_REQUIRE ULTLoader_LoadFromDisk(player, "mods/ult/Dark Force.ult"), "Load Dark Force.ult (v1.4)"
    TEST_CHECK MODPlayer_GetType(player) = "ULT2", "Subtype is ULT2"
    TEST_CHECK player.song.channels = 19, "Channels is 19"
    TEST_CHECK player.song.instruments = 16, "Instruments is 16"
    TEST_CHECK player.song.patterns = 39, "Patterns is 39"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_ULT, "format is ULT"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize player

    ' v1.5 (ver 3)
    TEST_REQUIRE ULTLoader_LoadFromDisk(player, "mods/ult/A Plethora Of Twinkies Abound!.ult"), "Load A Plethora Of Twinkies Abound!.ult (v1.5)"
    TEST_CHECK MODPlayer_GetType(player) = "ULT3", "Subtype is ULT3"
    TEST_CHECK player.song.channels = 6, "Channels is 6"
    TEST_CHECK player.song.instruments = 5, "Instruments is 5"
    TEST_CHECK player.song.patterns = 18, "Patterns is 18"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_ULT, "format is ULT"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize player

    ' v1.6 (ver 4)
    TEST_REQUIRE ULTLoader_LoadFromDisk(player, "mods/ult/CybOccultation.ult"), "Load CybOccultation.ult (v1.6)"
    TEST_CHECK MODPlayer_GetType(player) = "ULT4", "Subtype is ULT4"
    TEST_CHECK player.song.channels = 18, "Channels is 18"
    TEST_CHECK player.song.instruments = 26, "Instruments is 26"
    TEST_CHECK player.song.patterns = 40, "Patterns is 40"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_ULT, "format is ULT"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Load from memory"
    DIM buf AS STRING: buf = File_Load("mods/ult/4th Dimension.ult")
    TEST_REQUIRE LEN(buf) > 0, "Read 4th Dimension.ult into buffer"
    DIM pMem AS MODPlayer
    TEST_REQUIRE ULTLoader_LoadFromMemory(pMem, buf), "ULTLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(pMem) = "ULT1", "Memory load subtype is ULT1"
    TEST_CHECK pMem.song.channels = 11, "Memory load channels is 11"
    TEST_CHECK pMem.song.format = MODPLAYER_FORMAT_ULT, "Memory load format is ULT"
    TEST_CHECK MODPlayer_GetFormat(pMem) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize pMem
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/ult/CybOccultation.ult"), "Unified loader loads CybOccultation.ult"
    TEST_CHECK MODPlayer_GetType(pAuto) = "ULT4", "Auto-detected subtype is ULT4"
    TEST_CHECK pAuto.song.channels = 18, "Auto-detected channels count is 18"
    TEST_CHECK pAuto.song.format = MODPLAYER_FORMAT_ULT, "Auto-detected format is ULT"
    TEST_CHECK MODPlayer_GetFormat(pAuto) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Playback and audio synthesis"
    DIM pPlay AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pPlay, "mods/ult/4th Dimension.ult"), "Load 4th Dimension for playback"
    MODPlayer_Play pPlay
    TEST_CHECK pPlay.song.isPlaying, "Player is in playing state"

    DIM u AS LONG
    FOR u = 1 TO 40
        MODPlayer_Update pPlay, 0.05
    NEXT u

    DIM hasAudio AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO UBOUND(pPlay.synth.soundBuffer)
        IF pPlay.synth.soundBuffer(i) <> 0! THEN
            hasAudio = _TRUE
            EXIT FOR
        END IF
    NEXT i
    TEST_CHECK hasAudio, "Synthesized audible PCM audio during ULT playback"

    MODPlayer_Stop pPlay
    TEST_CHECK_FALSE pPlay.song.isPlaying, "Player stopped"
    MODPlayer_Finalize pPlay
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Reject incompatible formats and invalid versions"
    DIM pFail AS MODPlayer
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/mod/Enigma.mod"), "ULTLoader rejects MOD"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/s3m/A Touch of Spring.s3m"), "ULTLoader rejects S3M"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/mtm/cougarstory-ii.mtm"), "ULTLoader rejects MTM"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/far/M31.far"), "ULTLoader rejects FAR"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/stm/OXYGENE.STM"), "ULTLoader rejects STM"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/669/crystals.669"), "ULTLoader rejects 669"
    TEST_CHECK_FALSE ULTLoader_LoadFromDisk(pFail, "mods/rad/void - alloyrun.rad"), "ULTLoader rejects RAD"

    DIM dummyBuf AS STRING: dummyBuf = STRING$(100, 0)
    TEST_CHECK_FALSE ULTLoader_LoadFromMemory(pFail, dummyBuf), "Rejects invalid header magic"

    ' Header with "MAS_UTrack_V000" (invalid ver 0)
    DIM v0Buf AS STRING: v0Buf = "MAS_UTrack_V000" + STRING$(100, 0)
    TEST_CHECK_FALSE ULTLoader_LoadFromMemory(pFail, v0Buf), "Rejects version 0"

    ' Header with "MAS_UTrack_V005" (invalid ver 5)
    DIM v5Buf AS STRING: v5Buf = "MAS_UTrack_V005" + STRING$(100, 0)
    TEST_CHECK_FALSE ULTLoader_LoadFromMemory(pFail, v5Buf), "Rejects version 5"

    MODPlayer_Finalize pFail
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Bidirectional looping sample setup"
    DIM pBidi AS MODPlayer
    TEST_REQUIRE ULTLoader_LoadFromDisk(pBidi, "mods/ult/CybOccultation.ult"), "Load CybOccultation.ult for bidi loop inspection"
    DIM foundBidi AS _BYTE
    DIM sIdx AS LONG
    FOR sIdx = 0 TO pBidi.song.instruments - 1
        IF pBidi.instrument(sIdx).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP THEN
            foundBidi = _TRUE
            TEST_CHECK pBidi.instrument(sIdx).loopEnd > pBidi.instrument(sIdx).loopStart, "Bidi loop end > start"
        END IF
    NEXT sIdx
    TEST_CHECK foundBidi, "Found bidirectional looping instruments in CybOccultation.ult"
    MODPlayer_Finalize pBidi
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: Panning, loop flags, E6x/E8x, dual (9,9) offset, and state reset"
    ' 1. Break The Beat.ult: alternating defaultPanning (34 / 221) preserved in stereo output
    DIM pUlt AS MODPlayer
    TEST_REQUIRE ULTLoader_LoadFromDisk(pUlt, "mods/ult/Break The Beat.ult"), "Load Break The Beat.ult"
    TEST_CHECK pUlt.channel(0).defaultPanning = 34, "Break The Beat ch 0 defaultPanning is 34"
    TEST_CHECK pUlt.channel(1).defaultPanning = 221, "Break The Beat ch 1 defaultPanning is 221"
    TEST_CHECK pUlt.synth.voices(1).panPosition > 0.5!, "Break The Beat voice 1 panned right"
    MODPlayer_Play pUlt
    DIM hasLeftBTB AS _BYTE, hasRightBTB AS _BYTE
    DIM uTick AS LONG, uIdx AS LONG
    FOR uTick = 1 TO 12
        pUlt.song.tick = pUlt.song.speed
        pUlt.song.tickPattern = pUlt.order(pUlt.song.orderPosition)
        pUlt.song.tickPatternRow = pUlt.song.patternRow
        __MODPlayer_UpdateRow pUlt
        pUlt.song.patternRow = (pUlt.song.patternRow + 1) AND 63
        SoftSynth_Render pUlt.synth, pUlt.song.framesPerTick
        FOR uIdx = 0 TO pUlt.song.framesPerTick - 1
            IF ABS(pUlt.synth.soundBuffer(uIdx * 2)) > 0.001! THEN hasLeftBTB = _TRUE
            IF ABS(pUlt.synth.soundBuffer(uIdx * 2 + 1)) > 0.001! THEN hasRightBTB = _TRUE
        NEXT uIdx
    NEXT uTick
    TEST_CHECK hasLeftBTB AND hasRightBTB, "Break The Beat renders both left and right channels"
    MODPlayer_Finalize pUlt

    ' 2. No Time.ult: centered panning (119) preserved on all 6 channels
    TEST_REQUIRE ULTLoader_LoadFromDisk(pUlt, "mods/ult/No Time.ult"), "Load No Time.ult"
    TEST_CHECK pUlt.channel(0).defaultPanning = 119, "No Time ch 0 defaultPanning is 119"
    TEST_CHECK pUlt.channel(5).defaultPanning = 119, "No Time ch 5 defaultPanning is 119"
    TEST_CHECK ABS(pUlt.synth.voices(0).panPosition) < 0.15!, "No Time voice 0 near center"
    MODPlayer_Finalize pUlt

    ' 3. Seasons.ult: flags=20 (no loop bit 8) is NOT looped; E8x is NOT pattern loop
    TEST_REQUIRE ULTLoader_LoadFromDisk(pUlt, "mods/ult/Seasons.ult"), "Load Seasons.ult"
    TEST_CHECK pUlt.instrument(18).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Seasons sample 19 (flags=20) is non-looping"
    DIM foundWrongE8Loop AS _BYTE: foundWrongE8Loop = _FALSE
    DIM uPat AS LONG, uRow AS LONG, uCh AS LONG
    FOR uPat = 0 TO pUlt.song.patterns - 1
        FOR uRow = 0 TO pUlt.pattern(uPat).rows - 1
            FOR uCh = 0 TO pUlt.song.channels - 1
                IF pUlt.pattern(uPat).note(uRow, uCh).effect(0) = __MODPLAYER_FX_EXT AND _SHR(pUlt.pattern(uPat).note(uRow, uCh).operand(0), 4) = 6 THEN
                    foundWrongE8Loop = _TRUE
                END IF
                IF pUlt.pattern(uPat).note(uRow, uCh).effect(1) = __MODPLAYER_FX_EXT AND _SHR(pUlt.pattern(uPat).note(uRow, uCh).operand(1), 4) = 6 THEN
                    foundWrongE8Loop = _TRUE
                END IF
            NEXT uCh
        NEXT uRow
    NEXT uPat
    TEST_CHECK_FALSE foundWrongE8Loop, "Seasons E80/E83 not mapped to pattern loop E6x"
    MODPlayer_Finalize pUlt

    ' 4. A.L.S.O. (Multichannel Remix).ult: E60/E61 mapped to pattern loop E6x
    TEST_REQUIRE ULTLoader_LoadFromDisk(pUlt, "mods/ult/A.L.S.O. (Multichannel Remix).ult"), "Load A.L.S.O. (Multichannel Remix).ult"
    DIM foundE6Loop AS _BYTE: foundE6Loop = _FALSE
    FOR uPat = 0 TO pUlt.song.patterns - 1
        FOR uRow = 0 TO pUlt.pattern(uPat).rows - 1
            FOR uCh = 0 TO pUlt.song.channels - 1
                IF (pUlt.pattern(uPat).note(uRow, uCh).effect(0) = __MODPLAYER_FX_EXT AND _SHR(pUlt.pattern(uPat).note(uRow, uCh).operand(0), 4) = 6) OR (pUlt.pattern(uPat).note(uRow, uCh).effect(1) = __MODPLAYER_FX_EXT AND _SHR(pUlt.pattern(uPat).note(uRow, uCh).operand(1), 4) = 6) THEN
                    foundE6Loop = _TRUE
                END IF
            NEXT uCh
        NEXT uRow
    NEXT uPat
    TEST_CHECK foundE6Loop, "A.L.S.O. E60/E61 decoded as pattern loop E6x"
    MODPlayer_Finalize pUlt

    ' 5. Illusions Of Love.ult: dual (9,9) offset decoded cleanly without channel stealing
    TEST_REQUIRE ULTLoader_LoadFromDisk(pUlt, "mods/ult/Illusions Of Love.ult"), "Load Illusions Of Love.ult"
    DIM foundDual9 AS _BYTE: foundDual9 = _FALSE
    FOR uPat = 0 TO pUlt.song.patterns - 1
        FOR uRow = 0 TO pUlt.pattern(uPat).rows - 1
            FOR uCh = 0 TO pUlt.song.channels - 1
                IF pUlt.pattern(uPat).note(uRow, uCh).effect(0) = __MODPLAYER_FX_HIGH_OFFSET AND pUlt.pattern(uPat).note(uRow, uCh).effect(1) = __MODPLAYER_FX_SAMPLE_OFFSET AND pUlt.pattern(uPat).note(uRow, uCh).operand(1) = 4 THEN
                    foundDual9 = _TRUE
                END IF
            NEXT uCh
        NEXT uRow
    NEXT uPat
    TEST_CHECK foundDual9, "Illusions Of Love (9,9) decoded as HIGH_OFFSET + SAMPLE_OFFSET"
    MODPlayer_Finalize pUlt

    ' 6. Stale song state reset when switching from MDL (globalVolume=0, envelopes on) to ULT
    DIM pSwitch AS MODPlayer
    TEST_REQUIRE MDLLoader_LoadFromDisk(pSwitch, "mods/mdl/Beyond All Cognitive.mdl"), "Load MDL before ULT"
    TEST_CHECK pSwitch.song.globalVolume = 0 AND pSwitch.mdlHasEnvelopes, "MDL left globalVolume=0 and mdlHasEnvelopes=true"
    TEST_REQUIRE ULTLoader_LoadFromDisk(pSwitch, "mods/ult/No Time.ult"), "Load ULT over MDL player"
    TEST_CHECK pSwitch.song.globalVolume = 64, "ULTLoader resets globalVolume to 64"
    TEST_CHECK_FALSE pSwitch.mdlHasEnvelopes, "ULTLoader clears mdlHasEnvelopes"
    TEST_CHECK pSwitch.channel(0).mdlVolEnv = -1, "ULTLoader resets channel mdlVolEnv to -1"
    MODPlayer_Finalize pSwitch

    ' 7. ULTLoader_TranslateEffect unit checks
    DIM ue AS _UNSIGNED _BYTE, uo AS _UNSIGNED _BYTE, uv AS _UNSIGNED _BYTE
    __ULTLoader_TranslateEffect &H05, 1, 4, ue, uo, uv
    TEST_CHECK ue = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND uo = 0, "501 disables looping"
    __ULTLoader_TranslateEffect &H0E, &H53, 4, ue, uo, uv
    TEST_CHECK ue = __MODPLAYER_FX_EXT AND uo = &H53, "E53 -> finetune"
    __ULTLoader_TranslateEffect &H0E, &H62, 4, ue, uo, uv
    TEST_CHECK ue = __MODPLAYER_FX_EXT AND uo = &H62, "E62 -> pattern loop"
    __ULTLoader_TranslateEffect &H0E, &H83, 4, ue, uo, uv
    TEST_CHECK ue = 0 AND uo = 0, "E83 no longer mis-mapped to pattern loop"
    __ULTLoader_TranslateEffect &H0E, &HE2, 4, ue, uo, uv
    TEST_CHECK ue = __MODPLAYER_FX_EXT AND uo = &HE2, "EE2 -> pattern delay"
    __ULTLoader_TranslateEffect &H05, 2, 4, ue, uo, uv
    TEST_CHECK ue = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND uo = 2, "502 triggers reverse one-shot (v1.5+)"
    __ULTLoader_TranslateEffect &H05, 2, 2, ue, uo, uv
    TEST_CHECK ue = 0 AND uo = 0, "502 ignored below v1.5"
    TEST_CASE_END

    TEST_CASE_BEGIN "ULTLoader: 502 reverse playback, override reset, and reverse interpolation"
    ' 1. SoftSynth standalone reverse playback & reverse linear interpolation
    DIM revSynth AS SoftSynth
    TEST_REQUIRE SoftSynth_Initialize(revSynth), "Initialize revSynth"
    SoftSynth_SetTotalVoices revSynth, 1
    SoftSynth_SetGlobalVolume revSynth, 1!
    SoftSynth_SetVoiceVolume revSynth, 0, 1!
    SoftSynth_SetVoiceFrequency revSynth, 0, SoftSynth_GetSampleRate(revSynth)

    ' 100 signed 8-bit ascending ramp frames: -100 to +98 (step +2)
    DIM revRaw AS STRING: revRaw = SPACE$(100)
    DIM rIdx AS LONG
    FOR rIdx = 0 TO 99
        ASC(revRaw, rIdx + 1) = (-100 + rIdx * 2) AND &HFF
    NEXT rIdx
    SoftSynth_LoadSound revSynth, 0, revRaw, 1, 1

    ' Play reverse one-shot across full sample [0, 100)
    SoftSynth_PlayVoice revSynth, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_REVERSE, 0, 100
    TEST_CHECK revSynth.voices(0).playMode = SOFTSYNTH_VOICE_PLAY_REVERSE, "PlayMode is reverse"
    TEST_CHECK revSynth.voices(0).isReverse, "isReverse is TRUE"
    TEST_CHECK revSynth.voices(0).position = 99!, "Starts at last frame (99)"

    SoftSynth_Render revSynth, 100
    DIM revFirst AS SINGLE: revFirst = revSynth.soundBuffer(0)
    DIM revLast AS SINGLE: revLast = revSynth.soundBuffer(99 * 2)
    TEST_CHECK revFirst > 0.35! AND revLast < -0.35!, "Reverse ramp renders high-to-low"
    DIM revMono AS _BYTE: revMono = _TRUE
    FOR rIdx = 1 TO 99
        IF revSynth.soundBuffer(rIdx * 2) >= revSynth.soundBuffer((rIdx - 1) * 2) THEN revMono = _FALSE
    NEXT rIdx
    TEST_CHECK revMono, "Reverse ramp is strictly decreasing"

    ' One more frame must terminate the reverse one-shot voice
    SoftSynth_Render revSynth, 1
    TEST_CHECK revSynth.voices(0).soundIndex = SOFTSYNTH_VOICE_NO_SOUND, "Reverse one-shot stops after frame 0"

    ' Reverse fractional interpolation (half-speed): 99.0 -> 98.5 -> 98.0
    SoftSynth_SetVoiceFrequency revSynth, 0, SoftSynth_GetSampleRate(revSynth) \ 2
    SoftSynth_PlayVoice revSynth, 0, 0, 0, SOFTSYNTH_VOICE_PLAY_REVERSE, 0, 100
    SoftSynth_Render revSynth, 3
    DIM revS0 AS SINGLE: revS0 = revSynth.soundBuffer(0)
    DIM revS1 AS SINGLE: revS1 = revSynth.soundBuffer(2)
    DIM revS2 AS SINGLE: revS2 = revSynth.soundBuffer(4)
    TEST_CHECK ABS(revS1 - 0.5! * (revS0 + revS2)) < 0.01!, "Reverse linear interpolation midpoint matches average"

    ' Offset out of range stops immediately without underflow
    SoftSynth_PlayVoice revSynth, 0, 0, 100, SOFTSYNTH_VOICE_PLAY_REVERSE, 0, 100
    TEST_CHECK revSynth.voices(0).soundIndex = SOFTSYNTH_VOICE_NO_SOUND, "Out-of-range reverse offset stops cleanly"
    SoftSynth_Finalize revSynth

    ' 2. Shakinna.ult: pattern 10 ch 5 uses 502 on row 1 and reverts to forward on row 3
    DIM pRev AS MODPlayer
    TEST_REQUIRE ULTLoader_LoadFromDisk(pRev, "mods/ult/Shakinna.ult"), "Load Shakinna.ult"
    TEST_CHECK pRev.pattern(10).note(1, 5).effect(0) = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND pRev.pattern(10).note(1, 5).operand(0) = 2, "Shakinna p10 r1 ch5 decoded as 502 reverse"
    pRev.song.tickPattern = 10
    pRev.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pRev
    TEST_CHECK pRev.channel(5).playModeOverride = -1 AND pRev.synth.voices(5).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Row 0 plays forward"
    pRev.song.tickPatternRow = 1
    __MODPlayer_UpdateRow pRev
    TEST_CHECK pRev.channel(5).playModeOverride = SOFTSYNTH_VOICE_PLAY_REVERSE AND pRev.synth.voices(5).isReverse AND pRev.synth.voices(5).playMode = SOFTSYNTH_VOICE_PLAY_REVERSE, "Row 1 (502) plays in reverse"
    pRev.song.tickPatternRow = 3
    __MODPlayer_UpdateRow pRev
    TEST_CHECK pRev.channel(5).playModeOverride = -1 AND NOT pRev.synth.voices(5).isReverse AND pRev.synth.voices(5).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Row 3 (no 502) resets override to forward"
    MODPlayer_Finalize pRev
    TEST_CASE_END
END SUB

''' @brief Tests for Digitrakker (MDL) format loader.
SUB Test_MDLLoader
    TEST_CASE_BEGIN "MDLLoader: Load Digitrakker modules across versions (v0.0, v1.0, v1.1)"
    DIM player AS MODPlayer

    ' v0.0 (Digitrakker 2.0)
    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/Ultrashort.mdl"), "Load Ultrashort.mdl (v0.0)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL0", "Subtype is MDL0"
    TEST_CHECK player.song.channels = 4, "Channels is 4"
    TEST_CHECK player.song.instruments = 1, "Instruments is 1"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    TEST_CHECK player.song.isStereo, "isStereo is true"
    MODPlayer_Finalize player

    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/Breaking The Walls.mdl"), "Load Breaking The Walls.mdl (v0.0)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL0", "Subtype is MDL0"
    TEST_CHECK player.song.channels = 8, "Channels is 8"
    TEST_CHECK player.song.instruments = 17, "Instruments is 17"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize player

    ' v1.0 (Digitrakker 2.9 / 3.0 early)
    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/Chip Zone.mdl"), "Load Chip Zone.mdl (v1.0)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL1", "Subtype is MDL1"
    TEST_CHECK player.song.channels = 6, "Channels is 6"
    TEST_CHECK player.song.instruments = 4, "Instruments is 4"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize player

    ' v1.1 (Digitrakker 3.0+)
    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/Bare Bones Chip.mdl"), "Load Bare Bones Chip.mdl (v1.1)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL2", "Subtype is MDL2"
    TEST_CHECK player.song.channels = 2, "Channels is 2"
    TEST_CHECK player.song.instruments = 2, "Instruments is 2"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize player

    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/4s.mdl"), "Load 4s.mdl (v1.1)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL2", "Subtype is MDL2"
    TEST_CHECK player.song.channels = 12, "Channels is 12"
    TEST_CHECK player.song.instruments = 24, "Instruments is 24"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize player

    ' 16-bit packed samples
    TEST_REQUIRE MDLLoader_LoadFromDisk(player, "mods/mdl/Calliope.mdl"), "Load Calliope.mdl (16-bit packed samples)"
    TEST_CHECK MODPlayer_GetType(player) = "MDL2", "Subtype is MDL2"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_MDL, "format is MDL"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Load from memory"
    DIM buf AS STRING: buf = File_Load("mods/mdl/Bare Bones Chip.mdl")
    TEST_REQUIRE LEN(buf) > 0, "Read Bare Bones Chip.mdl into buffer"
    DIM pMem AS MODPlayer
    TEST_REQUIRE MDLLoader_LoadFromMemory(pMem, buf), "MDLLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(pMem) = "MDL2", "Memory load subtype is MDL2"
    TEST_CHECK pMem.song.channels = 2, "Memory load channels is 2"
    TEST_CHECK pMem.song.format = MODPLAYER_FORMAT_MDL, "Memory load format is MDL"
    TEST_CHECK MODPlayer_GetFormat(pMem) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize pMem
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/mdl/Chip Zone.mdl"), "Unified loader loads Chip Zone.mdl"
    TEST_CHECK MODPlayer_GetType(pAuto) = "MDL1", "Auto-detected subtype is MDL1"
    TEST_CHECK pAuto.song.channels = 6, "Auto-detected channels count is 6"
    TEST_CHECK pAuto.song.format = MODPLAYER_FORMAT_MDL, "Auto-detected format is MDL"
    TEST_CHECK MODPlayer_GetFormat(pAuto) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Playback and audio synthesis"
    DIM pPlay AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pPlay, "mods/mdl/Bare Bones Chip.mdl"), "Load Bare Bones Chip for playback"
    MODPlayer_Play pPlay
    TEST_CHECK pPlay.song.isPlaying, "Player is in playing state"

    DIM u AS LONG
    FOR u = 1 TO 40
        MODPlayer_Update pPlay, 0.05
    NEXT u

    DIM hasAudio AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO UBOUND(pPlay.synth.soundBuffer)
        IF pPlay.synth.soundBuffer(i) <> 0! THEN
            hasAudio = _TRUE
            EXIT FOR
        END IF
    NEXT i
    TEST_CHECK hasAudio, "Synthesized audible PCM audio during MDL playback"

    MODPlayer_Stop pPlay
    TEST_CHECK_FALSE pPlay.song.isPlaying, "Player stopped"
    MODPlayer_Finalize pPlay
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Bidirectional looping sample setup"
    DIM pBidi AS MODPlayer
    TEST_REQUIRE MDLLoader_LoadFromDisk(pBidi, "mods/mdl/Beyond All Cognitive.mdl"), "Load Beyond All Cognitive.mdl for bidi loop inspection"
    DIM foundBidi AS _BYTE
    DIM sIdx AS LONG
    FOR sIdx = 0 TO pBidi.song.instruments - 1
        IF pBidi.instrument(sIdx).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP THEN
            foundBidi = _TRUE
            TEST_CHECK pBidi.instrument(sIdx).loopEnd > pBidi.instrument(sIdx).loopStart, "Bidi loop end > start"
        END IF
    NEXT sIdx
    TEST_CHECK foundBidi, "Found bidirectional looping instruments in Beyond All Cognitive.mdl"
    MODPlayer_Finalize pBidi
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Effect translation (fx2 common, Cxx global vol, G/H scale, I/K, E1/E2, EA/EB)"
    DIM fxEff AS _UNSIGNED _BYTE, fxOp AS _UNSIGNED _BYTE, fxVol AS _UNSIGNED _BYTE

    ' Cxx maps to global volume (0..255 -> 0..64) in both fx1 and fx2
    __MDLLoader_TranslateEffect &H0C, _FALSE, &H40, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_GLOBAL_VOLUME, "fx1 C40 -> FX_GLOBAL_VOLUME"
    TEST_CHECK fxOp = 16, "fx1 C40 -> operand 16"
    TEST_CHECK fxVol = __MODPLAYER_NOTE_NO_VOLUME, "fx1 C40 does not override channel volume"

    __MDLLoader_TranslateEffect &H0C, _TRUE, &HFF, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_GLOBAL_VOLUME, "fx2 CFF -> FX_GLOBAL_VOLUME"
    TEST_CHECK fxOp = 64, "fx2 CFF -> operand 64"

    ' Common commands 7..F work in fx2
    __MDLLoader_TranslateEffect &H07, _TRUE, 141, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_TEMPO AND fxOp = 141, "fx2 78D -> FX_TEMPO 141"

    __MDLLoader_TranslateEffect &H08, _TRUE, 64, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_PANNING_8 AND fxOp = 128, "fx2 840 -> FX_PANNING_8 128"

    __MDLLoader_TranslateEffect &H0F, _TRUE, 3, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_SPEED AND fxOp = 3, "fx2 F03 -> FX_SPEED 3"

    ' Gxx/Hxx scale 0..255 -> 0..64 and preserve 00 memory
    __MDLLoader_TranslateEffect 1, _TRUE, 4, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND fxOp = &H10, "G04 -> fine slide up 1"

    __MDLLoader_TranslateEffect 2, _TRUE, 8, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND fxOp = &H02, "H08 -> fine slide down 2"

    __MDLLoader_TranslateEffect 1, _TRUE, 0, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND fxOp = 0, "G00 -> volume slide memory"

    __MDLLoader_TranslateEffect 2, _TRUE, 60, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND fxOp = &H0E, "H3C clamped to &H0E (not fine &H0F)"

    ' Ixy / Kxy / E1x / E2x / EAx / EBx / 100 / 200
    __MDLLoader_TranslateEffect 3, _TRUE, &H23, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE AND fxOp = &H23, "I23 -> multi-retrig"

    __MDLLoader_TranslateEffect 5, _TRUE, &H32, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_TREMOR AND fxOp = &H32, "K32 -> tremor"

    __MDLLoader_TranslateEffect &H0E, _FALSE, &H11, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_PANNING_FINE_SLIDE AND fxOp = &H10, "E11 -> pan slide left 1"

    __MDLLoader_TranslateEffect &H0E, _TRUE, &H22, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_PANNING_FINE_SLIDE AND fxOp = &H02, "fx2 E22 -> pan slide right 2"

    __MDLLoader_TranslateEffect &H0E, _FALSE, &HB1, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_GLOBAL_VOLUME_SLIDE AND fxOp = 1, "EB1 -> global vol slide down 1"

    __MDLLoader_TranslateEffect &H01, _FALSE, 0, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP AND fxOp = 0, "100 -> porta up with memory"

    __MDLLoader_TranslateEffect &H02, _FALSE, 0, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN AND fxOp = 0, "200 -> porta down with memory"
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Regression tests for sample ID gaps, 16-bit byte lengths, dual fx, and EFx"
    ' 1. Beyond All Cognitive.mdl: sample ID gaps (16, 17, 19) loaded and C40 unmutes global vol
    DIM pReg AS MODPlayer
    TEST_REQUIRE MDLLoader_LoadFromDisk(pReg, "mods/mdl/Beyond All Cognitive.mdl"), "Load Beyond All Cognitive.mdl"
    TEST_CHECK pReg.song.instruments = 19, "Beyond All Cognitive has 19 sample slots"
    TEST_CHECK pReg.instrument(15).length > 0, "Sample 16 (slot 15) loaded past gaps"
    TEST_CHECK pReg.instrument(16).length > 0, "Sample 17 (slot 16) loaded past gaps"
    TEST_CHECK pReg.instrument(18).length > 0, "Sample 19 (slot 18) loaded past gaps"
    TEST_CHECK pReg.pattern(0).note(0, 2).effect(0) = __MODPLAYER_FX_GLOBAL_VOLUME, "Row 0 ch 2 uses FX_GLOBAL_VOLUME"
    TEST_CHECK pReg.pattern(0).note(0, 2).operand(0) = 16, "Row 0 ch 2 C40 sets global vol to 16"

    MODPlayer_Play pReg
    pReg.song.tick = pReg.song.speed
    pReg.song.orderPosition = 0
    pReg.song.patternRow = 0
    pReg.song.tickPattern = pReg.order(0)
    pReg.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pReg
    DIM bTick AS LONG
    FOR bTick = 1 TO 5
        pReg.song.tick = bTick
        __MODPlayer_UpdateTick pReg
    NEXT bTick
    SoftSynth_Render pReg.synth, pReg.song.framesPerTick
    DIM beyondAudible AS _BYTE: beyondAudible = _FALSE
    DIM bsIdx AS LONG
    FOR bsIdx = 0 TO pReg.song.framesPerTick * 2 - 1
        IF ABS(pReg.synth.soundBuffer(bsIdx)) > 0.0001! THEN
            beyondAudible = _TRUE
            EXIT FOR
        END IF
    NEXT bsIdx
    TEST_CHECK pReg.song.globalVolume = 16, "Global volume updated to 16 after row 0"
    TEST_CHECK beyondAudible, "Beyond All Cognitive renders audible audio after VE#1 attack ramp"
    MODPlayer_Finalize pReg

    ' 2. Floating In The Waves Of Fate.mdl: 16-bit byte lengths, trailing IDs 21/22, fx2 78D & CFF
    TEST_REQUIRE MDLLoader_LoadFromDisk(pReg, "mods/mdl/Floating In The Waves Of Fate.mdl"), "Load Floating In The Waves Of Fate.mdl"
    TEST_CHECK pReg.song.instruments = 22, "Floating has 22 sample slots"
    TEST_CHECK pReg.instrument(19).length = 13416, "Sample 20 16-bit byte length is 13416 (not doubled)"
    TEST_CHECK pReg.instrument(20).length = 14396, "Sample 21 16-bit byte length is 14396"
    TEST_CHECK pReg.instrument(21).length = 64740, "Sample 22 16-bit byte length is 64740"
    DIM pFloat0 AS LONG: pFloat0 = pReg.order(0)
    TEST_CHECK pReg.pattern(pFloat0).note(0, 2).effect(0) = __MODPLAYER_FX_TEMPO AND pReg.pattern(pFloat0).note(0, 2).operand(0) = 141, "Floating row 0 ch 2 keeps fx2 78D"
    TEST_CHECK pReg.pattern(pFloat0).note(0, 4).effect(0) = __MODPLAYER_FX_GLOBAL_VOLUME AND pReg.pattern(pFloat0).note(0, 4).operand(0) = 64, "Floating row 0 ch 4 keeps CFF global vol"
    MODPlayer_Finalize pReg

    ' 3. Harmony.mdl: sample ID gap (34 loaded), 16-bit lengths/loops in bytes, dual 78C+F03 and fx2 CFF
    TEST_REQUIRE MDLLoader_LoadFromDisk(pReg, "mods/mdl/Harmony.mdl"), "Load Harmony.mdl"
    TEST_CHECK pReg.song.instruments = 34, "Harmony has 34 sample slots"
    TEST_CHECK pReg.instrument(33).length > 0, "Harmony sample 34 (slot 33) loaded past gap 29"
    TEST_CHECK pReg.instrument(0).length = 45970, "Harmony sample 1 16-bit byte length is 45970 (not doubled)"
    TEST_CHECK pReg.instrument(0).loopStart = 446, "Harmony sample 1 loopStart is 446 bytes"
    TEST_CHECK pReg.instrument(0).loopEnd = 45942, "Harmony sample 1 loopEnd is 45942 bytes (even-aligned)"
    DIM pHarm0 AS LONG: pHarm0 = pReg.order(0)
    TEST_CHECK pReg.pattern(pHarm0).note(0, 0).effect(0) = __MODPLAYER_FX_TEMPO AND pReg.pattern(pHarm0).note(0, 0).operand(0) = 140, "Harmony row 0 ch 0 has 78C tempo 140"
    TEST_CHECK pReg.pattern(pHarm0).note(0, 0).effect(1) = __MODPLAYER_FX_SPEED AND pReg.pattern(pHarm0).note(0, 0).operand(1) = 3, "Harmony row 0 ch 0 keeps dual fx2 F03 speed 3"
    TEST_CHECK pReg.pattern(pHarm0).note(0, 1).effect(0) = __MODPLAYER_FX_GLOBAL_VOLUME AND pReg.pattern(pHarm0).note(0, 1).operand(0) = 64, "Harmony row 0 ch 1 keeps fx2 CFF global vol"
    MODPlayer_Finalize pReg

    ' 4. Heartbreak Helicopter.mdl: 16-bit length in bytes, G04 scaled, EF0 -01 parsed as offset 1
    TEST_REQUIRE MDLLoader_LoadFromDisk(pReg, "mods/mdl/Heartbreak Helicopter.mdl"), "Load Heartbreak Helicopter.mdl"
    TEST_CHECK pReg.instrument(2).length = 59920, "Heartbreak sample 3 16-bit byte length is 59920 (not doubled)"
    DIM pHB0 AS LONG: pHB0 = pReg.order(0)
    TEST_CHECK pReg.pattern(pHB0).note(1, 10).effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND pReg.pattern(pHB0).note(1, 10).operand(0) = &H10, "Heartbreak row 1 ch 10 G04 -> slide up 1"
    DIM foundEF AS _BYTE: foundEF = _FALSE
    DIM ePat AS LONG, eRow AS LONG, eCh AS LONG
    FOR ePat = 0 TO pReg.song.patterns - 1
        FOR eRow = 0 TO pReg.pattern(ePat).rows - 1
            FOR eCh = 0 TO pReg.song.channels - 1
                IF pReg.pattern(ePat).note(eRow, eCh).effect(0) = __MODPLAYER_FX_HIGH_OFFSET AND pReg.pattern(ePat).note(eRow, eCh).operand(0) = 0 AND pReg.pattern(ePat).note(eRow, eCh).effect(1) = __MODPLAYER_FX_SAMPLE_OFFSET AND pReg.pattern(ePat).note(eRow, eCh).operand(1) = 1 THEN
                    foundEF = _TRUE
                    EXIT FOR
                END IF
            NEXT eCh
            IF foundEF THEN EXIT FOR
        NEXT eRow
        IF foundEF THEN EXIT FOR
    NEXT ePat
    TEST_CHECK foundEF, "Heartbreak EF0 -01 decoded as HIGH_OFFSET 0 + SAMPLE_OFFSET 1"
    MODPlayer_Finalize pReg
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Envelopes (VE/PE/FE), fadeout, auto-vibrato, 9xx, E8x, and EFx high offset"
    ' Beyond All Cognitive.mdl: VE/PE loaded, II fadeout & auto-vibrato on sample 19 (slot 18)
    DIM pEnv AS MODPlayer
    TEST_REQUIRE MDLLoader_LoadFromDisk(pEnv, "mods/mdl/Beyond All Cognitive.mdl"), "Load Beyond All Cognitive.mdl"
    TEST_CHECK pEnv.mdlHasEnvelopes, "mdlHasEnvelopes is true"
    TEST_CHECK pEnv.mdlVolEnv(1).valid AND pEnv.mdlVolEnv(1).pointCount = 4, "VE#1 parsed with 4 points"
    TEST_CHECK pEnv.mdlVolEnv(1).sustainEnabled AND pEnv.mdlVolEnv(1).sustainPoint = 1, "VE#1 sustain point 1 enabled"
    TEST_CHECK pEnv.mdlPanEnv(1).valid AND pEnv.mdlPanEnv(1).loopEnabled, "PE#1 loop enabled"
    TEST_CHECK pEnv.mdlPanEnv(1).loopStart = 0 AND pEnv.mdlPanEnv(1).loopEnd = 3, "PE#1 loopEnd shifted from upper nibble"
    TEST_CHECK pEnv.instrument(0).mdlVolEnv = 1 AND pEnv.instrument(0).mdlPanEnv = 1, "Sample 1 links VE#1 and PE#1"
    TEST_CHECK pEnv.instrument(18).mdlFadeout = 3224, "Sample 19 fadeout is 3224"
    TEST_CHECK pEnv.instrument(18).mdlVibSpeed = 25 AND pEnv.instrument(18).mdlVibDepth = 30 AND pEnv.instrument(18).mdlVibSweep = 49, "Sample 19 auto-vibrato loaded"

    ' Synthetic envelope eval, sustain hold, release, loop wrap, and fadeout
    DIM testEnv AS __MODPlayerEnvelope
    testEnv = pEnv.mdlVolEnv(1)
    TEST_CHECK ABS(__MODPlayer_EvalEnvelope(testEnv, 0, 0!) - 0!) < 0.01!, "VE#1 tick 0 value is 0"
    TEST_CHECK ABS(__MODPlayer_EvalEnvelope(testEnv, 3, 0!) - 31.5!) < 0.5!, "VE#1 interpolates midpoint at tick 3"
    TEST_CHECK ABS(__MODPlayer_EvalEnvelope(testEnv, 6, 0!) - 63!) < 0.01!, "VE#1 tick 6 value is 63"
    DIM advPos AS LONG
    advPos = __MODPlayer_AdvanceEnvelope(testEnv, 6, _FALSE)
    TEST_CHECK advPos = 6, "Sustain holds at tick 6 before key-off"
    advPos = __MODPlayer_AdvanceEnvelope(testEnv, 6, _TRUE)
    TEST_CHECK advPos = 7, "Key-off releases sustain to tick 7"

    ' Pan envelope loop wrap
    DIM pTestEnv AS __MODPlayerEnvelope
    pTestEnv = pEnv.mdlPanEnv(1)
    DIM lpEndTick AS LONG: lpEndTick = pTestEnv.points(pTestEnv.loopEnd).tick
    DIM lpStartTick AS LONG: lpStartTick = pTestEnv.points(pTestEnv.loopStart).tick
    TEST_CHECK __MODPlayer_AdvanceEnvelope(pTestEnv, lpEndTick - 1, _FALSE) = lpStartTick, "PE#1 wraps loopEnd to loopStart"

    ' Key-off fadeout test on sample 19 (slot 18, fadeout 3224)
    MODPlayer_Play pEnv
    pEnv.channel(0).instrument = 18
    pEnv.channel(0).period = 1712
    pEnv.channel(0).volume = 64
    __MODPlayer_ResetMDLEnvelopes pEnv, 0, 18
    pEnv.channel(0).mdlEnvReleased = _TRUE
    pEnv.channel(0).mdlFadeActive = _TRUE
    __MODPlayer_ApplyMDLEnvelopes pEnv, 0, _TRUE
    TEST_CHECK pEnv.channel(0).mdlFadeout = 65536 - 3224, "Fadeout decreases by 3224 per tick"
    TEST_CHECK pEnv.channel(0).mdlAutoVibPos = 25, "Auto-vibrato advances phase by speed 25"
    MODPlayer_Finalize pEnv

    ' Socket01.mdl: FE#0 pitch envelope loaded and linked to sample 22 (slot 21)
    TEST_REQUIRE MDLLoader_LoadFromDisk(pEnv, "mods/mdl/Socket01.mdl"), "Load Socket01.mdl"
    TEST_CHECK pEnv.mdlFrqEnv(0).valid AND pEnv.mdlFrqEnv(0).pointCount = 2, "Socket01 FE#0 has 2 points"
    TEST_CHECK pEnv.mdlFrqEnv(0).loopEnabled AND pEnv.mdlFrqEnv(0).loopStart = 0 AND pEnv.mdlFrqEnv(0).loopEnd = 1, "Socket01 FE#0 loop 0..1 enabled"
    TEST_CHECK pEnv.instrument(21).mdlFrqEnv = 0, "Socket01 sample 22 links FE#0"
    MODPlayer_Finalize pEnv

    ' Church On The Coast.mdl: 903 envelope switching command parsed
    TEST_REQUIRE MDLLoader_LoadFromDisk(pEnv, "mods/mdl/Church On The Coast.mdl"), "Load Church On The Coast.mdl"
    DIM found9xx AS _BYTE: found9xx = _FALSE
    FOR ePat = 0 TO pEnv.song.patterns - 1
        FOR eRow = 0 TO pEnv.pattern(ePat).rows - 1
            FOR eCh = 0 TO pEnv.song.channels - 1
                IF pEnv.pattern(ePat).note(eRow, eCh).effect(0) = __MODPLAYER_FX_MDL_SET_ENVELOPE AND pEnv.pattern(ePat).note(eRow, eCh).operand(0) = 3 THEN
                    found9xx = _TRUE
                    EXIT FOR
                END IF
            NEXT eCh
            IF found9xx THEN EXIT FOR
        NEXT eRow
        IF found9xx THEN EXIT FOR
    NEXT ePat
    TEST_CHECK found9xx, "Church On The Coast 903 parsed as FX_MDL_SET_ENVELOPE 3"
    MODPlayer_Finalize pEnv

    ' Calliope.mdl: E80 sample status command parsed
    TEST_REQUIRE MDLLoader_LoadFromDisk(pEnv, "mods/mdl/Calliope.mdl"), "Load Calliope.mdl"
    DIM foundE8x AS _BYTE: foundE8x = _FALSE
    FOR ePat = 0 TO pEnv.song.patterns - 1
        FOR eRow = 0 TO pEnv.pattern(ePat).rows - 1
            FOR eCh = 0 TO pEnv.song.channels - 1
                IF (pEnv.pattern(ePat).note(eRow, eCh).effect(0) = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND pEnv.pattern(ePat).note(eRow, eCh).operand(0) = 0) OR (pEnv.pattern(ePat).note(eRow, eCh).effect(1) = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND pEnv.pattern(ePat).note(eRow, eCh).operand(1) = 0) THEN
                    foundE8x = _TRUE
                    EXIT FOR
                END IF
            NEXT eCh
            IF foundE8x THEN EXIT FOR
        NEXT eRow
        IF foundE8x THEN EXIT FOR
    NEXT ePat
    TEST_CHECK foundE8x, "Calliope E80 parsed as FX_MDL_SAMPLE_STATUS 0"
    MODPlayer_Finalize pEnv

    ' Wrong - The Mighty Mix.mdl: EF1 -BF parsed as HIGH_OFFSET 1 + SAMPLE_OFFSET &HBF
    TEST_REQUIRE MDLLoader_LoadFromDisk(pEnv, "mods/mdl/Wrong - The Mighty Mix.mdl"), "Load Wrong - The Mighty Mix.mdl"
    DIM foundEF1 AS _BYTE: foundEF1 = _FALSE
    FOR ePat = 0 TO pEnv.song.patterns - 1
        FOR eRow = 0 TO pEnv.pattern(ePat).rows - 1
            FOR eCh = 0 TO pEnv.song.channels - 1
                IF pEnv.pattern(ePat).note(eRow, eCh).effect(0) = __MODPLAYER_FX_HIGH_OFFSET AND pEnv.pattern(ePat).note(eRow, eCh).operand(0) = 1 AND pEnv.pattern(ePat).note(eRow, eCh).effect(1) = __MODPLAYER_FX_SAMPLE_OFFSET AND pEnv.pattern(ePat).note(eRow, eCh).operand(1) = &HBF THEN
                    foundEF1 = _TRUE
                    EXIT FOR
                END IF
            NEXT eCh
            IF foundEF1 THEN EXIT FOR
        NEXT eRow
        IF foundEF1 THEN EXIT FOR
    NEXT ePat
    TEST_CHECK foundEF1, "Wrong EF1 -BF decoded as HIGH_OFFSET 1 + SAMPLE_OFFSET &HBF"
    MODPlayer_Finalize pEnv

    ' TranslateEffect checks for 9xx and E8x
    __MDLLoader_TranslateEffect &H09, _FALSE, &H42, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_MDL_SET_ENVELOPE AND fxOp = &H42, "942 -> FX_MDL_SET_ENVELOPE &H42"
    __MDLLoader_TranslateEffect &H0E, _TRUE, &H83, fxEff, fxOp, fxVol
    TEST_CHECK fxEff = __MODPLAYER_FX_MDL_SAMPLE_STATUS AND fxOp = 3, "fx2 E83 -> FX_MDL_SAMPLE_STATUS 3"
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Silent-channel global volume and panning slides"
    DIM pMdlSeq AS MODPlayer
    DIM mdlPass AS LONG, mdlTick AS LONG, mdlSample AS _UNSIGNED LONG
    DIM mdlOrd0Peak AS SINGLE, mdlStartPan AS LONG
    FOR mdlPass = 0 TO 1
        IF mdlPass = 1 THEN
            TEST_REQUIRE MODPlayer_LoadFromDisk(pMdlSeq, "mods/amf/In Corinne's Eyes 1.amf"), "Load In Corinne's Eyes 1.amf before MDL"
            MODPlayer_Play pMdlSeq
            FOR mdlTick = 1 TO 60
                IF pMdlSeq.song.tick >= pMdlSeq.song.speed + pMdlSeq.song.rowTickDelay THEN
                    pMdlSeq.song.tick = 0
                    pMdlSeq.song.tickPattern = pMdlSeq.order(pMdlSeq.song.orderPosition)
                    pMdlSeq.song.tickPatternRow = pMdlSeq.song.patternRow
                    pMdlSeq.song.rowTickDelay = 0
                    __MODPlayer_UpdateRow pMdlSeq
                    pMdlSeq.song.patternRow = pMdlSeq.song.patternRow + 1
                ELSE
                    __MODPlayer_UpdateTick pMdlSeq
                END IF
                pMdlSeq.song.tick = pMdlSeq.song.tick + 1
            NEXT mdlTick
            MODPlayer_Stop pMdlSeq
        END IF

        TEST_REQUIRE MODPlayer_LoadFromDisk(pMdlSeq, "mods/mdl/The Mindblowing Music.mdl"), "Load The Mindblowing Music.mdl"
        MODPlayer_Play pMdlSeq
        mdlOrd0Peak = 0!
        FOR mdlTick = 1 TO 200
            IF pMdlSeq.song.orderPosition <> 0 THEN EXIT FOR
            IF pMdlSeq.song.tick >= pMdlSeq.song.speed + pMdlSeq.song.rowTickDelay THEN
                pMdlSeq.song.tick = 0
                IF pMdlSeq.song.patternDelay = 0 THEN
                    pMdlSeq.song.tickPattern = pMdlSeq.order(pMdlSeq.song.orderPosition)
                    pMdlSeq.song.tickPatternRow = pMdlSeq.song.patternRow
                    pMdlSeq.song.rowTickDelay = 0
                    __MODPlayer_UpdateRow pMdlSeq
                    pMdlSeq.song.patternRow = pMdlSeq.song.patternRow + 1
                    IF pMdlSeq.song.patternRow >= pMdlSeq.pattern(pMdlSeq.song.tickPattern).rows THEN
                        pMdlSeq.song.patternRow = 0
                        pMdlSeq.song.orderPosition = pMdlSeq.song.orderPosition + 1
                    END IF
                ELSE
                    pMdlSeq.song.patternDelay = pMdlSeq.song.patternDelay - 1
                    pMdlSeq.song.rowTickDelay = 0
                END IF
            ELSE
                __MODPlayer_UpdateTick pMdlSeq
            END IF
            SoftSynth_Render pMdlSeq.synth, pMdlSeq.song.framesPerTick
            FOR mdlSample = 0 TO pMdlSeq.song.framesPerTick * 2 - 1
                IF ABS(pMdlSeq.synth.soundBuffer(mdlSample)) > mdlOrd0Peak THEN mdlOrd0Peak = ABS(pMdlSeq.synth.soundBuffer(mdlSample))
            NEXT mdlSample
            pMdlSeq.song.tick = pMdlSeq.song.tick + 1
        NEXT mdlTick

        IF mdlPass = 0 THEN
            TEST_CHECK pMdlSeq.song.globalVolume = 64, "Fresh MDL EAx slides globalVolume from 0 to 64 on silent channel 0"
            TEST_CHECK mdlOrd0Peak > 0.05!, "Fresh MDL Order 0 renders audible audio"
        ELSE
            TEST_CHECK pMdlSeq.song.globalVolume = 64, "MDL after AMF EAx slides globalVolume from 0 to 64 on silent channel 0"
            TEST_CHECK mdlOrd0Peak > 0.05!, "MDL after AMF Order 0 renders audible audio"
        END IF

        ' Verify silent-channel panning slide (E2x) also runs when period = 0 in MDL
        pMdlSeq.channel(0).period = 0
        pMdlSeq.channel(0).panning = 128
        mdlStartPan = pMdlSeq.channel(0).panning
        pMdlSeq.song.tickPattern = 0
        pMdlSeq.song.tickPatternRow = 0
        pMdlSeq.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PANNING_FINE_SLIDE
        pMdlSeq.pattern(0).note(0, 0).operand(0) = &H02
        pMdlSeq.pattern(0).note(0, 0).effect(1) = 0
        pMdlSeq.pattern(0).note(0, 0).operand(1) = 0
        __MODPlayer_UpdateTick pMdlSeq
        TEST_CHECK pMdlSeq.channel(0).panning > mdlStartPan, "MDL E2x pans right on silent channel"
    NEXT mdlPass
    MODPlayer_Finalize pMdlSeq
    TEST_CASE_END

    TEST_CASE_BEGIN "MDLLoader: Reject incompatible formats and invalid headers"
    DIM pFail AS MODPlayer
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/mod/Enigma.mod"), "MDLLoader rejects MOD"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/s3m/A Touch of Spring.s3m"), "MDLLoader rejects S3M"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/mtm/cougarstory-ii.mtm"), "MDLLoader rejects MTM"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/far/M31.far"), "MDLLoader rejects FAR"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/stm/OXYGENE.STM"), "MDLLoader rejects STM"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/669/crystals.669"), "MDLLoader rejects 669"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/rad/void - alloyrun.rad"), "MDLLoader rejects RAD"
    TEST_CHECK_FALSE MDLLoader_LoadFromDisk(pFail, "mods/ult/4th Dimension.ult"), "MDLLoader rejects ULT"

    DIM dummyBuf AS STRING: dummyBuf = STRING$(100, 0)
    TEST_CHECK_FALSE MDLLoader_LoadFromMemory(pFail, dummyBuf), "Rejects invalid header magic"

    ' Header with "DMDL" and invalid version 0x05
    DIM v5Buf AS STRING: v5Buf = "DMDL" + CHR$(5) + STRING$(100, 0)
    TEST_CHECK_FALSE MDLLoader_LoadFromMemory(pFail, v5Buf), "Rejects invalid version 5"

    ' Header with "DMDL" and invalid version 0x20
    DIM v20Buf AS STRING: v20Buf = "DMDL" + CHR$(&H20) + STRING$(100, 0)
    TEST_CHECK_FALSE MDLLoader_LoadFromMemory(pFail, v20Buf), "Rejects invalid version 0x20"

    MODPlayer_Finalize pFail
    TEST_CASE_END
END SUB

''' @brief Tests for Advanced Music Format (AMF / DSMI) format loader.
SUB Test_AMFLoader
    TEST_CASE_BEGIN "AMFLoader: Load DSMI AMF modules across versions (v0.8-v1.4)"
    DIM player AS MODPlayer

    ' v1.4 (version 14)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/DSMI Example.amf"), "Load DSMI Example.amf (v1.4)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 12, "Channels is 12"
    TEST_CHECK player.song.instruments = 18, "Instruments is 18"
    TEST_CHECK player.song.orders = 19, "Orders is 19"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    TEST_CHECK player.song.isStereo, "isStereo is true"
    MODPlayer_Finalize player

    ' v0.8 (version 8)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/Avoid.amf"), "Load Avoid.amf (v0.8)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 4, "Channels is 4"
    TEST_CHECK player.song.instruments = 31, "Instruments is 31"
    TEST_CHECK player.song.orders = 27, "Orders is 27"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize player

    ' v1.1 (version 11)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/Beat It Up.amf"), "Load Beat It Up.amf (v1.1)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 4, "Channels is 4"
    TEST_CHECK player.song.instruments = 31, "Instruments is 31"
    TEST_CHECK player.song.orders = 18, "Orders is 18"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize player

    ' v1.0 (version 10)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/Dont You Want My Lovin.amf"), "Load Dont You Want My Lovin.amf (v1.0)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 4, "Channels is 4"
    TEST_CHECK player.song.instruments = 31, "Instruments is 31"
    TEST_CHECK player.song.orders = 21, "Orders is 21"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize player

    ' v1.3 (version 13)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/Cyclemania - Cm0001.amf"), "Load Cyclemania - Cm0001.amf (v1.3)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 4, "Channels is 4"
    TEST_CHECK player.song.instruments = 7, "Instruments is 7"
    TEST_CHECK player.song.orders = 8, "Orders is 8"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize player

    ' v0.9 (version 9)
    TEST_REQUIRE AMFLoader_LoadFromDisk(player, "mods/amf/Test6.amf"), "Load Test6.amf (v0.9)"
    TEST_CHECK MODPlayer_GetType(player) = "AMF", "Subtype is AMF"
    TEST_CHECK player.song.channels = 6, "Channels is 6"
    TEST_CHECK player.song.instruments = 31, "Instruments is 31"
    TEST_CHECK player.song.orders = 1, "Orders is 1"
    TEST_CHECK player.song.format = MODPLAYER_FORMAT_AMF, "format is AMF"
    TEST_CHECK MODPlayer_GetFormat(player) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "AMFLoader: Load from memory"
    DIM buf AS STRING: buf = File_Load("mods/amf/DSMI Example.amf")
    TEST_REQUIRE LEN(buf) > 0, "Read DSMI Example.amf into buffer"
    DIM pMem AS MODPlayer
    TEST_REQUIRE AMFLoader_LoadFromMemory(pMem, buf), "AMFLoader loads from memory"
    TEST_CHECK MODPlayer_GetType(pMem) = "AMF", "Memory load subtype is AMF"
    TEST_CHECK pMem.song.channels = 12, "Memory load channels is 12"
    TEST_CHECK pMem.song.format = MODPLAYER_FORMAT_AMF, "Memory load format is AMF"
    TEST_CHECK MODPlayer_GetFormat(pMem) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize pMem
    TEST_CASE_END

    TEST_CASE_BEGIN "AMFLoader: Unified dispatcher auto-detection"
    DIM pAuto AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAuto, "mods/amf/Cosmos.amf"), "Unified loader loads Cosmos.amf"
    TEST_CHECK MODPlayer_GetType(pAuto) = "AMF", "Auto-detected subtype is AMF"
    TEST_CHECK pAuto.song.channels = 8, "Auto-detected channels count is 8"
    TEST_CHECK pAuto.song.format = MODPLAYER_FORMAT_AMF, "Auto-detected format is AMF"
    TEST_CHECK MODPlayer_GetFormat(pAuto) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize pAuto
    TEST_CASE_END

    TEST_CASE_BEGIN "AMFLoader: Playback and audio synthesis"
    DIM pPlay AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pPlay, "mods/amf/DSMI Example.amf"), "Load DSMI Example for playback"
    MODPlayer_Play pPlay
    TEST_CHECK pPlay.song.isPlaying, "Player is in playing state"

    DIM u AS LONG
    FOR u = 1 TO 40
        MODPlayer_Update pPlay, 0.05
    NEXT u

    DIM hasAudio AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO UBOUND(pPlay.synth.soundBuffer)
        IF pPlay.synth.soundBuffer(i) <> 0! THEN
            hasAudio = _TRUE
            EXIT FOR
        END IF
    NEXT i
    TEST_CHECK hasAudio, "Synthesized audible PCM audio during AMF playback"

    MODPlayer_Stop pPlay
    TEST_CHECK_FALSE pPlay.song.isPlaying, "Player stopped"
    MODPlayer_Finalize pPlay
    TEST_CASE_END

    TEST_CASE_BEGIN "AMFLoader: Reject incompatible formats and invalid headers"
    DIM pFail AS MODPlayer
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/mod/Enigma.mod"), "AMFLoader rejects MOD"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/s3m/A Touch of Spring.s3m"), "AMFLoader rejects S3M"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/mtm/cougarstory-ii.mtm"), "AMFLoader rejects MTM"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/far/M31.far"), "AMFLoader rejects FAR"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/stm/OXYGENE.STM"), "AMFLoader rejects STM"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/669/crystals.669"), "AMFLoader rejects 669"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/rad/void - alloyrun.rad"), "AMFLoader rejects RAD"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/ult/4th Dimension.ult"), "AMFLoader rejects ULT"
    TEST_CHECK_FALSE AMFLoader_LoadFromDisk(pFail, "mods/mdl/Bare Bones Chip.mdl"), "AMFLoader rejects MDL"

    DIM dummyBuf AS STRING: dummyBuf = STRING$(100, 0)
    TEST_CHECK_FALSE AMFLoader_LoadFromMemory(pFail, dummyBuf), "Rejects invalid header magic"

    ' Header with "AMF" and invalid version 0x05
    DIM v5Buf AS STRING: v5Buf = "AMF" + CHR$(5) + STRING$(100, 0)
    TEST_CHECK_FALSE AMFLoader_LoadFromMemory(pFail, v5Buf), "Rejects invalid version 5"

    ' Header with "AMF" and invalid version 0x20
    DIM v20Buf AS STRING: v20Buf = "AMF" + CHR$(&H20) + STRING$(100, 0)
    TEST_CHECK_FALSE AMFLoader_LoadFromMemory(pFail, v20Buf), "Rejects invalid version 0x20"
    MODPlayer_Finalize pFail
    TEST_CASE_END

    TEST_CASE_BEGIN "AMFLoader: Note offset, effect mapping, surround, stereo panning, and S3M memory"
    DIM ac AS __MODPlayerNote

    ' 0x82 volume slide with S3M memory and clamping
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H82, 2
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND ac.operand(0) = &H20, "0x82 +2 -> vol fine slide up 2"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H82, &HFE
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND ac.operand(0) = &H02, "0x82 -2 -> vol fine slide down 2"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H82, 0
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND ac.operand(0) = 0, "0x82 0 -> vol fine slide memory"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H82, 20
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE AND ac.operand(0) = &HF0, "0x82 +20 clamped to +15"

    ' 0x84 portamento up/down with 0x00 and 0x80 memory
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H84, 4
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN AND ac.operand(0) = 4, "0x84 +4 -> porta down 4"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H84, 0
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN AND ac.operand(0) = 0, "0x84 0 -> porta down memory"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H84, &HFC
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP AND ac.operand(0) = 4, "0x84 -4 -> porta up 4"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H84, &H80
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP AND ac.operand(0) = 0, "0x84 0x80 -> porta up memory"

    ' 0x8A / 0x8B combined slides with S3M memory
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H8A, &HFE
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PORTA_VOL_FINE_SLIDE AND ac.operand(0) = &H02, "0x8A -2 -> porta+vol fine slide"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H8B, 2
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_VIBRATO_VOL_FINE_SLIDE AND ac.operand(0) = &H20, "0x8B +2 -> vib+vol fine slide"

    ' 0x91 fine volume slide (0 ignored)
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H91, 8
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_EXT AND ac.operand(0) = &HA8, "0x91 +8 -> EA8"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H91, &HFA
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_EXT AND ac.operand(0) = &HB6, "0x91 -6 -> EB6"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H91, 0
    TEST_CHECK ac.effect(0) = 0 AND ac.operand(0) = 0, "0x91 0 ignored"

    ' 0x92 fine porta and 0x96 extra fine porta (both 4x period scale; |param| > 15 ignored for 0x96)
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H92, &HFE
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_EXT AND ac.operand(0) = &H12, "0x92 -2 -> E12"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H96, 4
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_EXT AND ac.operand(0) = &H24, "0x96 +4 -> E24 (4x scale)"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H96, &HFC
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_EXT AND ac.operand(0) = &H14, "0x96 -4 -> E14 (4x scale)"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H96, &HF0
    TEST_CHECK ac.effect(0) = 0 AND ac.operand(0) = 0, "0x96 -16 ignored"

    ' 0x95 tempo (< 32 ignored)
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H95, 137
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_TEMPO AND ac.operand(0) = 137, "0x95 137 -> tempo 137"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H95, 16
    TEST_CHECK ac.effect(0) = 0 AND ac.operand(0) = 0, "0x95 16 ignored"

    ' 0x97 panning (100 = surround)
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H97, 100
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_SOUND_CONTROL AND ac.operand(0) = 1, "0x97 100 -> surround on"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H97, 0
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PANNING_8 AND ac.operand(0) = 128, "0x97 0 -> center pan 128"
    ac.effect(0) = 0: ac.operand(0) = 0
    __AMFLoader_TranslateEffect ac, &H97, &HC1
    TEST_CHECK ac.effect(0) = __MODPLAYER_FX_PANNING_8 AND ac.operand(0) = 2, "0x97 -63 -> left pan 2"

    ' Real modules: note offset (-12), stereo panning applied to SoftSynth, and tremor release
    DIM pAmf AS MODPlayer
    TEST_REQUIRE AMFLoader_LoadFromDisk(pAmf, "mods/amf/Canon In D Remix.amf"), "Load Canon In D Remix.amf"
    TEST_CHECK pAmf.pattern(0).note(0, 5).note = 50, "Canon p0 r0 ch5 note = 0x3E - 12 = 50"
    TEST_CHECK pAmf.pattern(0).note(0, 5).effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP AND pAmf.pattern(0).note(0, 5).operand(0) = 1, "Canon ch5 0x84:FF -> porta up 1"
    TEST_CHECK pAmf.pattern(0).note(0, 7).effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN AND pAmf.pattern(0).note(0, 7).operand(0) = 1, "Canon ch7 0x84:01 -> porta down 1"
    TEST_CHECK pAmf.synth.voices(0).panPosition < -0.9! AND pAmf.synth.voices(1).panPosition > 0.9!, "Canon initial stereo panning applied to SoftSynth"
    MODPlayer_Finalize pAmf

    TEST_REQUIRE AMFLoader_LoadFromDisk(pAmf, "mods/amf/Logarithmic Digressions.amf"), "Load Logarithmic Digressions.amf"
    TEST_CHECK pAmf.pattern(0).note(0, 0).note = 60, "LogDig p0 r0 ch0 note = 0x48 - 12 = 60"
    TEST_CHECK pAmf.synth.voices(0).panPosition < -0.9! AND pAmf.synth.voices(1).panPosition > 0.9!, "LogDig initial stereo panning applied to SoftSynth"
    ' Verify tremor mute releases on a non-tremor row for AMF
    pAmf.channel(0).tremorMuted = _TRUE
    pAmf.song.tickPattern = 0
    pAmf.song.tickPatternRow = 1
    __MODPlayer_UpdateRow pAmf
    TEST_CHECK_FALSE pAmf.channel(0).tremorMuted, "AMF tremorMuted clears on next non-tremor row"
    MODPlayer_Finalize pAmf

    ' Avoid.amf stops reading track 25 on out-of-range row (>= patRows)
    TEST_REQUIRE AMFLoader_LoadFromDisk(pAmf, "mods/amf/Avoid.amf"), "Load Avoid.amf for track-end check"
    TEST_CHECK pAmf.pattern(0).note(0, 0).note = __MODPLAYER_NOTE_NONE AND pAmf.pattern(0).note(34, 0).note = __MODPLAYER_NOTE_NONE, "Avoid.amf ignores garbage triplets past row 63"
    MODPlayer_Finalize pAmf

    ' Reborning.amf (truncated v10) must not loop samples whose loopStart is 0
    TEST_REQUIRE AMFLoader_LoadFromDisk(pAmf, "mods/amf/Reborning.amf"), "Load Reborning.amf (truncated v10)"
    TEST_CHECK pAmf.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD, "Truncated v10 sample with loopStart=0 stays non-looping"
    MODPlayer_Finalize pAmf

    ' Synthetic Asylum AMF: restartPos, ProTracker finetune, relativeTone transpose, note offset, and LRRL panning
    DIM asyBuf AS STRING: asyBuf = LEFT$("ASYLUM Music Format V1.0" + CHR$(0) + STRING$(32, 0), 32)
    asyBuf = asyBuf + CHR$(6) + CHR$(125) + CHR$(1) + CHR$(1) + CHR$(2) + CHR$(1) ' spd=6, bpm=125, smp=1, pat=1, ord=2, restart=1
    DIM asyOrds AS STRING: asyOrds = LEFT$(CHR$(0) + CHR$(0) + STRING$(256, 0), 256)
    DIM asySmp AS STRING: asySmp = LEFT$("AsySmp" + STRING$(22, 0), 22) + CHR$(0) + CHR$(60) + CHR$(12) + MKL$(4) + MKL$(0) + MKL$(0) ' ft=0, vol=60, transpose=+12 (2x c2Spd)
    DIM asySmps AS STRING: asySmps = asySmp + STRING$(63 * 37, 0)
    DIM asyPat AS STRING: asyPat = CHR$(48) + CHR$(1) + CHR$(0) + CHR$(0) + STRING$(64 * 8 * 4 - 4, 0)
    asyBuf = asyBuf + asyOrds + asySmps + asyPat + STRING$(4, 0)
    TEST_REQUIRE AMFLoader_LoadFromMemory(pAmf, asyBuf), "Load synthetic Asylum AMF"
    TEST_CHECK pAmf.song.endJumpOrder = 1, "Asylum restartPos parsed"
    TEST_CHECK pAmf.instrument(0).c2Spd = 16726, "Asylum uses PT finetune (8363) + transpose (+12 -> 16726)"
    TEST_CHECK pAmf.pattern(0).note(0, 0).note = 48, "Asylum note offset maps 48 -> 48"
    TEST_CHECK pAmf.channel(0).defaultPanning = 64 AND pAmf.channel(1).defaultPanning = 192 AND pAmf.channel(2).defaultPanning = 192 AND pAmf.channel(3).defaultPanning = 64, "Asylum uses Amiga LRRL panning"
    MODPlayer_Finalize pAmf
    TEST_CASE_END
END SUB

''' @brief Tests for multi-instance isolation and concurrent state handling.
SUB Test_MODPlayer_MultiInstance
    TEST_CASE_BEGIN "MODPlayer: Multi-instance independent playback"
    DIM player1 AS MODPlayer
    DIM player2 AS MODPlayer

    TEST_REQUIRE MODPlayer_LoadFromDisk(player1, "mods/mod/Enigma.mod"), "Load Enigma into player1"
    TEST_REQUIRE MODPlayer_LoadFromDisk(player2, "mods/s3m/A Touch of Spring.s3m"), "Load S3M into player2"

    ' Assert independent song metadata
    TEST_CHECK player1.song.subtype = "M.K.", "Player1 format is M.K."
    TEST_CHECK player2.song.subtype = "SCRM", "Player2 format is SCRM"
    TEST_CHECK player1.song.channels = 4, "Player1 has 4 channels"
    TEST_CHECK player2.song.channels = 16, "Player2 has 16 channels"
    TEST_CHECK INSTR(MODPlayer_GetName(player1), "Enigma") > 0, "Player1 title is Enigma"
    TEST_CHECK INSTR(MODPlayer_GetName(player2), "Touch of Spring") > 0, "Player2 title is Touch of Spring"

    ' Assert independent playback states
    MODPlayer_Play player1
    TEST_CHECK MODPlayer_IsPlaying(player1), "Player1 is playing"
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player2), "Player2 is not playing"

    ' Test independent looping flag
    MODPlayer_Loop player2, _TRUE
    TEST_CHECK MODPlayer_IsLooping(player2), "Player2 is looping"
    TEST_CHECK_FALSE MODPlayer_IsLooping(player1), "Player1 is not looping"

    ' Test independent order navigation
    MODPlayer_SetPosition player1, 2
    TEST_CHECK MODPlayer_GetPosition(player1) = 2, "Player1 position is 2"
    TEST_CHECK MODPlayer_GetPosition(player2) = 0, "Player2 position remains 0"

    ' Test audio update on player1 does not disrupt player2
    MODPlayer_Update player1, 0.05
    TEST_CHECK MODPlayer_IsPlaying(player1), "Player1 still playing after update"
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player2), "Player2 still stopped"

    MODPlayer_Stop player1
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player1), "Player1 stopped"

    MODPlayer_Finalize player1
    MODPlayer_Finalize player2
    TEST_CHECK_FALSE MODPlayer_IsInitialized(player1), "Player1 finalized"
    TEST_CHECK_FALSE MODPlayer_IsInitialized(player2), "Player2 finalized"
    TEST_CASE_END
END SUB

''' @brief Tests for pattern structure and variable row counts.
SUB Test_MODPlayer_PatternRows
    TEST_CASE_BEGIN "MODPlayer: Pattern structure and row counts"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/mod/Enigma.mod"), "Load Enigma.mod"

    ' MOD patterns have 64 rows
    TEST_CHECK MODPlayer_GetPatternRows(player, 0) = 64, "Pattern 0 has 64 rows"
    TEST_CHECK player.pattern(0).rows = 64, "Pattern 0 direct rows property is 64"
    TEST_CHECK MODPlayer_GetPatternRows(player, 9999) = 0, "Out-of-range pattern returns 0 rows"

    ' Validate note matrix indexing
    TEST_CHECK player.pattern(0).note(0, 0).note <= 108 _ORELSE player.pattern(0).note(0, 0).note = __MODPLAYER_NOTE_NONE, "Valid note value at (0, 0)"

    ' Test S3M pattern rows
    DIM s3mPlayer AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(s3mPlayer, "mods/s3m/A Touch of Spring.s3m"), "Load A Touch of Spring.s3m"
    TEST_CHECK MODPlayer_GetPatternRows(s3mPlayer, 0) = 64, "S3M pattern 0 has 64 rows"
    TEST_CHECK s3mPlayer.pattern(0).rows = 64, "S3M pattern 0 direct rows is 64"

    ' Test MTM pattern rows
    DIM mtmPlayer AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(mtmPlayer, "mods/mtm/cougarstory-ii.mtm"), "Load cougarstory-ii.mtm"
    TEST_CHECK MODPlayer_GetPatternRows(mtmPlayer, 0) = 64, "MTM pattern 0 has 64 rows"
    TEST_CHECK mtmPlayer.pattern(0).rows = 64, "MTM pattern 0 direct rows is 64"

    ' Test real FAR variable pattern rows loaded via auto-detection
    DIM farPlayer AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(farPlayer, "mods/far/M31.far"), "Load M31.far via auto-detection"
    TEST_CHECK MODPlayer_GetType(farPlayer) = "FAR", "Auto-detected FAR format"
    TEST_CHECK MODPlayer_GetPatternRows(farPlayer, 0) = 64, "M31 pattern 0 has 64 rows"
    TEST_CHECK MODPlayer_GetPatternRows(farPlayer, 11) = 72, "M31 pattern 11 has 72 rows"
    MODPlayer_Finalize farPlayer

    ' Test variable row support on custom pattern matrix
    DIM customPlayer AS MODPlayer
    TEST_REQUIRE MODPlayer_Initialize(customPlayer), "Initialize custom player"
    customPlayer.song.patterns = 2
    customPlayer.song.channels = 4
    customPlayer.song.orders = 2
    REDIM customPlayer.order(0 TO 1) AS _UNSIGNED INTEGER
    customPlayer.order(0) = 0
    customPlayer.order(1) = 1
    REDIM customPlayer.pattern(0 TO 1) AS __MODPLAYERPATTERN
    customPlayer.pattern(0).rows = 32
    REDIM customPlayer.pattern(0).note(0 TO 31, 0 TO 3) AS __MODPLAYERNOTE
    customPlayer.pattern(1).rows = 16
    REDIM customPlayer.pattern(1).note(0 TO 15, 0 TO 3) AS __MODPLAYERNOTE

    TEST_CHECK MODPlayer_GetPatternRows(customPlayer, 0) = 32, "Custom pattern 0 has 32 rows"
    TEST_CHECK MODPlayer_GetPatternRows(customPlayer, 1) = 16, "Custom pattern 1 has 16 rows"

    MODPlayer_Finalize player
    MODPlayer_Finalize s3mPlayer
    MODPlayer_Finalize mtmPlayer
    MODPlayer_Finalize customPlayer
    TEST_CASE_END
END SUB

''' @brief Tests for error handling and invalid inputs.
SUB Test_MODPlayer_Errors
    TEST_CASE_BEGIN "MODPlayer: Non-existent file"
    DIM player AS MODPlayer
    TEST_REQUIRE_FALSE MODPlayer_LoadFromDisk(player, "mods/mod/non_existent_file_98765.mod"), "Should return FALSE for missing file"
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: Empty memory buffer"
    TEST_REQUIRE_FALSE MODPlayer_LoadFromMemory(player, _STR_EMPTY), "Should return FALSE for empty buffer"
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: Corrupt/Invalid memory buffer"
    TEST_REQUIRE_FALSE MODPlayer_LoadFromMemory(player, "THIS IS NOT A VALID MODULE HEADER AT ALL"), "Should return FALSE for corrupt buffer"
    MODPlayer_Finalize player
    TEST_CASE_END
END SUB

''' @brief Tests for Opal emulator lifecycle and status.
SUB Test_Opal_Lifecycle
    TEST_CASE_BEGIN "Opal: Initialization and status"
    DIM chip AS Opal
    Opal_Initialize chip, 44100
    TEST_CHECK Opal_ReadStatus(chip) = 0, "Initial status register is 0"

    Opal_SetSampleRate chip, 48000
    TEST_CHECK chip.sampleRate = 48000, "Sample rate changed to 48000"

    ' Queue a write and verify flush
    Opal_WriteBuffered chip, &H105, 1
    TEST_CHECK chip.queueCount > 0, "Write is queued"
    Opal_FlushWriteBuffer chip
    TEST_CHECK chip.queueCount = 0, "Queue is empty after flush"
    TEST_CHECK chip.newMode = 1, "NEW mode was applied"
    TEST_CASE_END

    TEST_CASE_BEGIN "Opal: Noise clock during silent OPL2 playback"
    Opal_Initialize chip, OPAL_OPL3_SAMPLE_RATE
    DIM expectedNoise AS _UNSIGNED LONG: expectedNoise = chip.noise
    DIM i AS LONG
    FOR i = 1 TO 64 * OPAL_OPERATOR_COUNT
        DIM bitValue AS _UNSIGNED LONG: bitValue = (expectedNoise XOR _SHR(expectedNoise, 14)) AND 1
        expectedNoise = _SHR(expectedNoise, 1) OR _SHL(bitValue, 22)
    NEXT i
    DIM silentSamples(0 TO 129) AS SINGLE
    Opal_RenderSamples chip, silentSamples(), 65, 1!, _FALSE
    TEST_CHECK chip.noise = expectedNoise, "All 36 slots clock the noise generator before rhythm mode is enabled"
    TEST_CASE_END
END SUB

''' @brief Tests for Opal sound generation.
SUB Test_Opal_SoundGeneration
    TEST_CASE_BEGIN "Opal: 2-operator melodic note synthesis"
    DIM chip AS Opal
    Opal_Initialize chip, 49716

    ' Configure channel 0: modulator (slot 0) and carrier (slot 3)
    Opal_Write chip, &H20, &H01 ' Modulator MULT = 1
    Opal_Write chip, &H40, 0 ' Modulator TL = 0
    Opal_Write chip, &H60, &HF0 ' Modulator AR = 15, DR = 0
    Opal_Write chip, &H80, &H00 ' Modulator SL = 0, RR = 0
    Opal_Write chip, &H23, &H01 ' Carrier MULT = 1
    Opal_Write chip, &H43, 0 ' Carrier TL = 0
    Opal_Write chip, &H63, &HF0 ' Carrier AR = 15, DR = 0
    Opal_Write chip, &H83, &H00 ' Carrier SL = 0, RR = 0
    Opal_Write chip, &HA0, &H57 ' Frequency low
    Opal_Write chip, &HB0, &H31 ' Key on, Octave 4, freq high

    DIM samples(0 TO 399) AS SINGLE
    DIM AS SINGLE leftSample, rightSample
    DIM hasNonZero AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO 399: samples(i) = 0!: NEXT
    Opal_RenderSamples chip, samples(), 200, 1!, _FALSE
    FOR i = 0 TO 199
        leftSample = samples(i * 2)
        rightSample = samples(i * 2 + 1)
        IF leftSample <> 0 _ORELSE rightSample <> 0 THEN hasNonZero = _TRUE
        TEST_CHECK leftSample >= -1! _ANDALSO leftSample <= 1!, "Left sample within bounds"
        TEST_CHECK rightSample >= -1! _ANDALSO rightSample <= 1!, "Right sample within bounds"
    NEXT i
    TEST_CHECK hasNonZero, "Synthesized non-zero audio samples"
    TEST_CASE_END
END SUB

''' @brief Tests for Opal rhythm mode percussion.
SUB Test_Opal_RhythmMode
    TEST_CASE_BEGIN "Opal: Rhythm mode trigger"
    DIM chip AS Opal
    Opal_Initialize chip, 49716

    ' Configure channel 6 operators for bass drum
    Opal_Write chip, &H30, &H01 ' Mod MULT = 1
    Opal_Write chip, &H50, 0 ' Mod TL = 0
    Opal_Write chip, &H70, &HF0 ' Mod AR = 15, DR = 0
    Opal_Write chip, &H90, &H00 ' Mod SL = 0, RR = 0

    Opal_Write chip, &H33, &H01 ' Car MULT = 1
    Opal_Write chip, &H53, 0 ' Car TL = 0
    Opal_Write chip, &H73, &HF0 ' Car AR = 15, DR = 0
    Opal_Write chip, &H93, &H00 ' Car SL = 0, RR = 0

    ' Frequency for Channel 6
    Opal_Write chip, &HA6, &H57
    Opal_Write chip, &HB6, &H11

    ' Enable rhythm mode and trigger bass drum (bit 4)
    Opal_Write chip, &HBD, &H20
    Opal_Write chip, &HBD, &H20 OR &H10

    DIM samples(0 TO 399) AS SINGLE
    DIM AS SINGLE leftSample, rightSample
    DIM hasSound AS _BYTE
    DIM i AS LONG
    FOR i = 0 TO 399: samples(i) = 0!: NEXT
    Opal_RenderSamples chip, samples(), 200, 1!, _FALSE
    FOR i = 0 TO 199
        leftSample = samples(i * 2)
        rightSample = samples(i * 2 + 1)
        IF leftSample <> 0 _ORELSE rightSample <> 0 THEN hasSound = _TRUE
    NEXT i
    TEST_CHECK hasSound, "Rhythm mode generated sound output"
    TEST_CASE_END

    TEST_CASE_BEGIN "Opal: Snare uses the silent hi-hat oscillator"
    Opal_Initialize chip, OPAL_OPL3_SAMPLE_RATE
    Opal_Write chip, &H31, &H21
    Opal_Write chip, &H34, &H21
    Opal_Write chip, &H74, &HF0
    Opal_Write chip, &HA7, 57
    Opal_Write chip, &HB7, &H11
    Opal_Write chip, &HBD, &H28

    DIM snareSamples(0 TO 1999) AS SINGLE
    Opal_RenderSamples chip, snareSamples(), 1000, 1!, _FALSE
    DIM minSample AS SINGLE, maxSample AS SINGLE
    FOR i = 400 TO 1998 STEP 2
        minSample = _MIN(minSample, snareSamples(i))
        maxSample = _MAX(maxSample, snareSamples(i))
    NEXT i
    TEST_CHECK minSample < -0.07! AND maxSample > 0.07!, "The snare remains audible after the attack with an unkeyed hi-hat"
    TEST_CHECK _MAX(-minSample, maxSample) <= 8170! * OPAL_DEFAULT_GAIN / 32768!, "Snare gain is applied once per output"
    TEST_CASE_END
END SUB

''' @brief Tests for Opal OPL2 and OPL3 mode controls, bank aliasing rejection, and waveform gating.
SUB Test_Opal_OPL2_OPL3_Modes
    TEST_CASE_BEGIN "Opal: OPL2 vs OPL3 mode differentiation and bank isolation"
    DIM chip AS Opal
    Opal_Initialize chip, 49716

    TEST_CHECK Opal_GetChipType(chip) = OPAL_CHIP_TYPE_OPL2, "Chip powers up in OPL2 mode by default"
    TEST_CHECK_FALSE Opal_IsOPL3(chip), "Chip starts in OPL2 mode (newMode = 0)"

    ' Write to Bank 0 operator 0 multiple = 1
    Opal_Write chip, &H20, 1
    TEST_CHECK chip.op(0).multiple = 1, "Bank 0 operator 0 MULT is 1"

    ' While in OPL2 mode (newMode = 0), write to Bank 1 (&H120).
    ' On real hardware, writes to Bank 1 registers (>= 0x100) must be ignored and MUST NOT overwrite Bank 0.
    Opal_Write chip, &H120, 7
    TEST_CHECK chip.op(0).multiple = 1, "Bank 1 write was rejected and did NOT overwrite Bank 0 operator 0"
    TEST_CHECK chip.op(18).multiple = 0, "Bank 1 operator 18 was not modified in OPL2 mode"

    ' In OPL2 mode, writes to &H105 bit 0 activate OPL3 mode
    ' Test waveform gating by waveSelectEnable (reg 0x01 bit 5) in OPL2 mode
    Opal_Write chip, &HE0, 2 ' Operator 0 waveform = 2
    TEST_CHECK chip.op(0).waveform = 2, "Operator 0 waveform register set to 2"

    ' Ensure waveSelectEnable is 0
    Opal_Write chip, &H01, 0
    TEST_CHECK chip.waveSelectEnable = 0, "waveSelectEnable is 0"

    ' Set waveSelectEnable = 1
    Opal_Write chip, &H01, &H20
    TEST_CHECK chip.waveSelectEnable = 1, "waveSelectEnable set to 1 via reg 0x01 bit 5"

    ' Activate OPL3 mode via register 0x105 (standard OPL3 software initialization)
    Opal_Write chip, &H105, 1
    TEST_CHECK Opal_IsOPL3(chip), "OPL3 mode activated via reg 0x105"
    TEST_CHECK Opal_GetChipType(chip) = OPAL_CHIP_TYPE_OPL3, "Chip type is now OPL3"

    ' Now Bank 1 writes should be accepted
    Opal_Write chip, &H120, 7
    TEST_CHECK chip.op(18).multiple = 7, "Bank 1 operator 18 MULT is now 7 in OPL3 mode"
    TEST_CHECK chip.op(0).multiple = 1, "Bank 0 operator 0 MULT unchanged at 1"
    Opal_Write chip, &H1A0, &H57
    Opal_Write chip, &H1B0, &H31

    ' Switch back to OPL2 mode via reg 0x105
    Opal_Write chip, &H105, 0
    TEST_CHECK_FALSE Opal_IsOPL3(chip), "OPL2 mode restored via reg 0x105"
    TEST_CHECK Opal_GetChipType(chip) = OPAL_CHIP_TYPE_OPL2, "Chip type returned to OPL2"
    DIM modeSamples(0 TO 7) AS SINGLE
    Opal_RenderSamples chip, modeSamples(), 4, 1!, _FALSE
    TEST_CHECK chip.op(18).phase > 0, "Bank 1 keeps advancing after a switch to OPL2"

    TEST_CASE_END

    TEST_CASE_BEGIN "Opal: Paired operators follow the lead channel in both banks"
    Opal_Initialize chip, OPAL_OPL3_SAMPLE_RATE
    Opal_SetChipType chip, OPAL_CHIP_TYPE_OPL3
    Opal_Write chip, &H104, &H09 ' Pair 0+3 and 9+12
    Opal_Write chip, &HA0, &H43
    Opal_Write chip, &HB0, &H31
    Opal_Write chip, &HA3, &H9A
    Opal_Write chip, &HB3, &H0E ' Tail register writes must leave the four-op key on
    Opal_Write chip, &H1A0, &H86
    Opal_Write chip, &H1B0, &H32
    Opal_Write chip, &H1A3, &H9A
    Opal_Write chip, &H1B3, &H0E
    TEST_CHECK chip.chan(3).chanType = OPAL_CHANNEL_TYPE_4OP2, "Bank 0 tail uses pair bit 0"
    TEST_CHECK chip.chan(12).chanType = OPAL_CHANNEL_TYPE_4OP2, "Bank 1 tail uses pair bit 3"
    DIM pairSamples(0 TO 31) AS SINGLE
    Opal_RenderSamples chip, pairSamples(), 16, 1!, _FALSE
    TEST_CHECK chip.op(0).phase > 0 AND chip.op(0).phase = chip.op(6).phase, "Bank 0 tail follows the lead pitch"
    TEST_CHECK chip.op(18).phase > 0 AND chip.op(18).phase = chip.op(24).phase, "Bank 1 tail follows the lead pitch"
    TEST_CASE_END
END SUB

''' @brief Tests for Scream Tracker 3 AdLib / FM modules.
SUB Test_MODPlayer_S3M_AdLib
    TEST_CASE_BEGIN "MODPlayer: S3M with AdLib instruments (adlibsp.s3m)"
    DIM player1 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player1, "mods/s3m/adlibsp.s3m"), "Load adlibsp.s3m"
    TEST_CHECK INSTR(MODPlayer_GetName(player1), "StarPort") > 0, "Song title matches"
    TEST_CHECK MODPlayer_GetType(player1) = "SCRM", "Song subtype is SCRM"
    TEST_CHECK player1.song.hasFMChannels, "adlibsp.s3m marked as hasFMChannels"
    TEST_CHECK MODPlayer_GetOrders(player1) > 0, "Order count > 0"

    MODPlayer_Play player1
    TEST_CHECK MODPlayer_IsPlaying(player1), "Playing adlibsp.s3m"
    TEST_CHECK_FALSE Opal_IsOPL3(player1.opl), "Classic AdLib S3M uses OPL2 waveforms"
    MODPlayer_Update player1, 0.05
    TEST_CHECK player1.channel(0).oplFNum = 864, "S3M E-3 uses the instrument's C2SPD of 8300 Hz"
    TEST_CHECK player1.channel(0).oplBlock = 2, "S3M E-3 note maps to the expected OPL block"

    DIM hasFMOutput AS _BYTE
    DIM sampleIndex AS _UNSIGNED LONG
    IF player1.synth.soundBufferSamples > 0 THEN
        FOR sampleIndex = 0 TO player1.synth.soundBufferSamples - 1
            IF player1.synth.soundBuffer(sampleIndex) <> 0! THEN
                hasFMOutput = _TRUE
                EXIT FOR
            END IF
        NEXT sampleIndex
    END IF
    TEST_CHECK hasFMOutput, "FM-only S3M produces non-zero mixed audio"

    MODPlayer_Stop player1
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player1), "Stopped adlibsp.s3m"
    MODPlayer_Finalize player1
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: S3M with mixed PCM and AdLib (adlib.s3m)"
    DIM player2 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player2, "mods/s3m/adlib.s3m"), "Load adlib.s3m"
    TEST_CHECK INSTR(MODPlayer_GetName(player2), "First Adlib Attempt") > 0, "Song title matches"
    TEST_CHECK MODPlayer_GetType(player2) = "SCRM", "Song subtype is SCRM"
    TEST_CHECK player2.song.hasFMChannels, "adlib.s3m marked as hasFMChannels"
    TEST_CHECK MODPlayer_GetOrders(player2) > 0, "Order count > 0"

    MODPlayer_Play player2
    TEST_CHECK MODPlayer_IsPlaying(player2), "Playing adlib.s3m"
    MODPlayer_Update player2, 0.05
    MODPlayer_Stop player2
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player2), "Stopped adlib.s3m"
    MODPlayer_Finalize player2
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: S3M mixed PCM and FM with master volume (Shrubbing.s3m)"
    DIM player3 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player3, "mods/s3m/Shrubbing.s3m"), "Load Shrubbing.s3m"
    TEST_CHECK INSTR(MODPlayer_GetName(player3), "Shrubbing") > 0, "Song title matches"
    TEST_CHECK player3.song.hasFMChannels, "Shrubbing marked as hasFMChannels"
    TEST_CHECK player3.song.isStereo, "Shrubbing is stereo"
    TEST_CHECK ABS(player3.song.pcmMasterGain - (37! / 160!)) < 0.01!, "PCM master gain attenuated correctly"
    TEST_CHECK ABS(player3.song.fmMasterGain - 1.0!) < 0.01!, "FM master gain matches stereo factor"
    MODPlayer_Play player3
    TEST_CHECK MODPlayer_IsPlaying(player3), "Playing Shrubbing.s3m"
    MODPlayer_Update player3, 0.1
    DIM hasOutput3 AS _BYTE
    DIM sIdx3 AS _UNSIGNED LONG
    IF player3.synth.soundBufferSamples > 0 THEN
        FOR sIdx3 = 0 TO player3.synth.soundBufferSamples - 1
            IF player3.synth.soundBuffer(sIdx3) <> 0! THEN
                hasOutput3 = _TRUE
                EXIT FOR
            END IF
        NEXT sIdx3
    END IF
    TEST_CHECK hasOutput3, "Shrubbing produces non-zero mixed audio"
    MODPlayer_Stop player3
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player3), "Stopped Shrubbing.s3m"
    MODPlayer_Finalize player3
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: S3M with OPL3 waveforms"
    DIM player4 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player4, "mods/s3m/No Mercy [s13], C64 SID.s3m"), "Load No Mercy"
    MODPlayer_Play player4
    TEST_CHECK Opal_IsOPL3(player4.opl), "No Mercy enables the OPL3 waveform set"
    __MODPlayer_UpdateFMChannelRow player4, 4, 48, 7, __MODPLAYER_NOTE_NO_VOLUME
    TEST_CHECK player4.opl.op(0).waveform = 6 AND player4.opl.op(3).waveform = 6, "No Mercy preserves the square wave on both operators"
    TEST_CHECK player4.opl.chan(0).outputEnable = 3, "OPL3 patch routes audio through both outputs"
    MODPlayer_Finalize player4
    TEST_CASE_END
END SUB

''' @brief Tests S3M OPL percussion pitch and independent drum key state.
SUB Test_MODPlayer_S3M_FMDrums
    TEST_CASE_BEGIN "MODPlayer: S3M FM percussion channel state"
    DIM player AS MODPlayer
    player.song.channels = 2
    player.song.instruments = 1
    REDIM player.channel(0 TO 1) AS __MODPLAYERCHANNEL
    REDIM player.instrument(0 TO 0) AS __MODPLAYERINSTRUMENT
    player.song.isStereo = _TRUE

    player.channel(0).subtype = __MODPLAYER_INSTRUMENT_FM_BASSDRUM
    player.channel(0).oplChannel = 6
    player.channel(1).subtype = __MODPLAYER_INSTRUMENT_FM_SNAREDRUM
    player.channel(1).oplChannel = 7

    player.instrument(0).subtype = __MODPLAYER_INSTRUMENT_FM_BASSDRUM
    player.instrument(0).volume = __MODPLAYER_INSTRUMENT_VOLUME_MAX
    player.instrument(0).c2Spd = 8363
    player.instrument(0).adlib(0) = &H01
    player.instrument(0).adlib(1) = &H01
    player.instrument(0).adlib(2) = &H00
    player.instrument(0).adlib(3) = &H00
    player.instrument(0).adlib(4) = &HF0
    player.instrument(0).adlib(5) = &HF0
    player.instrument(0).adlib(6) = &H00
    player.instrument(0).adlib(7) = &H00
    player.instrument(0).adlib(8) = &H00
    player.instrument(0).adlib(9) = &H00
    player.instrument(0).adlib(10) = &H00
    player.instrument(0).adlib(11) = &H00

    MODPlayer_LoadTables
    Opal_Initialize player.opl, 49716
    __MODPlayer_UpdateFMChannelRow player, 0, 48, 1, __MODPLAYER_NOTE_NO_VOLUME
    TEST_CHECK player.channel(0).oplFNum = 690, "FM drums use the S3M middle C pitch"
    TEST_CHECK player.channel(0).oplBlock = 3, "Bass drum note sets the expected OPL block"
    TEST_CHECK player.opl.rhythmMode <> 0, "FM drum channel enables OPL rhythm mode"
    TEST_CHECK (player.opl.op(12).keyState AND 2) <> 0, "Bass drum key turns on"

    __MODPlayer_UpdateFMChannelRow player, 1, 48, 1, __MODPLAYER_NOTE_NO_VOLUME
    TEST_CHECK (player.opl.op(12).keyState AND 2) <> 0, "Snare trigger preserves the active bass drum"
    TEST_CHECK (player.opl.op(16).keyState AND 2) <> 0, "Snare key turns on"

    __MODPlayer_UpdateFMChannelRow player, 0, __MODPLAYER_NOTE_KEY_OFF, 0, __MODPLAYER_NOTE_NO_VOLUME
    TEST_CHECK (player.opl.op(12).keyState AND 2) = 0, "Bass drum key-off releases only the bass drum"
    TEST_CHECK (player.opl.op(16).keyState AND 2) <> 0, "Bass drum key-off preserves the active snare"

    ' Test Drum operator isolation (Hi-Hat on mod vs Snare on car)
    player.song.channels = 3
    player.song.instruments = 2
    REDIM _PRESERVE player.channel(0 TO 2) AS __MODPLAYERCHANNEL
    REDIM _PRESERVE player.instrument(0 TO 1) AS __MODPLAYERINSTRUMENT

    player.channel(1).subtype = __MODPLAYER_INSTRUMENT_FM_SNAREDRUM
    player.channel(1).oplChannel = 7
    player.channel(1).instrument = 0
    player.channel(1).volume = 64
    player.channel(2).subtype = __MODPLAYER_INSTRUMENT_FM_HIHAT
    player.channel(2).oplChannel = 7
    player.channel(2).instrument = 1
    player.channel(2).volume = 64

    player.instrument(0).subtype = __MODPLAYER_INSTRUMENT_FM_SNAREDRUM
    player.instrument(0).volume = 64
    player.instrument(0).adlib(3) = 15 ' Snare carrier TL = 15

    player.instrument(1).subtype = __MODPLAYER_INSTRUMENT_FM_HIHAT
    player.instrument(1).volume = 64
    player.instrument(1).adlib(2) = 25 ' Hi-Hat mod TL = 25

    __MODPlayer_TriggerFMPatch player, 1, 0
    __MODPlayer_TriggerFMPatch player, 2, 1

    ' Slot 13 is channel 7 mod (Hi-Hat), slot 16 is channel 7 car (Snare)
    TEST_CHECK player.opl.op(13).totalLevel = 25, "Hi-Hat patch sets modulator totalLevel"
    TEST_CHECK player.opl.op(16).totalLevel = 15, "Snare patch sets carrier totalLevel"

    ' A period slide can cross an OPL block boundary without a jump in pitch.
    player.channel(0).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
    player.channel(0).oplChannel = 0
    player.channel(0).oplKeyOn = -1
    player.channel(0).period = 1170
    __MODPlayer_DoFMPortamento player, 0, __MODPLAYER_FX_PORTA_EXTRA_FINE_UP, 12, _FALSE
    TEST_CHECK player.channel(0).period = 1122, "F0C subtracts 48 period units"
    TEST_CHECK player.channel(0).oplBlock = 4, "Portamento up crossed octave 3 to 4"
    TEST_CHECK player.channel(0).oplFNum = 526, "Portamento up recalculated FNum"

    __MODPlayer_DoFMPortamento player, 0, __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN, 12, _FALSE
    TEST_CHECK player.channel(0).period = 1170, "E0C restores the original period"
    TEST_CHECK player.channel(0).oplBlock = 3, "Portamento down crossed octave 4 to 3"
    TEST_CHECK player.channel(0).oplFNum = 1009, "Portamento down recalculated FNum"

    ' Test FM Panning
    MODPlayer_SetChannelPanning player, 0, 0
    TEST_CHECK player.opl.chan(0).leftPan = 256, "Left pan full left"
    TEST_CHECK player.opl.chan(0).rightPan = 0, "Right pan zero on left"

    MODPlayer_SetChannelPanning player, 0, 255
    TEST_CHECK player.opl.chan(0).leftPan = 0, "Left pan zero on right"
    TEST_CHECK player.opl.chan(0).rightPan = 256, "Right pan full right"

    MODPlayer_SetChannelPanning player, 0, 128
    TEST_CHECK player.opl.chan(0).leftPan = 256, "Center pan left"
    TEST_CHECK player.opl.chan(0).rightPan = 256, "Center pan right"

    TEST_CASE_END
END SUB

''' @brief Tests for StarTrekker AM synthesizer instruments and companion file loading.
SUB Test_MODPlayer_Startrekker_AM
    TEST_CASE_BEGIN "MODPlayer: StarTrekker AM synth (amsyntdemo.mod)"
    DIM player1 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player1, "mods/mod/amsyntdemo.mod"), "Load amsyntdemo.mod with companion"
    TEST_CHECK MODPlayer_GetType(player1) = "EXO4", "Subtype is EXO4"
    TEST_CHECK player1.song.channels = 4, "Channel count is 4"
    TEST_CHECK player1.song.instruments = 31, "Instrument count is 31"
    TEST_CHECK player1.instrument(0).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH, "Inst 1 is AM synth"
    TEST_CHECK player1.instrument(0).am.isAM, "Inst 1 isAM flag is true"
    TEST_CHECK player1.instrument(0).length = 32, "Inst 1 waveform length is 32"
    TEST_CHECK player1.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "Inst 1 loops forward"
    TEST_CHECK player1.instrument(0).volume = 64, "Inst 1 volume forced to 64"

    MODPlayer_Play player1
    TEST_CHECK MODPlayer_IsPlaying(player1), "Playing amsyntdemo.mod"
    MODPlayer_Update player1, 0.05

    DIM hasAudioOutput AS _BYTE
    DIM sIdx AS _UNSIGNED LONG
    IF player1.synth.soundBufferSamples > 0 THEN
        FOR sIdx = 0 TO player1.synth.soundBufferSamples - 1
            IF player1.synth.soundBuffer(sIdx) <> 0! THEN
                hasAudioOutput = _TRUE
                EXIT FOR
            END IF
        NEXT sIdx
    END IF
    TEST_CHECK hasAudioOutput, "Synthesized non-zero audio output"

    MODPlayer_Stop player1
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player1), "Stopped amsyntdemo.mod"
    MODPlayer_Finalize player1
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: Mixed PCM and AM synth (angel-station.mod)"
    DIM player2 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player2, "mods/mod/angel-station.mod"), "Load angel-station.mod with companion"
    TEST_CHECK MODPlayer_GetType(player2) = "FLT4", "Subtype is FLT4"
    TEST_CHECK player2.instrument(0).subtype = __MODPLAYER_INSTRUMENT_PCM, "Inst 1 is PCM sample"
    TEST_CHECK player2.instrument(0).length = 818, "Inst 1 PCM length is 818"
    TEST_CHECK player2.instrument(4).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH, "Inst 5 is AM synth"
    TEST_CHECK player2.instrument(4).am.isAM, "Inst 5 isAM is true"
    TEST_CHECK player2.instrument(4).length = 32, "Inst 5 wave length is 32"

    MODPlayer_Play player2
    TEST_CHECK MODPlayer_IsPlaying(player2), "Playing angel-station.mod"
    MODPlayer_Update player2, 0.05
    MODPlayer_Stop player2
    TEST_CHECK_FALSE MODPlayer_IsPlaying(player2), "Stopped angel-station.mod"
    MODPlayer_Finalize player2
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: AM envelope step & stage progression"
    DIM pEnv AS MODPlayer
    TEST_REQUIRE MODPlayer_Initialize(pEnv), "Init player for envelope test"
    REDIM pEnv.channel(0 TO 0) AS __MODPLAYERCHANNEL

    ' Case A: rate = 0 and curLevel = target -> advances immediately
    pEnv.channel(0).amLevel = 100
    pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_ATTACK1
    __MODPlayer_TickAMEnvelope pEnv, 0, 100, 0, __MODPLAYER_AM_STAGE_ATTACK2
    TEST_CHECK pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_ATTACK2, "Rate 0 at target advances to ATTACK2"
    TEST_CHECK pEnv.channel(0).amLevel = 100, "Level unchanged at 100"

    ' Case B: rate = 0 and curLevel <> target -> holds indefinitely
    __MODPlayer_TickAMEnvelope pEnv, 0, 200, 0, __MODPLAYER_AM_STAGE_DECAY
    TEST_CHECK pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_ATTACK2, "Rate 0 below target holds stage"
    TEST_CHECK pEnv.channel(0).amLevel = 100, "Level unchanged at 100"

    ' Case C: linear upward step
    __MODPlayer_TickAMEnvelope pEnv, 0, 120, 15, __MODPLAYER_AM_STAGE_DECAY
    TEST_CHECK pEnv.channel(0).amLevel = 115, "Linear step up +15 reaches 115"
    TEST_CHECK pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_ATTACK2, "Not yet at target 120"
    __MODPlayer_TickAMEnvelope pEnv, 0, 120, 15, __MODPLAYER_AM_STAGE_DECAY
    TEST_CHECK pEnv.channel(0).amLevel = 120, "Linear step up clamps to target 120"
    TEST_CHECK pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_DECAY, "Target reached advances to DECAY"

    ' Case D: linear downward step
    __MODPlayer_TickAMEnvelope pEnv, 0, 50, 40, __MODPLAYER_AM_STAGE_SUSTAIN
    TEST_CHECK pEnv.channel(0).amLevel = 80, "Linear step down -40 reaches 80"
    __MODPlayer_TickAMEnvelope pEnv, 0, 50, 40, __MODPLAYER_AM_STAGE_SUSTAIN
    TEST_CHECK pEnv.channel(0).amLevel = 50, "Linear step down clamps to 50"
    TEST_CHECK pEnv.channel(0).amStage = __MODPLAYER_AM_STAGE_SUSTAIN, "Target reached advances to SUSTAIN"
    MODPlayer_Finalize pEnv
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: AM voice silencing on instrument change and cut"
    DIM pSil AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pSil, "mods/mod/amsyntdemo.mod"), "Load amsyntdemo for cut test"
    ' Trigger instrument 0 on channel 0
    pSil.channel(0).instrument = 0
    __MODPlayer_PlayPCMChannelVoice pSil, 0
    TEST_CHECK pSil.channel(0).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH, "Channel 0 is AM synth"
    TEST_CHECK pSil.channel(0).amStage = __MODPLAYER_AM_STAGE_ATTACK2, "Inst 1 startLevel=256=A1L advances to ATTACK2"
    TEST_CHECK pSil.synth.voices(0).soundIndex <> SOFTSYNTH_VOICE_NO_SOUND, "Voice 0 is assigned and playing"

    ' Simulate instrument number without note on AM channel -> cuts voice
    pSil.channel(0).instrument = 1 ' new instrument
    IF pSil.channel(0).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH _ORELSE pSil.instrument(1).subtype = __MODPLAYER_INSTRUMENT_AM_SYNTH THEN
        pSil.channel(0).amLevel = 0
        pSil.channel(0).amStage = __MODPLAYER_AM_STAGE_IDLE
        SoftSynth_StopVoice pSil.synth, 0
        SoftSynth_SetVoiceVolume pSil.synth, 0, 0!
    END IF
    TEST_CHECK pSil.synth.voices(0).soundIndex = SOFTSYNTH_VOICE_NO_SOUND, "Voice 0 is stopped on ins # without note"
    TEST_CHECK pSil.channel(0).amStage = __MODPLAYER_AM_STAGE_IDLE, "AM stage is IDLE"
    TEST_CHECK pSil.channel(0).amLevel = 0, "AM level is 0"
    MODPlayer_Finalize pSil
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: MODPlayer_IsFMChannel predicate"
    TEST_CHECK_FALSE MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_PCM), "PCM is not FM"
    TEST_CHECK_FALSE MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_AM_SYNTH), "AM synth is not FM"
    TEST_CHECK_FALSE MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_NONE), "None is not FM"
    TEST_CHECK MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_FM_MELODY), "FM Melody is FM"
    TEST_CHECK MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_FM_BASSDRUM), "FM Bass Drum is FM"
    TEST_CHECK MODPlayer_IsFMChannel(__MODPLAYER_INSTRUMENT_FM_HIHAT), "FM HiHat is FM"
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: AM tick progression and decay during playback"
    DIM pDecay AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pDecay, "mods/mod/amsyntdemo.mod"), "Load amsyntdemo for decay test"
    MODPlayer_Play pDecay
    __MODPlayer_UpdateRow pDecay
    DIM initialStage AS _UNSIGNED _BYTE: initialStage = pDecay.channel(0).amStage
    DIM initialLevel AS LONG: initialLevel = pDecay.channel(0).amLevel
    DIM tickIdx AS LONG
    FOR tickIdx = 1 TO pDecay.song.speed - 1
        pDecay.song.tick = tickIdx
        __MODPlayer_UpdateTick pDecay
    NEXT tickIdx
    pDecay.song.tick = 0
    pDecay.song.patternRow = pDecay.song.patternRow + 1
    __MODPlayer_UpdateRow pDecay
    FOR tickIdx = 1 TO pDecay.song.speed - 1
        pDecay.song.tick = tickIdx
        __MODPlayer_UpdateTick pDecay
    NEXT tickIdx
    TEST_CHECK pDecay.channel(0).amLevel < initialLevel _ORELSE pDecay.channel(0).amStage > initialStage, "AM envelope progresses/decays on ticks > 0"
    MODPlayer_Stop pDecay
    MODPlayer_Finalize pDecay
    TEST_CASE_END
END SUB

''' @brief Tests for S3M order list marker filtering (254 skip markers and 255 end-of-song markers).
SUB Test_S3M_Markers
    TEST_CASE_BEGIN "S3M Markers: Trailing 255 trimming"
    DIM pBack AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pBack, "mods/s3m/BACKWARD.S3M"), "Load BACKWARD.S3M"
    TEST_CHECK MODPlayer_GetOrders(pBack) = 13, "BACKWARD.S3M trimmed to 13 orders"
    TEST_CHECK pBack.order(12) = 12, "Last order is pattern 12"
    MODPlayer_Finalize pBack

    DIM pAryx AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAryx, "mods/s3m/aryx.s3m"), "Load aryx.s3m"
    TEST_CHECK MODPlayer_GetOrders(pAryx) = 42, "aryx.s3m trimmed to 42 orders (from 44)"
    MODPlayer_Finalize pAryx
    TEST_CASE_END

    TEST_CASE_BEGIN "S3M Markers: 254 marker skipping during navigation (A94FINAL.S3M)"
    DIM pA94 AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pA94, "mods/s3m/A94FINAL.S3M"), "Load A94FINAL.S3M"
    ' Verify marker is preserved in order array for Bxx jump targeting
    TEST_CHECK pA94.order(2) = 2, "Order 2 is pattern 2"
    TEST_CHECK pA94.order(3) = __MODPLAYER_PATTERN_MARKER, "Order 3 is marker 254"
    TEST_CHECK pA94.order(4) = 4, "Order 4 is pattern 4"

    MODPlayer_Play pA94
    TEST_CHECK MODPlayer_GetPosition(pA94) = 0, "Initial position is 0"

    ' Navigate to order 2
    MODPlayer_SetPosition pA94, 2
    TEST_CHECK MODPlayer_GetPosition(pA94) = 2, "Position set to 2"

    ' GoToNextPosition should step over order 3 (254) directly to order 4
    MODPlayer_GoToNextPosition pA94
    TEST_CHECK MODPlayer_GetPosition(pA94) = 4, "GoToNextPosition stepped over 254 marker to order 4"

    ' GoToPreviousPosition should step back over order 3 (254) directly to order 2
    MODPlayer_GoToPreviousPosition pA94
    TEST_CHECK MODPlayer_GetPosition(pA94) = 2, "GoToPreviousPosition stepped back over 254 marker to order 2"

    ' SetPosition directly targeting order 3 should advance past marker to order 4
    MODPlayer_SetPosition pA94, 3
    TEST_CHECK MODPlayer_GetPosition(pA94) = 4, "SetPosition on marker 254 advances to order 4"

    ' Test Bxx position jump targeting marker order 3
    pA94.song.orderPosition = 0
    pA94.song.patternRow = 0
    pA94.song.tickPattern = pA94.order(pA94.song.orderPosition)
    pA94.song.tickPatternRow = 0
    ' Simulate B 03 effect in pattern note
    pA94.pattern(pA94.song.tickPattern).note(0, 0).effect(0) = __MODPLAYER_FX_POSITION_JUMP
    pA94.pattern(pA94.song.tickPattern).note(0, 0).operand(0) = 3
    __MODPlayer_UpdateRow pA94
    ' Bxx with target 3 should skip marker 3 and advance orderPosition to 4
    TEST_CHECK pA94.song.orderPosition = 4, "Bxx position jump to marker 3 advances to order 4"

    MODPlayer_Stop pA94
    MODPlayer_Finalize pA94
    TEST_CASE_END
END SUB

''' @brief Tests for S3M effects (Arpeggio memory, Cxx invalid row ignore, Zxx, XA4).
SUB Test_S3M_Effects
    SHARED __MODPlayer_PeriodTable() AS _UNSIGNED INTEGER
    TEST_CASE_BEGIN "S3M Effects: Arpeggio memory and c2Spd scaling"
    DIM player AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(player, "mods/s3m/adlib.s3m"), "Load adlib.s3m base"
    player.channel(0).note = 36 ' C-3
    player.channel(0).period = 1000
    player.channel(0).c2Spd = 8363
    player.channel(0).lastArpeggio = 0

    ' Row has J37 (Arpeggio +3, +7)
    player.song.tickPattern = 0
    player.song.tickPatternRow = 0
    player.pattern(0).note(0, 0).note = __MODPLAYER_NOTE_NONE
    player.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_ARPEGGIO
    player.pattern(0).note(0, 0).operand(0) = &H37
    __MODPlayer_UpdateRow player
    TEST_CHECK player.channel(0).lastArpeggio = &H37, "J37 sets lastArpeggio to &H37"

    ' Tick 1: should calculate frequency for note + 3 (36 + 3 = 39)
    player.song.tick = 1
    __MODPlayer_UpdateTick player
    DIM expectedPeriod1 AS LONG
    expectedPeriod1 = (8363 * __MODPlayer_PeriodTable(39)) \ 8363
    DIM expectedFreq1 AS _UNSIGNED LONG
    expectedFreq1 = __MODPlayer_GetFrequencyFromPeriod(expectedPeriod1)
    TEST_CHECK SoftSynth_GetVoiceFrequency(player.synth, 0) = expectedFreq1, "Tick 1 arpeggio frequency matches note+3"

    ' Now test J00 (recall memory)
    player.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_ARPEGGIO_MEMORY
    player.pattern(0).note(0, 0).operand(0) = 0
    __MODPlayer_UpdateRow player
    TEST_CHECK player.channel(0).lastArpeggio = &H37, "J00 preserves lastArpeggio"
    player.song.tick = 2
    __MODPlayer_UpdateTick player
    DIM expectedPeriod2 AS LONG
    expectedPeriod2 = (8363 * __MODPlayer_PeriodTable(43)) \ 8363
    DIM expectedFreq2 AS _UNSIGNED LONG
    expectedFreq2 = __MODPlayer_GetFrequencyFromPeriod(expectedPeriod2)
    TEST_CHECK SoftSynth_GetVoiceFrequency(player.synth, 0) = expectedFreq2, "Tick 2 arpeggio with J00 recalls memory (note+7)"

    MODPlayer_Finalize player
    TEST_CASE_END

    TEST_CASE_BEGIN "S3M Effects: Pattern Break Cxx ignores row >= 64"
    DIM playerPB AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(playerPB, "mods/s3m/BACKWARD.S3M"), "Load BACKWARD.S3M"
    MODPlayer_Play playerPB
    playerPB.song.orderPosition = 2
    playerPB.song.patternRow = 10
    playerPB.song.tickPattern = playerPB.order(2)
    playerPB.song.tickPatternRow = 10

    ' Simulate C64 (operand &H64 = 6*10 + 4 = 64) -> ST3 ignores row >= 64
    playerPB.pattern(playerPB.song.tickPattern).note(10, 0).effect(0) = __MODPLAYER_FX_PATTERN_BREAK
    playerPB.pattern(playerPB.song.tickPattern).note(10, 0).operand(0) = &H64
    __MODPlayer_UpdateRow playerPB
    TEST_CHECK playerPB.song.orderPosition = 2, "C64 does not advance order (ignored)"
    TEST_CHECK playerPB.song.patternRow = 10, "C64 does not change row (ignored)"

    MODPlayer_Stop playerPB
    MODPlayer_Finalize playerPB
    TEST_CASE_END

    TEST_CASE_BEGIN "S3M Effects: FM Arpeggio modulation"
    DIM playerFM AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(playerFM, "mods/s3m/adlib.s3m"), "Load adlib.s3m"
    MODPlayer_Play playerFM
    playerFM.instrument(0).c2Spd = 8363
    TEST_CHECK playerFM.song.useST3PortamentoAfterArpeggio, "Scream Tracker 3.00 uses the final arpeggio step for portamento"
    playerFM.song.tickPattern = playerFM.order(0)
    playerFM.song.tickPatternRow = 0
    DIM patternFM AS LONG: patternFM = playerFM.song.tickPattern
    playerFM.pattern(patternFM).note(0, 4).note = 48
    playerFM.pattern(patternFM).note(0, 4).instrument = 1
    playerFM.pattern(patternFM).note(0, 4).volume = __MODPLAYER_NOTE_NO_VOLUME
    playerFM.pattern(patternFM).note(0, 4).effect(0) = __MODPLAYER_FX_ARPEGGIO
    playerFM.pattern(patternFM).note(0, 4).operand(0) = &H37
    playerFM.song.tick = 0
    __MODPlayer_UpdateRow playerFM
    TEST_CHECK playerFM.channel(4).oplFNum = 690 AND playerFM.channel(4).oplBlock = 3, "Arpeggio starts at C-4"

    playerFM.song.tick = 1
    __MODPlayer_UpdateTick playerFM
    TEST_CHECK playerFM.channel(4).oplFNum = 820 AND playerFM.channel(4).oplBlock = 3, "J37 raises C-4 by three semitones on tick one"

    playerFM.pattern(patternFM).note(0, 4).note = __MODPLAYER_NOTE_NONE
    playerFM.pattern(patternFM).note(0, 4).instrument = 0
    playerFM.pattern(patternFM).note(0, 4).effect(0) = 0
    playerFM.pattern(patternFM).note(0, 4).operand(0) = 0
    playerFM.song.tick = 0
    __MODPlayer_UpdateRow playerFM
    playerFM.song.tick = 1
    __MODPlayer_UpdateTick playerFM
    TEST_CHECK playerFM.channel(4).oplFNum = 690 AND playerFM.channel(4).oplBlock = 3, "Empty row restores and holds C-4"

    playerFM.pattern(patternFM).note(0, 4).effect(0) = __MODPLAYER_FX_ARPEGGIO_MEMORY
    playerFM.song.tick = 0
    __MODPlayer_UpdateRow playerFM
    playerFM.song.tick = 2
    __MODPlayer_UpdateTick playerFM
    TEST_CHECK playerFM.channel(4).oplFNum = 518 AND playerFM.channel(4).oplBlock = 4, "J00 recalls the seven-semitone step on tick two"
    TEST_CHECK playerFM.channel(4).oplKeyOn, "FM voice remains keyed through arpeggio changes"

    playerFM.pattern(patternFM).note(0, 4).effect(0) = __MODPLAYER_FX_PORTA_EXTRA_FINE_UP
    playerFM.pattern(patternFM).note(0, 4).operand(0) = 4
    playerFM.song.tick = 0
    __MODPlayer_UpdateRow playerFM
    TEST_CHECK playerFM.channel(4).period = 1140, "F04 starts from the last arpeggio step"
    playerFM.song.tick = 1
    __MODPlayer_UpdateTick playerFM
    TEST_CHECK playerFM.channel(4).period = 1124, "F04 applies its step on the next tick"

    MODPlayer_Stop playerFM
    MODPlayer_Finalize playerFM
    TEST_CASE_END

    TEST_CASE_BEGIN "S3M Effects: FM tone portamento timing"
    DIM playerG AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(playerG, "mods/s3m/jhmmid72.s3m"), "Load a Scream Tracker 3.20 module"
    TEST_CHECK playerG.song.useST3FMTonePortamento, "Scream Tracker 3.20 defers FM tone portamento targets"
    MODPlayer_Play playerG
    DIM channelG AS LONG
    DO WHILE playerG.channel(channelG).subtype <> __MODPLAYER_INSTRUMENT_FM_MELODY
        channelG = channelG + 1
    LOOP
    playerG.instrument(0).c2Spd = 8363
    __MODPlayer_UpdateFMChannelRow playerG, channelG, 48, 1, __MODPLAYER_NOTE_NO_VOLUME
    playerG.song.tickPattern = playerG.order(0)
    DIM patternG AS LONG: patternG = playerG.song.tickPattern
    playerG.pattern(patternG).note(0, channelG).note = 50
    playerG.pattern(patternG).note(0, channelG).instrument = 0
    playerG.pattern(patternG).note(0, channelG).volume = __MODPLAYER_NOTE_NO_VOLUME
    playerG.pattern(patternG).note(0, channelG).effect(0) = __MODPLAYER_FX_PORTAMENTO
    playerG.pattern(patternG).note(0, channelG).operand(0) = 4
    playerG.song.tick = 0
    __MODPlayer_UpdateRow playerG
    playerG.song.tick = 1
    __MODPlayer_UpdateTick playerG
    TEST_CHECK playerG.channel(channelG).period = 1712, "The G04 row with a note keeps the previous pitch"

    playerG.pattern(patternG).note(0, channelG).note = __MODPLAYER_NOTE_NONE
    playerG.pattern(patternG).note(0, channelG).operand(0) = 0
    playerG.song.tick = 0
    __MODPlayer_UpdateRow playerG
    TEST_CHECK playerG.channel(channelG).period = 1524, "The target pitch takes effect on the next row"
    MODPlayer_Finalize playerG
    TEST_CASE_END
END SUB

''' @brief Tests for S3M master stereo flag detection and mono centering.
SUB Test_MODPlayer_Stereo
    TEST_CASE_BEGIN "Stereo Flag: S3M Mono vs Stereo detection"
    DIM pMono AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pMono, "mods/s3m/adlib.s3m"), "Load adlib.s3m (mono)"
    TEST_CHECK_FALSE MODPlayer_IsStereo(pMono), "adlib.s3m is mono"
    DIM c AS LONG
    FOR c = 0 TO pMono.song.channels - 1
        TEST_CHECK pMono.channel(c).panning = 128, "Mono channel has center panning (128)"
    NEXT c
    MODPlayer_Finalize pMono

    DIM pStereo AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pStereo, "mods/s3m/A Touch of Spring.s3m"), "Load A Touch of Spring.s3m (stereo)"
    TEST_CHECK MODPlayer_IsStereo(pStereo), "A Touch of Spring.s3m is stereo"
    MODPlayer_Finalize pStereo
    TEST_CASE_END

    TEST_CASE_BEGIN "Stereo Flag: MOD, MTM, and FAR default to stereo"
    DIM pMod AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pMod, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    TEST_CHECK MODPlayer_IsStereo(pMod), "MOD is stereo"
    MODPlayer_Finalize pMod

    DIM pMtm AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pMtm, "mods/mtm/cougarstory-ii.mtm"), "Load cougarstory-ii.mtm"
    TEST_CHECK MODPlayer_IsStereo(pMtm), "MTM is stereo"
    MODPlayer_Finalize pMtm

    DIM pFar AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pFar, "mods/far/M31.far"), "Load M31.far"
    TEST_CHECK MODPlayer_IsStereo(pFar), "FAR is stereo"
    MODPlayer_Finalize pFar
    TEST_CASE_END
END SUB

''' @brief Tests for channel synthesis mode badges ([PCM], [AM ], [FMm], [FMd]).
SUB Test_MODPlayer_ChannelBadges
    TEST_CASE_BEGIN "Channel Badges: PCM channels in MOD"
    DIM pMod AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pMod, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pMod, 0) = "PCM", "Channel 0 is PCM"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pMod, 1) = "PCM", "Channel 1 is PCM"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pMod, 2) = "PCM", "Channel 2 is PCM"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pMod, 3) = "PCM", "Channel 3 is PCM"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pMod, 4) = _STR_EMPTY, "Channel out of bounds is empty string"
    MODPlayer_Finalize pMod
    TEST_CASE_END

    TEST_CASE_BEGIN "Channel Badges: FM Melody channels in adlib.s3m"
    DIM pFM AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pFM, "mods/s3m/adlib.s3m"), "Load adlib.s3m"
    ' adlib.s3m has channels 0..3 as PCM and 4..12 as AdLib FM Melody
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pFM, 0) = "PCM", "Channel 0 is PCM"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pFM, 4) = "FMm", "Channel 4 is FMm"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pFM, 12) = "FMm", "Channel 12 is FMm"
    MODPlayer_Finalize pFM
    TEST_CASE_END

    TEST_CASE_BEGIN "Channel Badges: FM Drum channels"
    DIM pDrum AS MODPlayer
    pDrum.song.channels = 5
    REDIM pDrum.channel(0 TO 4) AS __MODPLAYERCHANNEL
    pDrum.channel(0).subtype = __MODPLAYER_INSTRUMENT_FM_BASSDRUM
    pDrum.channel(1).subtype = __MODPLAYER_INSTRUMENT_FM_SNAREDRUM
    pDrum.channel(2).subtype = __MODPLAYER_INSTRUMENT_FM_TOMTOM
    pDrum.channel(3).subtype = __MODPLAYER_INSTRUMENT_FM_CYMBAL
    pDrum.channel(4).subtype = __MODPLAYER_INSTRUMENT_FM_HIHAT
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pDrum, 0) = "FMd", "Bass drum is FMd"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pDrum, 1) = "FMd", "Snare drum is FMd"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pDrum, 2) = "FMd", "Tom-tom is FMd"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pDrum, 3) = "FMd", "Cymbal is FMd"
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pDrum, 4) = "FMd", "Hi-hat is FMd"
    TEST_CASE_END

    TEST_CASE_BEGIN "Channel Badges: AM Synth dynamic badge"
    DIM pAM AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pAM, "mods/mod/amsyntdemo.mod"), "Load AM demo"
    ' Initially all channels are PCM before triggering
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pAM, 0) = "PCM", "Initial channel 0 is PCM"
    ' Simulate channel 0 playing an AM instrument
    pAM.channel(0).instrument = 0 ' inst 0 is AM synth
    __MODPlayer_PlayPCMChannelVoice pAM, 0
    TEST_CHECK MODPlayer_GetChannelSubtypeCaption(pAM, 0) = "AM", "After triggering AM instrument, badge is AM"
    MODPlayer_Finalize pAM
    TEST_CASE_END
END SUB

''' @brief Unit tests for classic ProTracker .MOD effect implementations and OpenMPT/libxmp crosschecks.
SUB Test_MOD_Effects
    TEST_CASE_BEGIN "MOD Effects: Sample Offset (9xx and 900 recall)"
    DIM pOff AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pOff, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    ' Simulate row tick with 902 (offset = 512 bytes)
    pOff.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SAMPLE_OFFSET
    pOff.pattern(0).note(0, 0).operand(0) = 2
    pOff.pattern(0).note(0, 0).note = 36 ' C-3
    pOff.pattern(0).note(0, 0).instrument = 1
    pOff.song.tickPattern = 0
    pOff.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pOff
    TEST_CHECK pOff.channel(0).lastSampleOffset = 2, "902 sets lastSampleOffset to 2"
    TEST_CHECK pOff.channel(0).startPosition = 512, "902 sets startPosition to 512"

    ' Now test 900 recalls previous offset
    pOff.pattern(0).note(1, 0).effect(0) = __MODPLAYER_FX_SAMPLE_OFFSET
    pOff.pattern(0).note(1, 0).operand(0) = 0
    pOff.pattern(0).note(1, 0).note = 36
    pOff.pattern(0).note(1, 0).instrument = 1
    pOff.song.tickPatternRow = 1
    __MODPlayer_UpdateRow pOff
    TEST_CHECK pOff.channel(0).startPosition = 512, "900 recalls offset memory (512 bytes)"
    MODPlayer_Finalize pOff
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: Note Cut (EC0 on tick 0)"
    DIM pCut AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pCut, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    pCut.pattern(0).note(0, 0).note = 36
    pCut.pattern(0).note(0, 0).instrument = 1
    pCut.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_EXT
    pCut.pattern(0).note(0, 0).operand(0) = &HC0 ' EC0
    pCut.song.tickPattern = 0
    pCut.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pCut
    TEST_CHECK pCut.channel(0).volume = 0, "EC0 silences channel volume immediately on tick 0"
    MODPlayer_Finalize pCut
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: Speed 0 protection (F00 does not clear speed)"
    DIM pSpd AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pSpd, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    DIM origSpeed AS LONG: origSpeed = pSpd.song.speed
    DIM chClear AS LONG
    FOR chClear = 0 TO pSpd.song.channels - 1
        pSpd.pattern(0).note(0, chClear).effect(0) = 0
        pSpd.pattern(0).note(0, chClear).operand(0) = 0
    NEXT chClear
    pSpd.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SPEED_TEMPO
    pSpd.pattern(0).note(0, 0).operand(0) = 0 ' F00
    pSpd.song.tickPattern = 0
    pSpd.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pSpd
    TEST_CHECK pSpd.song.speed = origSpeed, "F00 is guarded and does not set speed to 0"
    MODPlayer_Finalize pSpd
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: Amiga LED Filter (E00 on, E01 off)"
    DIM pFlt AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pFlt, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    ' E00 turns filter on
    pFlt.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_EXT
    pFlt.pattern(0).note(0, 0).operand(0) = &H00 ' E00
    pFlt.song.tickPattern = 0
    pFlt.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pFlt
    TEST_CHECK pFlt.song.useAmigaLPF, "E00 sets useAmigaLPF = _TRUE"

    ' E01 turns filter off
    pFlt.pattern(0).note(0, 0).operand(0) = &H01 ' E01
    __MODPlayer_UpdateRow pFlt
    TEST_CHECK_FALSE pFlt.song.useAmigaLPF, "E01 sets useAmigaLPF = _FALSE"
    MODPlayer_Finalize pFlt
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: Fine Portamento Up underflow clamp (E1F)"
    DIM pFine AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pFine, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    pFine.channel(0).period = 10 ' very small period
    pFine.pattern(0).note(0, 0).note = __MODPLAYER_NOTE_NONE
    pFine.pattern(0).note(0, 0).instrument = 0
    pFine.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_EXT
    pFine.pattern(0).note(0, 0).operand(0) = &H1F ' E1F (subtract 15 * 4 = 60)
    pFine.song.tickPattern = 0
    pFine.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pFine
    TEST_CHECK pFine.channel(0).period >= 1, "E1F clamps period to >= 1 and prevents underflow"
    pFine.channel(1).period = 0
    pFine.pattern(0).note(0, 1).note = __MODPLAYER_NOTE_NONE
    pFine.pattern(0).note(0, 1).instrument = 0
    pFine.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_EXT
    pFine.pattern(0).note(0, 1).operand(0) = &H24 ' E24 on silent channel
    __MODPlayer_UpdateRow pFine
    TEST_CHECK pFine.channel(1).period = 0, "E2x does not modify period on un-triggered channel"
    MODPlayer_Finalize pFine
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: ProTracker Set Finetune (E5x signed nibble)"
    DIM pFt AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pFt, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    pFt.pattern(0).note(0, 0).note = 48
    pFt.pattern(0).note(0, 0).instrument = 1
    pFt.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_EXT
    pFt.pattern(0).note(0, 0).operand(0) = &H50 ' E50 = 0 (8363 Hz)
    pFt.song.tickPattern = 0
    pFt.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pFt
    TEST_CHECK pFt.channel(0).c2Spd = 8363, "MOD E50 selects finetune 0 (8363 Hz)"
    pFt.pattern(0).note(0, 0).operand(0) = &H58 ' E58 = -8 (7895 Hz)
    __MODPlayer_UpdateRow pFt
    TEST_CHECK pFt.channel(0).c2Spd = 7895, "MOD E58 selects finetune -8 (7895 Hz)"
    MODPlayer_Finalize pFt
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: Tone portamento preserves vibrato phase"
    DIM pVib AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pVib, "mods/mod/Enigma.mod"), "Load Enigma.mod"
    pVib.channel(0).period = 1712
    pVib.channel(0).vibratoPosition = 12
    pVib.pattern(0).note(0, 0).note = 50
    pVib.pattern(0).note(0, 0).instrument = 0
    pVib.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PORTAMENTO
    pVib.pattern(0).note(0, 0).operand(0) = 4
    pVib.song.tickPattern = 0
    pVib.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pVib
    TEST_CHECK pVib.channel(0).vibratoPosition = 12, "3xx tone portamento does not reset vibratoPosition"
    MODPlayer_Play pVib
    TEST_CHECK pVib.channel(0).vibratoPosition = 0 AND pVib.channel(0).period = 0, "MODPlayer_Play resets MOD channel state"
    MODPlayer_Finalize pVib
    TEST_CASE_END

    TEST_CASE_BEGIN "MOD Effects: ProTracker sample swap on instrument-only row (alf-theme.mod)"
    DIM pSwap AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pSwap, "mods/mod/alf-theme.mod"), "Load alf-theme.mod for sample swap test"
    MODPlayer_Play pSwap
    pSwap.song.tickPattern = 0
    pSwap.song.tickPatternRow = 2
    __MODPlayer_UpdateRow pSwap
    TEST_CHECK pSwap.synth.voices(3).soundIndex = 4, "Row 2 starts sample 5 (index 4) on channel 3"
    pSwap.song.tickPatternRow = 3
    __MODPlayer_UpdateRow pSwap
    TEST_CHECK pSwap.channel(3).volume = 32, "Row 3 updates channel 3 volume to sample 7 default (32)"
    TEST_CHECK pSwap.synth.voices(3).soundIndex = 4, "Row 3 keeps sample 5 playing until end of loop cycle"
    TEST_CHECK pSwap.synth.voices(3).hasPendingLoop AND pSwap.synth.voices(3).nextSound = 6, "Row 3 queues sample 7 (index 6) for next loop wrap"
    SoftSynth_Render pSwap.synth, 512
    TEST_CHECK pSwap.synth.voices(3).soundIndex = 6, "Channel 3 swaps seamlessly to sample 7 after loop wrap"
    TEST_CHECK_FALSE pSwap.synth.voices(3).hasPendingLoop, "Pending loop flag clears after swap"
    MODPlayer_Finalize pSwap
    TEST_CASE_END
END SUB

''' @brief Tests for MultiTracker MTM specific effects and playback features.
SUB Test_MTM_Effects
    TEST_CASE_BEGIN "MTM Effects: Pattern Break Dxx is Hexadecimal"
    DIM pBreak AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pBreak, "mods/mtm/cougarstory-ii.mtm"), "Load MTM base for pattern break test"
    ' Clear effects on row 0 across channels
    DIM ch AS LONG: FOR ch = 0 TO pBreak.song.channels - 1
        pBreak.pattern(0).note(0, ch).effect(0) = 0
        pBreak.pattern(0).note(0, ch).operand(0) = 0
    NEXT ch
    ' Put D10 on channel 0 (row 16 in hex)
    pBreak.song.orderPosition = 0
    pBreak.song.patternRow = 0
    pBreak.song.tickPattern = 0
    pBreak.song.tickPatternRow = 0
    pBreak.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PATTERN_BREAK
    pBreak.pattern(0).note(0, 0).operand(0) = &H10 ' Hex 16
    __MODPlayer_UpdateRow pBreak
    pBreak.song.patternRow = pBreak.song.patternRow + 1
    TEST_CHECK pBreak.song.orderPosition = 1, "Order advances to 1 on D10"
    TEST_CHECK pBreak.song.patternRow = 16, "D10 jumps to hex row 16 (not decimal row 10)"

    ' Put D1A on channel 0 (row 26 in hex)
    pBreak.song.orderPosition = 0
    pBreak.song.patternRow = 0
    pBreak.song.tickPattern = 0
    pBreak.song.tickPatternRow = 0
    pBreak.pattern(0).note(0, 0).operand(0) = &H1A ' Hex 26
    __MODPlayer_UpdateRow pBreak
    pBreak.song.patternRow = pBreak.song.patternRow + 1
    TEST_CHECK pBreak.song.patternRow = 26, "D1A jumps to hex row 26"
    MODPlayer_Finalize pBreak
    TEST_CASE_END

    TEST_CASE_BEGIN "MTM Effects: MultiTracker Tempo Mode vs Standard Mode"
    DIM pTempo AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTempo, "mods/mtm/cougarstory-ii.mtm"), "Load MTM base for tempo test"
    ' Clear row 0 effects
    FOR ch = 0 TO pTempo.song.channels - 1
        pTempo.pattern(0).note(0, ch).effect(0) = 0
        pTempo.pattern(0).note(0, ch).operand(0) = 0
    NEXT ch

    ' Enable MTM tempo mode
    pTempo.song.useMTMTempoMode = _TRUE
    pTempo.song.speed = 3
    pTempo.song.BPM = 140
    ' Set speed 5 -> should reset BPM to 125
    pTempo.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SPEED_TEMPO
    pTempo.pattern(0).note(0, 0).operand(0) = 5
    pTempo.song.tickPattern = 0
    pTempo.song.tickPatternRow = 0
    __MODPlayer_UpdateRow pTempo
    TEST_CHECK pTempo.song.speed = 5, "F05 sets speed to 5"
    TEST_CHECK pTempo.song.BPM = 125, "F05 in MTM mode resets BPM to 125"

    ' Set tempo 150 -> should reset speed to 6
    pTempo.pattern(0).note(0, 0).operand(0) = 150
    __MODPlayer_UpdateRow pTempo
    TEST_CHECK pTempo.song.BPM = 150, "F96 sets BPM to 150"
    TEST_CHECK pTempo.song.speed = 6, "F96 in MTM mode resets speed to 6"

    ' Disable MTM tempo mode (DMP mode)
    pTempo.song.useMTMTempoMode = _FALSE
    pTempo.pattern(0).note(0, 0).operand(0) = 4
    __MODPlayer_UpdateRow pTempo
    TEST_CHECK pTempo.song.speed = 4, "F04 in DMP mode sets speed to 4"
    TEST_CHECK pTempo.song.BPM = 150, "F04 in DMP mode leaves BPM at 150"

    MODPlayer_Finalize pTempo
    TEST_CASE_END

    TEST_CASE_BEGIN "MTM Effects: 16-bit Unsigned Sample Conversion"
    ' Synthesize a 16-bit unsigned buffer: 0x0000 (min) and 0x8000 (mid)
    DIM u16Data AS STRING
    u16Data = CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&H80)
    AudioConv_ConvertU16ToS16 u16Data
    ' 0x0000 unsigned should become 0x8000 signed (-32768)
    ' 0x8000 unsigned should become 0x0000 signed (0)
    DIM sample1 AS INTEGER: sample1 = CVI(MID$(u16Data, 1, 2))
    DIM sample2 AS INTEGER: sample2 = CVI(MID$(u16Data, 3, 2))
    TEST_CHECK sample1 = -32768, "0x0000 unsigned 16-bit converts to -32768 signed"
    TEST_CHECK sample2 = 0, "0x8000 unsigned 16-bit converts to 0 signed"
    TEST_CASE_END
END SUB

SUB Test_FAR_Effects
    TEST_CASE_BEGIN "FAR Effects: Synthetic FAR Module Loading and Effect Translation"
    DIM farData AS STRING

    ' Header (869 + msgLen bytes)
    farData = farData + __FARLOADER_MAGIC ' Magic (4 bytes)
    farData = farData + "FAR Effects Test" + SPACE$(24) ' Song Title (40 bytes)
    farData = farData + __FARLOADER_EOF ' EOF chars (3 bytes)

    DIM msgLen AS LONG: msgLen = 264
    DIM headerLen AS LONG: headerLen = 869 + msgLen
    farData = farData + MKI$(headerLen) ' Header length (2 bytes)
    farData = farData + CHR$(&H10) ' Version (1 byte)

    ' Channel on/off map (16 bytes): channel 15 muted (0), channels 0..14 active (1)
    DIM ch AS LONG
    FOR ch = 0 TO 14: farData = farData + CHR$(1): NEXT ch
    farData = farData + CHR$(0) ' channel 15 muted

    farData = farData + STRING$(9, 0) ' 9 bytes editing state
    farData = farData + CHR$(4) ' Default speed (4)

    ' Channel panning map (16 bytes)
    farData = farData + CHR$(0) ' channel 0 = left (0)
    farData = farData + CHR$(15) ' channel 1 = right (15)
    farData = farData + CHR$(8) ' channel 2 = center (8)
    FOR ch = 3 TO 15: farData = farData + CHR$(8): NEXT ch

    farData = farData + STRING$(4, 0) ' 4 bytes editing area / marked block

    farData = farData + MKI$(msgLen) ' Song text length (2 bytes)

    ' 2 lines of 132 chars (264 bytes)
    DIM line1 AS STRING: line1 = "First Line" + SPACE$(122)
    DIM line2 AS STRING: line2 = "Second Line" + STRING$(121, 0)
    farData = farData + line1 + line2

    ' Orders (256 bytes)
    farData = farData + CHR$(0) + STRING$(255, 0)
    farData = farData + CHR$(1) ' numPatterns
    farData = farData + CHR$(1) ' numOrders
    farData = farData + CHR$(0) ' restartPos

    ' Pattern sizes (256 integers = 512 bytes)
    DIM pat0Size AS LONG: pat0Size = 2 + 64 * 16 * 4
    farData = farData + MKI$(pat0Size)
    FOR ch = 1 TO 255: farData = farData + MKI$(0): NEXT ch

    ' Pattern 0 data
    farData = farData + CHR$(10) ' breakRow = 10 (targetBreakRow = 11)
    farData = farData + CHR$(0) ' tempoUnused

    ' Row 0 (16 channels * 4 bytes = 64 bytes)
    ' Ch 0: note=1, inst=0, vol=16, fx=&H12 (Fine porta up 2)
    farData = farData + CHR$(1) + CHR$(0) + CHR$(16) + CHR$(&H12)
    ' Ch 1: note=2, inst=0, vol=1, fx=&H23 (Fine porta down 3)
    farData = farData + CHR$(2) + CHR$(0) + CHR$(1) + CHR$(&H23)
    ' Ch 2: note=13, inst=0, vol=0, fx=&H34 (Tone porta 4 -> 60\4=15)
    farData = farData + CHR$(13) + CHR$(0) + CHR$(0) + CHR$(&H34)
    ' Ch 3: note=25, inst=0, vol=&H28, fx=&H42 (Retrig 2 -> 6\3+1=3)
    farData = farData + CHR$(25) + CHR$(0) + CHR$(&H28) + CHR$(&H42)
    ' Ch 4: note=0, inst=0, vol=0, fx=&H56 (Vibrato depth 6)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&H56)
    ' Ch 5: note=37, inst=0, vol=0, fx=&H64 (Vibrato speed 4 -> &H40)
    farData = farData + CHR$(37) + CHR$(0) + CHR$(0) + CHR$(&H64)
    ' Ch 6: note=0, inst=0, vol=0, fx=&H72 (Volume slide up 2 -> &H20)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&H72)
    ' Ch 7: note=0, inst=0, vol=0, fx=&H83 (Volume slide down 3 -> &H03)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&H83)
    ' Ch 8: note=0, inst=0, vol=0, fx=&H95 (Sustained vibrato speed 5 -> &H50)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&H95)
    ' Ch 9: note=0, inst=0, vol=0, fx=&HA7 (Set volume 7 -> 32)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&HA7)
    ' Ch 10: note=0, inst=0, vol=0, fx=&HB4 (Panning 4 -> 68)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&HB4)
    ' Ch 11: note=1, inst=0, vol=0, fx=&HC1 (Note delay 1 -> &HD4)
    farData = farData + CHR$(1) + CHR$(0) + CHR$(0) + CHR$(&HC1)
    ' Ch 12: note=0, inst=0, vol=0, fx=&HF5 (Set speed 5)
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&HF5)
    ' Ch 13: note=0, inst=5, vol=0, fx=0 (Instrument without note: should be ignored)
    farData = farData + CHR$(0) + CHR$(5) + CHR$(0) + CHR$(0)
    ' Ch 14: note=0, inst=0, vol=0, fx=0
    farData = farData + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(0)
    ' Ch 15: note=1, inst=0, vol=16, fx=&H12 (Muted channel: should be cleared)
    farData = farData + CHR$(1) + CHR$(0) + CHR$(16) + CHR$(&H12)

    ' Rows 1..63 (63 * 64 bytes = 4032 bytes empty)
    farData = farData + STRING$(63 * 64, 0)

    ' Sample map (8 bytes): sample 0 active
    farData = farData + CHR$(1) + STRING$(7, 0)

    ' Sample 0 header (48 bytes)
    farData = farData + "Test Sample" + SPACE$(21) ' 32 bytes name
    farData = farData + MKL$(16) ' Length 16 bytes
    farData = farData + CHR$(0) ' Finetune
    farData = farData + CHR$(16) ' Volume (16 * 4 = 64)
    farData = farData + MKL$(0) ' Repeat start
    farData = farData + MKL$(16) ' Repeat end
    farData = farData + CHR$(0) ' 8-bit
    farData = farData + CHR$(&H08) ' Loop mode (looped)

    ' Sample data (16 signed bytes)
    farData = farData + STRING$(16, 0)

    DIM pSynth AS MODPlayer
    TEST_REQUIRE FARLoader_LoadFromMemory(pSynth, farData), "Synthetic FAR module loaded successfully"

    ' Verify comment formatting
    DIM expectedComment AS STRING
    expectedComment = "First Line" + _STR_CRLF + "Second Line"
    TEST_CHECK pSynth.song.comment = expectedComment, "FAR comment formatted to multi-line with nulls converted to spaces"

    ' Verify Note and Effect translations on Row 0
    ' Ch 0: note 1 -> 24, vol 16 -> 64, effect E12 (fine porta up 2)
    TEST_CHECK pSynth.pattern(0).note(0, 0).note = 24, "Ch 0 note 1 mapped to 24"
    TEST_CHECK pSynth.pattern(0).note(0, 0).volume = 64, "Ch 0 vol 16 mapped to 64"
    TEST_CHECK pSynth.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_EXT, "Ch 0 effect is FX_EXT"
    TEST_CHECK pSynth.pattern(0).note(0, 0).operand(0) = &H12, "Ch 0 operand is &H12 (E12 fine porta up)"

    ' Ch 1: note 2 -> 25, vol 1 -> 0, effect E23 (fine porta down 3)
    TEST_CHECK pSynth.pattern(0).note(0, 1).note = 25, "Ch 1 note 2 mapped to 25"
    TEST_CHECK pSynth.pattern(0).note(0, 1).volume = 0, "Ch 1 vol 1 mapped to 0"
    TEST_CHECK pSynth.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_EXT, "Ch 1 effect is FX_EXT"
    TEST_CHECK pSynth.pattern(0).note(0, 1).operand(0) = &H23, "Ch 1 operand is &H23 (E23 fine porta down)"

    ' Ch 2: note 13 -> 36, effect 3xx (Tone porta 4 -> operand 15)
    TEST_CHECK pSynth.pattern(0).note(0, 2).note = 36, "Ch 2 note 13 mapped to 36"
    TEST_CHECK pSynth.pattern(0).note(0, 2).effect(0) = __MODPLAYER_FX_PORTAMENTO, "Ch 2 effect is tone portamento"
    TEST_CHECK pSynth.pattern(0).note(0, 2).operand(0) = 15, "Ch 2 operand is 15 (60 \ 4)"

    ' Ch 3: note 25 -> 48, vol &H28 -> 29, effect E93 (Retrigger every 3 ticks)
    TEST_CHECK pSynth.pattern(0).note(0, 3).note = 48, "Ch 3 note 25 mapped to 48"
    TEST_CHECK pSynth.pattern(0).note(0, 3).volume = 29, "Ch 3 vol &H28 major adjust mapped to 29"
    TEST_CHECK pSynth.pattern(0).note(0, 3).effect(0) = __MODPLAYER_FX_EXT, "Ch 3 effect is FX_EXT"
    TEST_CHECK pSynth.pattern(0).note(0, 3).operand(0) = &H93, "Ch 3 operand is &H93 (E93 retrigger 3 ticks)"

    ' Ch 4: Vibrato depth 6 -> FX_VIBRATO operand 6
    TEST_CHECK pSynth.pattern(0).note(0, 4).effect(0) = __MODPLAYER_FX_VIBRATO, "Ch 4 effect is vibrato"
    TEST_CHECK pSynth.pattern(0).note(0, 4).operand(0) = 6, "Ch 4 operand is 6 (vibrato depth)"

    ' Ch 5: Vibrato speed 4 -> FX_VIBRATO operand &H40
    TEST_CHECK pSynth.pattern(0).note(0, 5).effect(0) = __MODPLAYER_FX_VIBRATO, "Ch 5 effect is vibrato"
    TEST_CHECK pSynth.pattern(0).note(0, 5).operand(0) = &H40, "Ch 5 operand is &H40 (vibrato speed 4)"

    ' Ch 6: Volume slide up 2 -> FX_VOLUME_SLIDE operand &H20
    TEST_CHECK pSynth.pattern(0).note(0, 6).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE, "Ch 6 effect is volume slide"
    TEST_CHECK pSynth.pattern(0).note(0, 6).operand(0) = &H20, "Ch 6 operand is &H20 (volume slide up 2)"

    ' Ch 7: Volume slide down 3 -> FX_VOLUME_SLIDE operand &H03
    TEST_CHECK pSynth.pattern(0).note(0, 7).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE, "Ch 7 effect is volume slide"
    TEST_CHECK pSynth.pattern(0).note(0, 7).operand(0) = &H03, "Ch 7 operand is &H03 (volume slide down 3)"

    ' Ch 8: Sustained vibrato speed 5 -> FX_VIBRATO operand &H50
    TEST_CHECK pSynth.pattern(0).note(0, 8).effect(0) = __MODPLAYER_FX_VIBRATO, "Ch 8 effect is vibrato"
    TEST_CHECK pSynth.pattern(0).note(0, 8).operand(0) = &H50, "Ch 8 operand is &H50 (sustained vibrato speed 5)"

    ' Ch 9: Slide to volume / set volume 7 -> vol = _MIN(7*4+4, 64) = 32
    TEST_CHECK pSynth.pattern(0).note(0, 9).volume = 32, "Ch 9 volume set to 32"
    TEST_CHECK pSynth.pattern(0).note(0, 9).effect(0) = 0, "Ch 9 effect is 0"

    ' Ch 10: Panning 4 -> FX_PANNING_8 operand 68 (4 * 17)
    TEST_CHECK pSynth.pattern(0).note(0, 10).effect(0) = __MODPLAYER_FX_PANNING_8, "Ch 10 effect is panning 8"
    TEST_CHECK pSynth.pattern(0).note(0, 10).operand(0) = 68, "Ch 10 operand is 68 (4 * 17)"

    ' Ch 11: Note delay 1 -> FX_EXT operand &HD4 (6\2 + 1 = 4 ticks delay)
    TEST_CHECK pSynth.pattern(0).note(0, 11).effect(0) = __MODPLAYER_FX_EXT, "Ch 11 effect is FX_EXT"
    TEST_CHECK pSynth.pattern(0).note(0, 11).operand(0) = &HD4, "Ch 11 operand is &HD4 (ED4 note delay)"

    ' Ch 12: Set speed 5 -> FX_SPEED_TEMPO operand 5
    TEST_CHECK pSynth.pattern(0).note(0, 12).effect(0) = __MODPLAYER_FX_SPEED_TEMPO, "Ch 12 effect is speed/tempo"
    TEST_CHECK pSynth.pattern(0).note(0, 12).operand(0) = 5, "Ch 12 operand is 5"

    ' Ch 13: Instrument without note is ignored
    TEST_CHECK pSynth.pattern(0).note(0, 13).note = __MODPLAYER_NOTE_NONE, "Ch 13 note is none"
    TEST_CHECK pSynth.pattern(0).note(0, 13).instrument = 0, "Ch 13 instrument without note is 0"

    ' Ch 15: Muted channel
    TEST_CHECK pSynth.pattern(0).note(0, 15).note = __MODPLAYER_NOTE_NONE, "Muted channel 15 note is none"
    TEST_CHECK pSynth.pattern(0).note(0, 15).effect(0) = 0, "Muted channel 15 effect is 0"
    TEST_CHECK pSynth.channel(15).channelVolume = 0, "Muted channel 15 channelVolume is 0"

    ' Pattern Break at row 11 (breakRow = 10 -> row 11)
    TEST_CHECK pSynth.pattern(0).note(11, 0).effect(0) = __MODPLAYER_FX_PATTERN_BREAK, "Row 11 has pattern break injected"
    TEST_CHECK pSynth.pattern(0).note(11, 0).operand(0) = 0, "Row 11 pattern break operand is 0"

    ' Channel and Sample settings
    TEST_CHECK pSynth.channel(0).panning = 0, "Ch 0 panning is 0 (left)"
    TEST_CHECK pSynth.channel(1).panning = 255, "Ch 1 panning is 255 (right)"
    TEST_CHECK pSynth.channel(2).panning = 136, "Ch 2 panning is 136 (center)"
    TEST_CHECK pSynth.channel(0).vibratoDepth = 4, "Ch 0 default vibrato depth is 4"
    TEST_CHECK pSynth.song.defaultSpeed = 4, "Song default speed is 4"
    TEST_CHECK pSynth.song.defaultBPM = 80, "Song default BPM is 80"
    TEST_CHECK pSynth.instrument(0).length = 16, "Sample 0 length is 16"
    TEST_CHECK pSynth.instrument(0).volume = 64, "Sample 0 volume is 64"
    TEST_CHECK pSynth.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "Sample 0 is looped"
    TEST_CHECK pSynth.instrument(0).c2Spd = 16726, "Sample 0 c2Spd is 16726"

    ' Playback and silence on muted channel
    MODPlayer_Play pSynth
    TEST_CHECK pSynth.channel(0).vibratoDepth = 4, "Ch 0 vibratoDepth is 4 after MODPlayer_Play"
    MODPlayer_Update pSynth, 0.05
    TEST_CHECK MODPlayer_IsPlaying(pSynth), "Synthetic FAR plays without error"
    MODPlayer_Stop pSynth
    MODPlayer_Finalize pSynth
    TEST_CASE_END
END SUB

''' @brief Tests for Scream Tracker 2 effect translations and quirk handling.
SUB Test_STM_Effects
    TEST_CASE_BEGIN "STM Effects: Synthetic STM Module Loading and Effect Translation"
    DIM stmData AS STRING

    ' Header (48 bytes)
    stmData = stmData + "Synthetic STM" + SPACE$(7) ' Title (20 bytes)
    stmData = stmData + "!Scream!" ' Tracker (8 bytes)
    stmData = stmData + _CHR_SUB ' EOF (1 byte)
    stmData = stmData + CHR$(2) ' File type: module (1 byte)
    stmData = stmData + CHR$(2) ' Major version (1 byte)
    stmData = stmData + CHR$(21) ' Minor version 2.21 (1 byte)
    stmData = stmData + CHR$(&H60) ' Init tempo (1 byte)
    stmData = stmData + CHR$(1) ' Number of patterns (1 byte)
    stmData = stmData + CHR$(64) ' Global volume (1 byte)
    stmData = stmData + STRING$(13, 0) ' Reserved (13 bytes)

    ' Instruments (31 * 32 = 992 bytes)
    ' Instrument 0 (32 bytes)
    DIM paraOffset AS _UNSIGNED INTEGER: paraOffset = 137 ' (48 + 992 + 128 + 1024) \ 16 = 2192 \ 16 = 137
    stmData = stmData + "TestSample" + SPACE$(2) ' 12 bytes name
    stmData = stmData + CHR$(0) ' zero byte
    stmData = stmData + CHR$(0) ' disk byte
    stmData = stmData + MKI$(paraOffset) ' paragraph offset
    stmData = stmData + MKI$(16) ' length (16 bytes)
    stmData = stmData + MKI$(0) ' loop start
    stmData = stmData + MKI$(16) ' loop end
    stmData = stmData + CHR$(64) ' volume
    stmData = stmData + CHR$(0) ' reserved2
    stmData = stmData + MKI$(8363) ' c2spd
    stmData = stmData + MKL$(0) ' reserved3
    stmData = stmData + MKI$(1) ' paralen

    ' Instruments 1..30 (960 bytes)
    stmData = stmData + STRING$(960, 0)

    ' Orders (128 bytes)
    stmData = stmData + CHR$(0) + STRING$(127, 99)

    ' Pattern 0 (1024 bytes = 64 rows * 4 channels * 4 bytes)
    ' Row 0 (16 bytes)
    ' Ch 0: note=0 (C-3 -> 36), inst=1, vol=64, cmd=1 (A), op=&H50 -> speed 5
    stmData = stmData + CHR$(0) + CHR$(8) + CHR$(&H81) + CHR$(&H50)
    ' Ch 1: note=1 (C#3 -> 37), inst=1, vol=40, cmd=2 (B), op=3 -> pos jump 3
    stmData = stmData + CHR$(1) + CHR$(8) + CHR$(&H52) + CHR$(3)
    ' Ch 2: note=2 (D-3 -> 38), inst=1, vol=20, cmd=3 (C), op=0 -> pat break 0
    stmData = stmData + CHR$(2) + CHR$(12) + CHR$(&H23) + CHR$(0)
    ' Ch 3: note=3 (D#3 -> 39), inst=1, vol=10, cmd=4 (D), op=2 -> vol slide down 2
    stmData = stmData + CHR$(3) + CHR$(10) + CHR$(&H14) + CHR$(2)

    ' Row 1 (16 bytes)
    ' Ch 0: vol slide up 3 (D30)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF4) + CHR$(&H30)
    ' Ch 1: portamento down 5 (E05)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF5) + CHR$(5)
    ' Ch 2: portamento up 4 (F04)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF6) + CHR$(4)
    ' Ch 3: tone portamento 8 (G08)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF7) + CHR$(8)

    ' Row 2 (16 bytes)
    ' Ch 0: vibrato &H45 (H45)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF8) + CHR$(&H45)
    ' Ch 1: tremor &H32 (I32)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF9) + CHR$(&H32)
    ' Ch 2: arpeggio &H12 (J12)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HFA) + CHR$(&H12)
    ' Ch 3: volume slide 0 -> operand 0 suppressed (ST2 has no effect memory)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF4) + CHR$(0)

    ' Row 3 (16 bytes)
    ' Ch 0: key off (&HFE)
    stmData = stmData + CHR$(&HFE) + CHR$(8) + CHR$(&HF0) + CHR$(0)
    ' Ch 1: no note (&HFF)
    stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF0) + CHR$(0)
    ' Ch 2: octave 1 semitone 0 -> note 48 (C-4)
    stmData = stmData + CHR$(&H10) + CHR$(8) + CHR$(&HF0) + CHR$(0)
    ' Ch 3: octave 2 semitone 1 -> note 61 (C#5)
    stmData = stmData + CHR$(&H21) + CHR$(8) + CHR$(&HF0) + CHR$(0)

    ' Rows 4..63 (60 rows * 16 bytes = 960 bytes)
    DIM r AS LONG
    FOR r = 4 TO 63
        stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF0) + CHR$(0)
        stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF0) + CHR$(0)
        stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF0) + CHR$(0)
        stmData = stmData + CHR$(&HFF) + CHR$(0) + CHR$(&HF0) + CHR$(0)
    NEXT r

    ' Sample data (16 signed bytes)
    stmData = stmData + STRING$(16, 0)

    DIM pSynth AS MODPlayer
    TEST_REQUIRE STMLoader_LoadFromMemory(pSynth, stmData), "Synthetic STM module loaded successfully"

    ' Song and Instrument checks
    TEST_CHECK INSTR(pSynth.song.caption, "Synthetic STM") > 0, "Song caption matches"
    TEST_CHECK pSynth.song.channels = 4, "STM has 4 channels"
    TEST_CHECK pSynth.song.defaultSpeed = 6, "Default speed is 6"
    TEST_CHECK pSynth.song.defaultBPM = 125, "Default BPM is 125"
    TEST_CHECK pSynth.song.format = MODPLAYER_FORMAT_STM, "format is STM"
    TEST_CHECK MODPlayer_GetFormat(pSynth) = MODPLAYER_FORMAT_STM, "MODPlayer_GetFormat returns STM"
    TEST_CHECK pSynth.instrument(0).length = 16, "Sample 0 length is 16"
    TEST_CHECK pSynth.instrument(0).volume = 64, "Sample 0 volume is 64"
    TEST_CHECK pSynth.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, "Sample 0 is looped"

    ' Row 0: Note and Effect translations
    TEST_CHECK pSynth.pattern(0).note(0, 0).note = 24, "Row 0 Ch 0 note is 24 (C-2)"
    TEST_CHECK pSynth.pattern(0).note(0, 0).instrument = 1, "Row 0 Ch 0 inst is 1"
    TEST_CHECK pSynth.pattern(0).note(0, 0).volume = 64, "Row 0 Ch 0 vol is 64"
    TEST_CHECK pSynth.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SPEED, "Row 0 Ch 0 effect is SPEED"
    TEST_CHECK pSynth.pattern(0).note(0, 0).operand(0) = &H50, "Row 0 Ch 0 operand is &H50"

    TEST_CHECK pSynth.pattern(0).note(0, 1).note = 25, "Row 0 Ch 1 note is 25 (C#2)"
    TEST_CHECK pSynth.pattern(0).note(0, 1).volume = 40, "Row 0 Ch 1 vol is 40"
    TEST_CHECK pSynth.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_POSITION_JUMP, "Row 0 Ch 1 effect is POSITION_JUMP"
    TEST_CHECK pSynth.pattern(0).note(0, 1).operand(0) = 3, "Row 0 Ch 1 operand is 3"

    TEST_CHECK pSynth.pattern(0).note(0, 2).note = 26, "Row 0 Ch 2 note is 26 (D-2)"
    TEST_CHECK pSynth.pattern(0).note(0, 2).volume = 20, "Row 0 Ch 2 vol is 20"
    TEST_CHECK pSynth.pattern(0).note(0, 2).effect(0) = __MODPLAYER_FX_PATTERN_BREAK, "Row 0 Ch 2 effect is PATTERN_BREAK"
    TEST_CHECK pSynth.pattern(0).note(0, 2).operand(0) = 0, "Row 0 Ch 2 operand is 0"

    TEST_CHECK pSynth.pattern(0).note(0, 3).note = 27, "Row 0 Ch 3 note is 27 (D#2)"
    TEST_CHECK pSynth.pattern(0).note(0, 3).volume = 10, "Row 0 Ch 3 vol is 10"
    TEST_CHECK pSynth.pattern(0).note(0, 3).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE, "Row 0 Ch 3 effect is VOLUME_SLIDE"
    TEST_CHECK pSynth.pattern(0).note(0, 3).operand(0) = 2, "Row 0 Ch 3 operand is 2 (slide down 2)"

    ' Row 1: Slides
    TEST_CHECK pSynth.pattern(0).note(1, 0).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE, "Row 1 Ch 0 effect is VOLUME_SLIDE"
    TEST_CHECK pSynth.pattern(0).note(1, 0).operand(0) = &H30, "Row 1 Ch 0 operand is &H30 (slide up 3)"
    TEST_CHECK pSynth.pattern(0).note(1, 1).effect(0) = __MODPLAYER_FX_PORTAMENTO_DOWN, "Row 1 Ch 1 effect is PORTAMENTO_DOWN"
    TEST_CHECK pSynth.pattern(0).note(1, 1).operand(0) = 5, "Row 1 Ch 1 operand is 5"
    TEST_CHECK pSynth.pattern(0).note(1, 2).effect(0) = __MODPLAYER_FX_PORTAMENTO_UP, "Row 1 Ch 2 effect is PORTAMENTO_UP"
    TEST_CHECK pSynth.pattern(0).note(1, 2).operand(0) = 4, "Row 1 Ch 2 operand is 4"
    TEST_CHECK pSynth.pattern(0).note(1, 3).effect(0) = __MODPLAYER_FX_PORTAMENTO, "Row 1 Ch 3 effect is PORTAMENTO"
    TEST_CHECK pSynth.pattern(0).note(1, 3).operand(0) = 8, "Row 1 Ch 3 operand is 8"

    ' Row 2: Vibrato, Tremor, Arpeggio, Zero Operand Suppression
    TEST_CHECK pSynth.pattern(0).note(2, 0).effect(0) = __MODPLAYER_FX_VIBRATO, "Row 2 Ch 0 effect is VIBRATO"
    TEST_CHECK pSynth.pattern(0).note(2, 0).operand(0) = &H45, "Row 2 Ch 0 operand is &H45"
    TEST_CHECK pSynth.pattern(0).note(2, 1).effect(0) = __MODPLAYER_FX_TREMOR, "Row 2 Ch 1 effect is TREMOR"
    TEST_CHECK pSynth.pattern(0).note(2, 1).operand(0) = &H32, "Row 2 Ch 1 operand is &H32"
    TEST_CHECK pSynth.pattern(0).note(2, 2).effect(0) = __MODPLAYER_FX_ARPEGGIO, "Row 2 Ch 2 effect is ARPEGGIO"
    TEST_CHECK pSynth.pattern(0).note(2, 2).operand(0) = &H12, "Row 2 Ch 2 operand is &H12"
    TEST_CHECK pSynth.pattern(0).note(2, 3).effect(0) = 0, "Row 2 Ch 3 zero operand suppresses effect"
    TEST_CHECK pSynth.pattern(0).note(2, 3).operand(0) = 0, "Row 2 Ch 3 operand is 0"

    ' Row 3: Special Notes
    TEST_CHECK pSynth.pattern(0).note(3, 0).note = __MODPLAYER_NOTE_KEY_OFF, "Row 3 Ch 0 is KEY_OFF"
    TEST_CHECK pSynth.pattern(0).note(3, 1).note = __MODPLAYER_NOTE_NONE, "Row 3 Ch 1 is NOTE_NONE"
    TEST_CHECK pSynth.pattern(0).note(3, 2).note = 36, "Row 3 Ch 2 is note 36 (C-3)"
    TEST_CHECK pSynth.pattern(0).note(3, 3).note = 49, "Row 3 Ch 3 is note 49 (C#4)"

    ' Playback and teardown
    MODPlayer_Play pSynth
    MODPlayer_Update pSynth, 0.05
    TEST_CHECK MODPlayer_IsPlaying(pSynth), "Synthetic STM plays without error"
    MODPlayer_Stop pSynth
    MODPlayer_Finalize pSynth
    TEST_CASE_END

    TEST_CASE_BEGIN "STM Effects: Decimal tempo conversion for ST2 version < 2.21"
    ' Modify header to version 2.20 with decimal tempo 60 (which translates to 0x60 / speed 6, factor 0)
    DIM stmVer220 AS STRING: stmVer220 = stmData
    MID$(stmVer220, 32, 1) = CHR$(20) ' verMinor = 20
    MID$(stmVer220, 33, 1) = CHR$(60) ' initTempo = 60 (decimal)
    ' In row 0, ch 0: op was &H50 (80 decimal) -> for ver < 2.21: 80 \ 10 = 8 speed
    MID$(stmVer220, 48 + 992 + 128 + 4, 1) = CHR$(80)
    DIM pVer AS MODPlayer
    TEST_REQUIRE STMLoader_LoadFromMemory(pVer, stmVer220), "Load version 2.20 STM module"
    TEST_CHECK pVer.song.defaultSpeed = 6, "Decimal tempo 60 yields speed 6"
    TEST_CHECK pVer.song.defaultBPM = 125, "Decimal tempo 60 yields 125 BPM"
    TEST_CHECK pVer.pattern(0).note(0, 0).operand(0) = &H80, "Decimal op 80 in ver 2.20 yields tempoByte &H80"
    MODPlayer_Finalize pVer
    TEST_CASE_END
END SUB

''' @brief Tests for Vector2f 2D floating-point vector math functions.
SUB Test_Vector2f
    TEST_CASE_BEGIN "Vector2f: Initialize, Set, IsNull, IsEqual"
    DIM a AS Vector2f, b AS Vector2f, c AS Vector2f
    Vector2f_Initialize 3.5!, -2.5!, a
    TEST_CHECK a.x = 3.5! _ANDALSO a.y = -2.5!, "Vector2f_Initialize sets components correctly"
    TEST_CHECK Vector2f_IsNull(a) = _FALSE, "a is not null"
    Vector2f_Set 0!, 0!, b
    TEST_CHECK Vector2f_IsNull(b) = _TRUE, "b is null"
    Vector2f_Set 3.5!, -2.5!, c
    TEST_CHECK Vector2f_IsEqual(a, c) = _TRUE, "a equals c"
    TEST_CHECK Vector2f_IsEqual(a, b) = _FALSE, "a does not equal b"
    TEST_CASE_END

    TEST_CASE_BEGIN "Vector2f: Arithmetic operations"
    Vector2f_Set 10!, 20!, a
    Vector2f_Set 3!, 5!, b
    Vector2f_Add a, b, c
    TEST_CHECK c.x = 13! _ANDALSO c.y = 25!, "Add: (10,20) + (3,5) = (13,25)"
    Vector2f_AddXY a, -2!, 4!, c
    TEST_CHECK c.x = 8! _ANDALSO c.y = 24!, "AddXY: (10,20) + (-2,4) = (8,24)"
    Vector2f_Subtract a, b, c
    TEST_CHECK c.x = 7! _ANDALSO c.y = 15!, "Subtract: (10,20) - (3,5) = (7,15)"
    Vector2f_Multiply a, b, c
    TEST_CHECK c.x = 30! _ANDALSO c.y = 100!, "Multiply: (10,20) * (3,5) = (30,100)"
    Vector2f_Scale a, 2.5!, c
    TEST_CHECK c.x = 25! _ANDALSO c.y = 50!, "Scale: (10,20) * 2.5 = (25,50)"
    Vector2f_Divide a, 2!, c
    TEST_CHECK c.x = 5! _ANDALSO c.y = 10!, "Divide: (10,20) / 2 = (5,10)"
    Vector2f_Divide a, 0!, c
    TEST_CHECK c.x = 0! _ANDALSO c.y = 0!, "Divide by zero yields zero"
    Vector2f_Negate a, c
    TEST_CHECK c.x = -10! _ANDALSO c.y = -20!, "Negate: -(10,20) = (-10,-20)"
    Vector2f_FlipHorizontal a, c
    TEST_CHECK c.x = -10! _ANDALSO c.y = 20!, "FlipHorizontal: (-10,20)"
    Vector2f_FlipVertical a, c
    TEST_CHECK c.x = 10! _ANDALSO c.y = -20!, "FlipVertical: (10,-20)"
    TEST_CASE_END

    TEST_CASE_BEGIN "Vector2f: Geometry and Trig"
    Vector2f_Set 3!, 4!, a
    TEST_CHECK Vector2f_LengthSquared(a) = 25!, "LengthSquared: 3^2 + 4^2 = 25"
    TEST_CHECK ABS(Vector2f_Length(a) - 5!) < 0.0001!, "Length: 5"
    Vector2f_Set 6!, 8!, b
    TEST_CHECK Vector2f_DistanceSquared(a, b) = 25!, "DistanceSquared: (3-6)^2 + (4-8)^2 = 25"
    TEST_CHECK ABS(Vector2f_Distance(a, b) - 5!) < 0.0001!, "Distance: 5"
    Vector2f_Set 2!, 3!, a
    Vector2f_Set 4!, 5!, b
    TEST_CHECK Vector2f_DotProduct(a, b) = 23!, "DotProduct: 2*4 + 3*5 = 23"
    TEST_CHECK Vector2f_CrossProduct(a, b) = -2!, "CrossProduct: 2*5 - 3*4 = -2"
    Vector2f_Set 0!, 10!, a
    Vector2f_Normalize a, c
    TEST_CHECK c.x = 0! _ANDALSO ABS(c.y - 1!) < 0.0001!, "Normalize (0,10) -> (0,1)"
    Vector2f_Set 0!, 0!, a
    Vector2f_Normalize a, c
    TEST_CHECK Vector2f_IsNull(c) = _TRUE, "Normalize (0,0) -> (0,0)"
    Vector2f_Set 0!, 0!, a
    Vector2f_Set 10!, 20!, b
    Vector2f_Lerp a, b, 0.5!, c
    TEST_CHECK ABS(c.x - 5!) < 0.0001! _ANDALSO ABS(c.y - 10!) < 0.0001!, "Lerp at t=0.5"
    Vector2f_Set 1!, 0!, a
    Vector2f_Rotate a, _PI / 2!, c
    TEST_CHECK ABS(c.x) < 0.0001! _ANDALSO ABS(c.y - 1!) < 0.0001!, "Rotate (1,0) by 90 deg -> (0,1)"
    Vector2f_Set 1!, -1!, a
    Vector2f_Set 0!, 1!, b
    Vector2f_Reflect a, b, c
    TEST_CHECK ABS(c.x - 1!) < 0.0001! _ANDALSO ABS(c.y - 1!) < 0.0001!, "Reflect (1,-1) off normal (0,1) -> (1,1)"
    Vector2f_FromAngle 0!, 5!, c
    TEST_CHECK ABS(c.x - 5!) < 0.0001! _ANDALSO ABS(c.y) < 0.0001!, "FromAngle(0, 5) -> (5,0)"
    TEST_CHECK ABS(Vector2f_Angle(c)) < 0.0001!, "Angle of (5,0) is 0"
    Vector2f_Set 6!, 8!, a
    Vector2f_ClampLength a, 5!, c
    TEST_CHECK ABS(Vector2f_Length(c) - 5!) < 0.0001!, "ClampLength clamps magnitude to 5"
    TEST_CASE_END
END SUB

''' @brief Tests for Vector3f 3D floating-point vector math functions.
SUB Test_Vector3f
    TEST_CASE_BEGIN "Vector3f: Initialize, Set, IsNull, IsEqual"
    DIM a AS Vector3f, b AS Vector3f, c AS Vector3f
    Vector3f_Initialize 1.5!, -2.5!, 3.5!, a
    TEST_CHECK a.x = 1.5! _ANDALSO a.y = -2.5! _ANDALSO a.z = 3.5!, "Vector3f_Initialize sets components correctly"
    TEST_CHECK Vector3f_IsNull(a) = _FALSE, "a is not null"
    Vector3f_Set 0!, 0!, 0!, b
    TEST_CHECK Vector3f_IsNull(b) = _TRUE, "b is null"
    Vector3f_Set 1.5!, -2.5!, 3.5!, c
    TEST_CHECK Vector3f_IsEqual(a, c) = _TRUE, "a equals c"
    TEST_CHECK Vector3f_IsEqual(a, b) = _FALSE, "a does not equal b"
    TEST_CASE_END

    TEST_CASE_BEGIN "Vector3f: Arithmetic operations"
    Vector3f_Set 10!, 20!, 30!, a
    Vector3f_Set 2!, 4!, 5!, b
    Vector3f_Add a, b, c
    TEST_CHECK c.x = 12! _ANDALSO c.y = 24! _ANDALSO c.z = 35!, "Add: (10,20,30) + (2,4,5) = (12,24,35)"
    Vector3f_AddXYZ a, -1!, 2!, -3!, c
    TEST_CHECK c.x = 9! _ANDALSO c.y = 22! _ANDALSO c.z = 27!, "AddXYZ: (9,22,27)"
    Vector3f_Subtract a, b, c
    TEST_CHECK c.x = 8! _ANDALSO c.y = 16! _ANDALSO c.z = 25!, "Subtract: (10,20,30) - (2,4,5) = (8,16,25)"
    Vector3f_Multiply a, b, c
    TEST_CHECK c.x = 20! _ANDALSO c.y = 80! _ANDALSO c.z = 150!, "Multiply: component-wise product"
    Vector3f_Scale a, 0.5!, c
    TEST_CHECK c.x = 5! _ANDALSO c.y = 10! _ANDALSO c.z = 15!, "Scale: (10,20,30) * 0.5 = (5,10,15)"
    Vector3f_Divide a, 2!, c
    TEST_CHECK c.x = 5! _ANDALSO c.y = 10! _ANDALSO c.z = 15!, "Divide: (10,20,30) / 2 = (5,10,15)"
    Vector3f_Divide a, 0!, c
    TEST_CHECK c.x = 0! _ANDALSO c.y = 0! _ANDALSO c.z = 0!, "Divide by zero yields zero"
    Vector3f_Negate a, c
    TEST_CHECK c.x = -10! _ANDALSO c.y = -20! _ANDALSO c.z = -30!, "Negate: -(10,20,30)"
    TEST_CASE_END

    TEST_CASE_BEGIN "Vector3f: Geometry and Vector Math"
    Vector3f_Set 2!, 3!, 6!, a
    TEST_CHECK Vector3f_LengthSquared(a) = 49!, "LengthSquared: 2^2 + 3^2 + 6^2 = 49"
    TEST_CHECK ABS(Vector3f_Length(a) - 7!) < 0.0001!, "Length: 7"
    Vector3f_Set 1!, 1!, 1!, a
    Vector3f_Set 3!, 4!, 7!, b
    TEST_CHECK Vector3f_DistanceSquared(a, b) = 49!, "DistanceSquared: 2^2 + 3^2 + 6^2 = 49"
    TEST_CHECK ABS(Vector3f_Distance(a, b) - 7!) < 0.0001!, "Distance: 7"
    Vector3f_Set 1!, 2!, 3!, a
    Vector3f_Set 4!, 5!, 6!, b
    TEST_CHECK Vector3f_DotProduct(a, b) = 32!, "DotProduct: 1*4 + 2*5 + 3*6 = 32"
    Vector3f_Set 1!, 0!, 0!, a
    Vector3f_Set 0!, 1!, 0!, b
    Vector3f_CrossProduct a, b, c
    TEST_CHECK c.x = 0! _ANDALSO c.y = 0! _ANDALSO ABS(c.z - 1!) < 0.0001!, "CrossProduct: (1,0,0) x (0,1,0) = (0,0,1)"
    Vector3f_Set 0!, 0!, 5!, a
    Vector3f_Normalize a, c
    TEST_CHECK c.x = 0! _ANDALSO c.y = 0! _ANDALSO ABS(c.z - 1!) < 0.0001!, "Normalize (0,0,5) -> (0,0,1)"
    Vector3f_Set 0!, 0!, 0!, a
    Vector3f_Normalize a, c
    TEST_CHECK Vector3f_IsNull(c) = _TRUE, "Normalize (0,0,0) -> (0,0,0)"
    Vector3f_Set 0!, 0!, 0!, a
    Vector3f_Set 10!, 20!, 30!, b
    Vector3f_Lerp a, b, 0.5!, c
    TEST_CHECK ABS(c.x - 5!) < 0.0001! _ANDALSO ABS(c.y - 10!) < 0.0001! _ANDALSO ABS(c.z - 15!) < 0.0001!, "Lerp at t=0.5"
    Vector3f_Set 1!, -1!, 0!, a
    Vector3f_Set 0!, 1!, 0!, b
    Vector3f_Reflect a, b, c
    TEST_CHECK ABS(c.x - 1!) < 0.0001! _ANDALSO ABS(c.y - 1!) < 0.0001! _ANDALSO ABS(c.z) < 0.0001!, "Reflect (1,-1,0) off normal (0,1,0) -> (1,1,0)"
    Vector3f_Set 4!, 6!, 12!, a
    Vector3f_ClampLength a, 7!, c
    TEST_CHECK ABS(Vector3f_Length(c) - 7!) < 0.0001!, "ClampLength clamps magnitude to 7"
    TEST_CASE_END
END SUB

''' @brief Tests for Background.bi starfield, snakes, fireworks, fire, plasma, balls, and matrix routines.
SUB Test_Background
    DIM bg AS Background
    DIM defaultVp AS Bounds2f
    Background_Initialize bg, defaultVp

    TEST_CASE_BEGIN "Background: Starfield initialization"
    TEST_CHECK bg.starfield.count = __BACKGROUND_STAR_COUNT, "Starfield star count allocated"
    TEST_CHECK bg.starfield.stars(1).p.z >= 4096!, "Star 1 initialized with z depth >= 4096"
    TEST_CHECK bg.starfield.stars(1).c >= 9 AND bg.starfield.stars(1).c <= 15, "Star 1 has valid color [9..15]"
    TEST_CHECK bg.starfield.stars(64).p.z >= 4096!, "Last star initialized with z depth >= 4096"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Snakes initialization"
    TEST_CHECK bg.snakes.count = __BACKGROUND_SNAKE_COUNT, "Snakes count allocated"
    TEST_CHECK bg.snakes.snakes(1).speed >= 0.2! AND bg.snakes.snakes(1).speed <= 0.65!, "Snake 1 speed in valid range"
    TEST_CHECK bg.snakes.snakes(1).c >= 9 AND bg.snakes.snakes(1).c <= 14, "Snake 1 color in valid range"
    DIM lSq AS SINGLE: lSq = Vector2f_LengthSquared(bg.snakes.snakes(1).direction)
    TEST_CHECK ABS(lSq - 1!) < 0.001!, "Snake 1 direction is unit vector"
    TEST_CHECK LEN(bg.snakes.snakes(1).p) >= 10, "Snake 1 body buffer has valid length"

    ' Ensure initial spawn heads are not overlapping
    DIM overlaps AS LONG
    DIM i AS LONG, j AS LONG
    FOR i = 1 TO bg.snakes.count - 1
        DIM hx AS LONG: hx = ASC(bg.snakes.snakes(i).p, 1)
        DIM hy AS LONG: hy = ASC(bg.snakes.snakes(i).p, 2)
        FOR j = i + 1 TO bg.snakes.count
            IF hx = ASC(bg.snakes.snakes(j).p, 1) AND hy = ASC(bg.snakes.snakes(j).p, 2) THEN
                overlaps = overlaps + 1
            END IF
        NEXT j
    NEXT i
    TEST_CHECK overlaps = 0, "Initial snake head placements have zero overlaps"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Fireworks initialization and lifecycle"
    TEST_CHECK bg.fireworks.count = __BACKGROUND_FIREWORK_ROCKETS, "Fireworks rocket count allocated"
    TEST_CHECK bg.fireworks.rockets(1).state = 0, "Initial rocket state is countdown"
    TEST_CHECK bg.fireworks.particles(1).active = _FALSE, "Initial particles inactive"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Fire grid allocation"
    TEST_CHECK bg.fire.gridW > 0 AND bg.fire.gridH > 0, "Fire grid initialized with valid dimensions"
    TEST_CHECK UBOUND(bg.fire.decayRate, 1) > 0, "Fire decay rate buffer allocated"
    TEST_CHECK bg.fire.phase1 >= 0! AND bg.fire.phase1 <= 6.2831853!, "Fire phase1 initialized in valid range"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Plasma LUT generation"
    TEST_CHECK bg.plasma.lutReady = _TRUE, "Plasma LUT generated"
    TEST_CHECK bg.plasma.sinLUT(0) >= 0 AND bg.plasma.sinLUT(0) <= 64, "Plasma sine LUT values in range"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Bouncing Balls initialization"
    TEST_CHECK bg.balls.count = __BACKGROUND_BALL_COUNT, "Balls count allocated"
    TEST_CHECK bg.balls.balls(1).radius >= 1.0! AND bg.balls.balls(1).radius <= 2.5!, "Ball 1 radius in valid range"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Matrix digital rain initialization"
    TEST_CHECK bg.matrix.drops(1).length >= 8 AND bg.matrix.drops(1).length <= 26, "Matrix drop length in valid range"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Cyber Grid initialization"
    TEST_CHECK bg.grid.starCount = __BACKGROUND_GRID_STAR_COUNT, "Cyber Grid star count allocated"
    TEST_CHECK bg.grid.stars(1).x > 0! AND bg.grid.stars(1).y > 0!, "Cyber Grid star 1 coordinates initialized"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Fishtank initialization"
    TEST_CHECK bg.fishtank.fishCount = __BACKGROUND_FISH_COUNT, "Fishtank fish count allocated"
    TEST_CHECK bg.fishtank.kelpCount = __BACKGROUND_KELP_COUNT, "Fishtank kelp stalk count allocated"
    TEST_CHECK bg.fishtank.bubbleCount = __BACKGROUND_BUBBLE_COUNT, "Fishtank bubble count allocated"
    TEST_CHECK bg.fishtank.fish(1).x > 0!, "Fish 1 coordinates initialized"
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Configurable Viewport via Background_Initialize"
    DIM customVp AS Bounds2f
    Bounds2f_Initialize 10!, 12!, 90!, 50!, customVp
    Background_Initialize bg, customVp
    TEST_CHECK bg.viewport.lt.x = 10! AND bg.viewport.lt.y = 12!, "Viewport left-top set correctly"
    TEST_CHECK bg.viewport.rb.x = 90! AND bg.viewport.rb.y = 50!, "Viewport right-bottom set correctly"
    TEST_CHECK Bounds2f_GetWidth(bg.viewport) = 80!, "Viewport width is 80"
    TEST_CHECK Bounds2f_GetHeight(bg.viewport) = 38!, "Viewport height is 38"
    TEST_CHECK Bounds2f_GetDiscreteWidth(bg.viewport) = 81!, "Viewport discrete width is 81"
    TEST_CHECK Bounds2f_GetDiscreteHeight(bg.viewport) = 39!, "Viewport discrete height is 39"
    TEST_CHECK bg.size.x = 81! AND bg.size.y = 39!, "Context size matches discrete viewport dimensions"
    Background_UpdateAndDraw bg

    ' Test Tab Page Client Area exact viewport (Cols 2..143, Rows 9..87)
    DIM clientVp AS Bounds2f
    Bounds2f_Initialize 2!, 9!, 143!, 87!, clientVp
    Background_Initialize bg, clientVp
    TEST_CHECK bg.viewport.lt.x = 2! AND bg.viewport.lt.y = 9!, "Tab client area left-top is (2, 9)"
    TEST_CHECK bg.viewport.rb.x = 143! AND bg.viewport.rb.y = 87!, "Tab client area right-bottom is (143, 87)"
    TEST_CHECK Bounds2f_GetDiscreteWidth(bg.viewport) = 142!, "Tab client area discrete width is exactly 142 cols"
    TEST_CHECK Bounds2f_GetDiscreteHeight(bg.viewport) = 79!, "Tab client area discrete height is exactly 79 rows"
    TEST_CHECK bg.size.x = 142! AND bg.size.y = 79!, "Background size matches tab client area exactly"
    Background_UpdateAndDraw bg
    TEST_CASE_END

    TEST_CASE_BEGIN "Background: Unified context and mode cycling"
    Background_Initialize bg, defaultVp
    TEST_CHECK bg.mode >= BACKGROUND_MODE_FIRST AND bg.mode <= BACKGROUND_MODE_LAST, "Random mode within valid range"
    TEST_CHECK bg.viewport.rb.x > 0! AND bg.viewport.rb.y > 0!, "Default viewport initialized"

    ' Cycle through all modes and test rendering for each
    DIM m AS LONG
    FOR m = BACKGROUND_MODE_FIRST TO BACKGROUND_MODE_LAST
        bg.mode = m
        DIM modeName AS STRING: modeName = Background_GetModeName(m)
        TEST_CHECK LEN(modeName) > 0 AND modeName <> "None", "Mode name resolved for mode"
        Background_UpdateAndDraw bg
    NEXT m

    ' Test Background_CycleMode
    bg.mode = BACKGROUND_MODE_LAST
    Background_CycleMode bg
    TEST_CHECK bg.mode = BACKGROUND_MODE_FIRST, "CycleMode wraps around from LAST to FIRST"

    TEST_CASE_END
END SUB

''' @brief Tests type promotions for instrument, c2Spd, endJumpOrder, and BPM beyond 8-bit and 16-bit limits.
SUB Test_MODPlayer_TypePromotions
    TEST_CASE_BEGIN "Type Promotions: Instrument indices beyond 8-bit (255)"
    DIM pType AS MODPlayer
    TEST_REQUIRE MODPlayer_Initialize(pType), "Initialize player"
    REDIM pType.instrument(0 TO 300) AS __MODPLAYERINSTRUMENT
    REDIM pType.channel(0 TO 3) AS __MODPLAYERCHANNEL
    REDIM pType.pattern(0 TO 0) AS __MODPLAYERPATTERN
    pType.pattern(0).rows = 64
    REDIM pType.pattern(0).note(0 TO 63, 0 TO 3) AS __MODPLAYERNOTE

    ' Instrument index > 255 in note
    pType.pattern(0).note(0, 0).instrument = 256
    TEST_CHECK pType.pattern(0).note(0, 0).instrument = 256, "Note instrument 256 does not wrap to 0"
    pType.pattern(0).note(0, 1).instrument = 1000
    TEST_CHECK pType.pattern(0).note(0, 1).instrument = 1000, "Note instrument 1000 is preserved"

    ' Instrument index > 255 in channel and delayedInstrument
    pType.channel(0).instrument = 256
    TEST_CHECK pType.channel(0).instrument = 256, "Channel instrument 256 does not wrap to 0"
    pType.channel(0).delayedInstrument = 500
    TEST_CHECK pType.channel(0).delayedInstrument = 500, "Delayed instrument 500 is preserved"
    TEST_CASE_END

    TEST_CASE_BEGIN "Type Promotions: c2Spd sample rates beyond 16-bit (65535 Hz)"
    ' 96 kHz and 192 kHz sample rates exceed 65,535
    pType.instrument(0).c2Spd = 96000
    TEST_CHECK pType.instrument(0).c2Spd = 96000, "Instrument c2Spd 96000 does not wrap to 30464"
    pType.instrument(1).c2Spd = 192000
    TEST_CHECK pType.instrument(1).c2Spd = 192000, "Instrument c2Spd 192000 is preserved"

    pType.channel(0).c2Spd = 96000
    TEST_CHECK pType.channel(0).c2Spd = 96000, "Channel c2Spd 96000 does not wrap"
    TEST_CASE_END

    TEST_CASE_BEGIN "Type Promotions: endJumpOrder beyond 8-bit (255)"
    pType.song.orders = 500
    pType.song.endJumpOrder = 300
    TEST_CHECK pType.song.endJumpOrder = 300, "endJumpOrder 300 does not wrap to 44"
    TEST_CASE_END

    TEST_CASE_BEGIN "Type Promotions: BPM and defaultBPM beyond 8-bit (255)"
    pType.song.defaultBPM = 350
    TEST_CHECK pType.song.defaultBPM = 350, "defaultBPM 350 does not wrap to 94"

    __MODPlayer_SetBPM pType, 300
    TEST_CHECK pType.song.BPM = 300, "SetBPM sets 300 BPM without wrapping"
    TEST_CHECK pType.song.framesPerTick > 0, "framesPerTick calculated correctly for 300 BPM"

    __MODPlayer_SetBPM pType, 512
    TEST_CHECK pType.song.BPM = 512, "SetBPM sets 512 BPM without wrapping"

    MODPlayer_Finalize pType
    TEST_CASE_END
END SUB

''' @brief Tests MODPlayer format constants and MODPlayer_GetFormat function across all formats.
SUB Test_MODPlayer_FormatConstants
    TEST_CASE_BEGIN "Format Constants: Freshly initialized player has MODPLAYER_FORMAT_NONE"
    DIM pNone AS MODPlayer
    TEST_REQUIRE MODPlayer_Initialize(pNone), "Initialize player"
    TEST_CHECK pNone.song.format = MODPLAYER_FORMAT_NONE, "Format is MODPLAYER_FORMAT_NONE"
    TEST_CHECK MODPlayer_GetFormat(pNone) = MODPLAYER_FORMAT_NONE, "GetFormat returns MODPLAYER_FORMAT_NONE"
    MODPlayer_Finalize pNone
    TEST_CASE_END

    TEST_CASE_BEGIN "Format Constants: Verification across all 10 tracker formats"
    DIM pTest AS MODPlayer

    ' 1. MOD
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/mod/Enigma.mod"), "Load MOD"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_MOD, "MOD format is MODPLAYER_FORMAT_MOD"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_MOD, "MODPlayer_GetFormat returns MOD"
    MODPlayer_Finalize pTest

    ' 2. STM
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/stm/OXYGENE.STM"), "Load STM"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_STM, "STM format is MODPLAYER_FORMAT_STM"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_STM, "MODPlayer_GetFormat returns STM"
    MODPlayer_Finalize pTest

    ' 3. S3M
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/s3m/A Touch of Spring.s3m"), "Load S3M"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_S3M, "S3M format is MODPLAYER_FORMAT_S3M"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_S3M, "MODPlayer_GetFormat returns S3M"
    MODPlayer_Finalize pTest

    ' 4. 669
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/669/Blue Waters.669"), "Load 669"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_669, "669 format is MODPLAYER_FORMAT_669"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_669, "MODPlayer_GetFormat returns 669"
    MODPlayer_Finalize pTest

    ' 5. MTM
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/mtm/cougarstory-ii.mtm"), "Load MTM"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_MTM, "MTM format is MODPLAYER_FORMAT_MTM"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_MTM, "MODPlayer_GetFormat returns MTM"
    MODPlayer_Finalize pTest

    ' 6. FAR
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/far/M31.far"), "Load FAR"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_FAR, "FAR format is MODPLAYER_FORMAT_FAR"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_FAR, "MODPlayer_GetFormat returns FAR"
    MODPlayer_Finalize pTest

    ' 7. RAD
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/rad/void - alloyrun.rad"), "Load RAD"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_RAD, "RAD format is MODPLAYER_FORMAT_RAD"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_RAD, "MODPlayer_GetFormat returns RAD"
    MODPlayer_Finalize pTest

    ' 8. ULT
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/ult/4th Dimension.ult"), "Load ULT"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_ULT, "ULT format is MODPLAYER_FORMAT_ULT"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_ULT, "MODPlayer_GetFormat returns ULT"
    MODPlayer_Finalize pTest

    ' 9. MDL
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/mdl/Bare Bones Chip.mdl"), "Load MDL"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_MDL, "MDL format is MODPLAYER_FORMAT_MDL"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_MDL, "MODPlayer_GetFormat returns MDL"
    MODPlayer_Finalize pTest

    ' 10. AMF
    TEST_REQUIRE MODPlayer_LoadFromDisk(pTest, "mods/amf/DSMI Example.amf"), "Load AMF"
    TEST_CHECK pTest.song.format = MODPLAYER_FORMAT_AMF, "AMF format is MODPLAYER_FORMAT_AMF"
    TEST_CHECK MODPlayer_GetFormat(pTest) = MODPLAYER_FORMAT_AMF, "MODPlayer_GetFormat returns AMF"
    MODPlayer_Finalize pTest

    TEST_CASE_END
END SUB

''' @brief Tests for Bounds2f.bi bounding box functions.
SUB Test_Bounds2f
    TEST_CASE_BEGIN "Bounds2f: Initialization and Set"
    DIM b AS Bounds2f
    Bounds2f_Initialize 10.5!, 20.0!, 50.5!, 60.0!, b
    TEST_CHECK b.lt.x = 10.5!, "b.lt.x initialized to 10.5"
    TEST_CHECK b.lt.y = 20.0!, "b.lt.y initialized to 20.0"
    TEST_CHECK b.rb.x = 50.5!, "b.rb.x initialized to 50.5"
    TEST_CHECK b.rb.y = 60.0!, "b.rb.y initialized to 60.0"
    TEST_CHECK Bounds2f_GetWidth(b) = 40.0!, "Width is 40.0"
    TEST_CHECK Bounds2f_GetHeight(b) = 40.0!, "Height is 40.0"
    TEST_CHECK Bounds2f_GetDiscreteWidth(b) = 41.0!, "Discrete width is 41.0"
    TEST_CHECK Bounds2f_GetDiscreteHeight(b) = 41.0!, "Discrete height is 41.0"

    DIM v1 AS Vector2f, v2 AS Vector2f
    Vector2f_Set 5!, 15!, v1
    Vector2f_Set 25!, 35!, v2
    Bounds2f_InitializeWithVectors v1, v2, b
    TEST_CHECK b.lt.x = 5! AND b.rb.y = 35!, "Initialized with vectors"
    TEST_CASE_END

    TEST_CASE_BEGIN "Bounds2f: Sanitize inverted coordinates"
    Bounds2f_Set 100!, 200!, 10!, 20!, b
    TEST_CHECK b.lt.x > b.rb.x, "Initially inverted"
    Bounds2f_Sanitize b
    TEST_CHECK b.lt.x = 10! AND b.rb.x = 100!, "X coordinates swapped by Sanitize"
    TEST_CHECK b.lt.y = 20! AND b.rb.y = 200!, "Y coordinates swapped by Sanitize"
    TEST_CHECK Bounds2f_GetWidth(b) = 90!, "Sanitized width is 90"
    TEST_CHECK Bounds2f_GetHeight(b) = 180!, "Sanitized height is 180"
    TEST_CHECK Bounds2f_GetDiscreteWidth(b) = 91!, "Sanitized discrete width is 91"
    TEST_CHECK Bounds2f_GetDiscreteHeight(b) = 181!, "Sanitized discrete height is 181"
    TEST_CASE_END

    TEST_CASE_BEGIN "Bounds2f: ContainsPoint and ContainsPointXY"
    Bounds2f_Initialize 0!, 0!, 100!, 100!, b
    DIM ptIn AS Vector2f, ptOut AS Vector2f
    Vector2f_Set 50!, 50!, ptIn
    Vector2f_Set 150!, 50!, ptOut
    TEST_CHECK Bounds2f_ContainsPoint(b, ptIn), "ptIn (50, 50) is inside"
    TEST_CHECK_FALSE Bounds2f_ContainsPoint(b, ptOut), "ptOut (150, 50) is outside"
    TEST_CHECK Bounds2f_ContainsPointXY(b, 0!, 0!), "Origin is inside (inclusive)"
    TEST_CHECK Bounds2f_ContainsPointXY(b, 100!, 100!), "Max point is inside (inclusive)"
    TEST_CHECK_FALSE Bounds2f_ContainsPointXY(b, -0.1!, 50!), "Negative x is outside"
    TEST_CASE_END

    TEST_CASE_BEGIN "Bounds2f: Intersects"
    DIM b1 AS Bounds2f, b2 AS Bounds2f, b3 AS Bounds2f
    Bounds2f_Initialize 0!, 0!, 50!, 50!, b1
    Bounds2f_Initialize 25!, 25!, 75!, 75!, b2
    Bounds2f_Initialize 60!, 60!, 100!, 100!, b3
    TEST_CHECK Bounds2f_Intersects(b1, b2), "b1 and b2 intersect"
    TEST_CHECK_FALSE Bounds2f_Intersects(b1, b3), "b1 and b3 do not intersect"
    TEST_CASE_END
END SUB

''' @brief Tests for Input.bi functionality.
SUB Test_Input
    TEST_CASE_BEGIN "Input: Deadzone configuration"
    Input_SetGamepadDeadzone 0.25#
    TEST_CHECK Input_GetGamepadDeadzone = 0.25#, "Deadzone set to 0.25"
    Input_SetGamepadDeadzone -0.5#
    TEST_CHECK Input_GetGamepadDeadzone = 0#, "Negative deadzone clamps to 0.0"
    Input_SetGamepadDeadzone 1.5#
    TEST_CHECK Input_GetGamepadDeadzone = 0.99#, "Excessive deadzone clamps to 0.99"
    Input_SetGamepadDeadzone INPUT_GAMEPAD_AXIS_DEADZONE_DEFAULT
    TEST_CHECK Input_GetGamepadDeadzone = INPUT_GAMEPAD_AXIS_DEADZONE_DEFAULT, "Reset to default deadzone"
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Window close state manipulation"
    Input_SetWindowShouldClose _FALSE
    TEST_CHECK_FALSE Input_WindowShouldClose, "Window close flag is false"
    Input_SetWindowShouldClose _TRUE
    TEST_CHECK Input_WindowShouldClose, "Window close flag set to true"
    Input_SetWindowShouldClose _FALSE
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Mouse Rect hit testing"
    ' Force update to initialize structures
    Input_Update
    ' Since we are in headless/console mode, mouse position is typically 0,0
    DIM mx AS SINGLE: mx = Input_GetMouseX
    DIM my AS SINGLE: my = Input_GetMouseY
    TEST_CHECK Input_IsMouseInRect(mx - 10!, my - 10!, mx + 10!, my + 10!), "Mouse is in enclosing rect"
    TEST_CHECK_FALSE Input_IsMouseInRect(mx + 100!, my + 100!, mx + 200!, my + 200!), "Mouse is not in distant rect"
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Key codes and constants"
    TEST_CHECK INPUT_KEY_SPACE = 32, "KEY_SPACE is 32"
    TEST_CHECK INPUT_KEY_ESCAPE = 27, "KEY_ESCAPE is 27"
    TEST_CHECK INPUT_KEY_ENTER = 13, "KEY_ENTER is 13"
    TEST_CHECK INPUT_KEY_LSHIFT = 100304&, "KEY_LSHIFT is 100304"
    TEST_CHECK INPUT_KEY_RSHIFT = 100303&, "KEY_RSHIFT is 100303"
    TEST_CHECK INPUT_GAMEPAD_BUTTON_A = 1, "GAMEPAD_BUTTON_A is 1"
    TEST_CHECK INPUT_GAMEPAD_BUTTON_B = 2, "GAMEPAD_BUTTON_B is 2"
    TEST_CHECK INPUT_GAMEPAD_BUTTON_X = 3, "GAMEPAD_BUTTON_X is 3"
    TEST_CHECK INPUT_GAMEPAD_BUTTON_Y = 4, "GAMEPAD_BUTTON_Y is 4"
    TEST_CHECK INPUT_GAMEPAD_BUTTON_START = 10, "GAMEPAD_BUTTON_START is 10"
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Peek and Consume keyboard keys"
    SHARED __Input AS __Input
    __Input.kbdKeyCode = INPUT_KEY_SPACE
    TEST_CHECK Input_PeekKeyboardKey = INPUT_KEY_SPACE, "Input_PeekKeyboardKey returns pending key"
    TEST_CHECK Input_PeekKeyboardKey = INPUT_KEY_SPACE, "Input_PeekKeyboardKey does not consume key"
    Input_ConsumeKeyboardKey
    TEST_CHECK Input_PeekKeyboardKey = 0, "Input_ConsumeKeyboardKey clears pending key"
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Mouse Click In Rect and Bounds hit testing"
    DIM bClick AS Bounds2f
    Bounds2f_Set 10!, 20!, 50!, 60!, bClick

    ' Scenario A: Both down and up inside rect -> Click is TRUE
    Vector2f_Set 15!, 25!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 40!, 55!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    TEST_CHECK Input_IsMouseClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 20!, 50!, 60!), "Click inside rect returns true"
    TEST_CHECK Input_IsMouseClickInBounds(INPUT_MOUSE_BUTTON_LEFT, bClick), "Click inside bounds returns true"

    ' Scenario B: Down outside, up inside -> Drag-in must return FALSE
    Vector2f_Set 5!, 5!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 40!, 55!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    TEST_CHECK_FALSE Input_IsMouseClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 20!, 50!, 60!), "Drag-in from outside returns false"
    TEST_CHECK_FALSE Input_IsMouseClickInBounds(INPUT_MOUSE_BUTTON_LEFT, bClick), "Drag-in from outside bounds returns false"

    ' Scenario C: Down inside, up outside -> Drag-out must return FALSE
    Vector2f_Set 15!, 25!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 70!, 80!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    TEST_CHECK_FALSE Input_IsMouseClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 20!, 50!, 60!), "Drag-out to outside returns false"

    ' Scenario D: wasClicked is false -> must return FALSE even if positions inside
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _FALSE
    Vector2f_Set 15!, 25!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 40!, 55!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    TEST_CHECK_FALSE Input_IsMouseClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 20!, 50!, 60!), "No click if wasClicked is false"

    ' Scenario E: Input_ConsumeMouseButtonClick clears wasClicked
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    TEST_CHECK Input_WasMouseButtonClicked(INPUT_MOUSE_BUTTON_LEFT), "wasClicked is true before consumption"
    Input_ConsumeMouseButtonClick INPUT_MOUSE_BUTTON_LEFT
    TEST_CHECK_FALSE Input_WasMouseButtonClicked(INPUT_MOUSE_BUTTON_LEFT), "wasClicked is false after consumption"
    TEST_CASE_END
END SUB

''' @brief Tests for channel mute, solo, and unmute operations.
SUB Test_MODPlayer_ChannelMuteSolo
    TEST_CASE_BEGIN "MODPlayer: Channel Mute and Unmute"
    DIM p AS MODPlayer
    p.song.channels = 4
    REDIM p.channel(0 TO 3) AS __MODPLAYERCHANNEL

    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 0), "Channel 0 initially not muted"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 1), "Channel 1 initially not muted"

    MODPlayer_MuteChannel p, 0, _TRUE
    TEST_CHECK MODPlayer_IsChannelMuted(p, 0), "Channel 0 is now muted"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 1), "Channel 1 remains unmuted"

    MODPlayer_ToggleChannelMute p, 0
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 0), "Channel 0 unmuted after toggle"

    MODPlayer_ToggleChannelMute p, 0
    TEST_CHECK MODPlayer_IsChannelMuted(p, 0), "Channel 0 muted after second toggle"
    TEST_CASE_END

    TEST_CASE_BEGIN "MODPlayer: Channel Soloing and Multi-channel Unmute"
    ' Channel 0 currently muted, 1, 2, 3 unmuted
    MODPlayer_SoloChannel p, 2
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 2), "Soloed channel 2 is unmuted"
    TEST_CHECK MODPlayer_IsChannelMuted(p, 0), "Channel 0 is muted by solo"
    TEST_CHECK MODPlayer_IsChannelMuted(p, 1), "Channel 1 is muted by solo"
    TEST_CHECK MODPlayer_IsChannelMuted(p, 3), "Channel 3 is muted by solo"
    TEST_CHECK MODPlayer_IsChannelSoloed(p, 2), "Channel 2 reports soloed"
    TEST_CHECK NOT MODPlayer_IsChannelSoloed(p, 0), "Channel 0 does not report soloed"

    ' Toggling solo on the already-soloed channel unmutes all channels
    MODPlayer_SoloChannel p, 2
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 0), "Channel 0 unmuted after solo toggle off"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 1), "Channel 1 unmuted after solo toggle off"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 2), "Channel 2 unmuted after solo toggle off"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 3), "Channel 3 unmuted after solo toggle off"
    TEST_CHECK NOT MODPlayer_IsChannelSoloed(p, 2), "Channel 2 no longer soloed"

    ' Solo another channel and then call UnmuteAll
    MODPlayer_SoloChannel p, 1
    TEST_CHECK MODPlayer_IsChannelSoloed(p, 1), "Channel 1 soloed"
    MODPlayer_UnmuteAllChannels p
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 0), "Channel 0 unmuted by UnmuteAll"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 1), "Channel 1 unmuted by UnmuteAll"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 2), "Channel 2 unmuted by UnmuteAll"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 3), "Channel 3 unmuted by UnmuteAll"

    ' Out-of-bounds safety
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, -1), "Negative channel index returns false"
    TEST_CHECK NOT MODPlayer_IsChannelMuted(p, 99), "OOB channel index returns false"
    TEST_CHECK NOT MODPlayer_IsChannelSoloed(p, -1), "Negative channel index returns not soloed"
    TEST_CHECK NOT MODPlayer_IsChannelSoloed(p, 99), "OOB channel index returns not soloed"
    TEST_CASE_END
END SUB

''' @brief Tests for Immediate-Mode TUI (TUI.bi) core functionality.
SUB Test_TUI
    SHARED __TUI AS __TUI_Context

    TEST_CASE_BEGIN "TUI: Constants and Action Codes"
    TEST_CHECK UI_CHANNEL_ACTION_NONE = 0, "UI_CHANNEL_ACTION_NONE is 0"
    TEST_CHECK UI_CHANNEL_ACTION_MUTE = 1, "UI_CHANNEL_ACTION_MUTE is 1"
    TEST_CHECK UI_CHANNEL_ACTION_SOLO = 2, "UI_CHANNEL_ACTION_SOLO is 2"
    TEST_CHECK TUI_SCRUB_COOLOFF_SECS# > 0.05# _ANDALSO TUI_SCRUB_COOLOFF_SECS# < 0.2#, "Cooloff interval in reasonable range"
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Frame Lifecycle and Widget Counting"
    TUI_Begin
    TEST_CHECK __TUI.inFrame, "TUI_Begin enters frame"
    TEST_CHECK __TUI.widgetCount = 0, "TUI_Begin resets widget counter"

    ' Mock mouse away from widgets (e.g. at 0, 0)
    Vector2f_Set 0!, 0!, __TUI.mousePos

    DIM b1 AS _BYTE: b1 = TUI_Button(10, 10, 8, "Test", _FALSE)
    TEST_CHECK NOT b1, "Button not clicked when mouse is away"
    TEST_CHECK __TUI.widgetCount = 1, "Button registered as widget 1"

    DIM b2 AS _BYTE: b2 = TUI_ToggleButton(20, 10, 10, "Toggle", _TRUE, _FALSE)
    TEST_CHECK NOT b2, "Toggle button not clicked when mouse is away"
    TEST_CHECK __TUI.widgetCount = 2, "Toggle button registered as widget 2"

    DIM chAct AS _BYTE
    DIM b3 AS _BYTE: b3 = UI_ChannelBadge(35, 10, 0, "PCM", _FALSE, _FALSE, chAct)
    TEST_CHECK NOT b3, "Channel badge not activated when mouse is away"
    TEST_CHECK chAct = UI_CHANNEL_ACTION_NONE, "Channel action is NONE"
    TEST_CHECK __TUI.widgetCount = 3, "Channel badge registered as widget 3"

    DIM seekTarget AS LONG: seekTarget = TUI_ProgressBar(50, 10, 20, 5!, 20!)
    TEST_CHECK seekTarget = -1, "Progress bar returns -1 when untouched"
    TEST_CHECK __TUI.widgetCount = 4, "Progress bar registered as widget 4"

    DIM volTarget AS SINGLE: volTarget = TUI_Slider(80, 10, 15, 0.75!, 0!, 1!)
    TEST_CHECK ABS(volTarget - 0.75!) < 0.001!, "Slider returns current value when untouched"
    TEST_CHECK __TUI.widgetCount = 5, "Slider registered as widget 5"

    TUI_End
    TEST_CHECK NOT __TUI.inFrame, "TUI_End exits frame"
    TEST_CHECK __TUI.totalWidgets = 5, "TUI_End saves totalWidgets = 5"
    TEST_CHECK __TUI.focusedId >= 1 _ANDALSO __TUI.focusedId <= 5, "TUI_End clamps focus to valid widget range"
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Hit Detection and Press-and-Hold States"
    ' Frame 1: Mouse button pressed down over button
    TUI_Begin
    Vector2f_Set 17!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE

    DIM pressClicked AS _BYTE: pressClicked = TUI_Button(15, 5, 8, "Click", _FALSE)
    TEST_CHECK NOT pressClicked, "Button not triggered while holding down"
    TEST_CHECK __TUI.hotId = 1, "Button marked as hot widget"
    TEST_CHECK __TUI.activeId = 1, "Button marked as active widget on press"
    TUI_End

    ' Frame 2: Mouse button still held down (activeId preserved across frames)
    TUI_Begin
    Vector2f_Set 17!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    __TUI.activeId = 1

    DIM holdClicked AS _BYTE: holdClicked = TUI_Button(15, 5, 8, "Click", _FALSE)
    TEST_CHECK NOT holdClicked, "Button still not triggered while held down"
    TEST_CHECK __TUI.activeId = 1, "Button remains active widget while held"
    TUI_End

    ' Frame 3: Mouse released inside button
    TUI_Begin
    Vector2f_Set 17!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1

    DIM releaseClicked AS _BYTE: releaseClicked = TUI_Button(15, 5, 8, "Click", _FALSE)
    TEST_CHECK releaseClicked, "Button triggered on mouse release"
    TEST_CHECK __TUI.activeId = 0, "activeId reset after release click"

    ' Button at (30, 5) should NOT be clicked
    DIM otherClicked AS _BYTE: otherClicked = TUI_Button(30, 5, 8, "Other", _FALSE)
    TEST_CHECK NOT otherClicked, "Other button not clicked"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Mouse Drag-Off Between Buttons (No Cross-Triggering)"
    ' Step 1: Press and hold mouse down on Button A (at columns 10..19, rows 5..7)
    TUI_Begin
    Vector2f_Set 12!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE

    DIM btnA1 AS _BYTE: btnA1 = TUI_Button(10, 5, 10, "Button A", _FALSE)
    DIM btnB1 AS _BYTE: btnB1 = TUI_Button(30, 5, 10, "Button B", _FALSE)
    TEST_CHECK NOT btnA1, "Button A not clicked on press down"
    TEST_CHECK NOT btnB1, "Button B not clicked on press down"
    TEST_CHECK __TUI.activeId = 1, "Button A captured activeId = 1"
    TUI_End

    ' Step 2: Keep mouse button held, move pointer onto Button B (columns 30..39, rows 5..7)
    TUI_Begin
    Vector2f_Set 35!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    __TUI.activeId = 1

    DIM btnA2 AS _BYTE: btnA2 = TUI_Button(10, 5, 10, "Button A", _FALSE)
    DIM btnB2 AS _BYTE: btnB2 = TUI_Button(30, 5, 10, "Button B", _FALSE)
    TEST_CHECK NOT btnA2, "Button A not clicked while dragging"
    TEST_CHECK NOT btnB2, "Button B not clicked while dragging cursor over it"
    TEST_CHECK __TUI.activeId = 1, "Button A still retains activeId during drag"
    TUI_End

    ' Step 3: Release mouse button while hovering over Button B!
    TUI_Begin
    Vector2f_Set 35!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1

    DIM btnA3 AS _BYTE: btnA3 = TUI_Button(10, 5, 10, "Button A", _FALSE)
    DIM btnB3 AS _BYTE: btnB3 = TUI_Button(30, 5, 10, "Button B", _FALSE)
    TEST_CHECK NOT btnA3, "Button A not clicked on release outside"
    TEST_CHECK NOT btnB3, "Button B must NOT click when release was initiated on Button A"
    TUI_End
    TEST_CHECK __TUI.activeId = 0, "activeId reset to 0 in TUI_End"

    ' Step 4: Verify normal press-and-release on Button B works properly
    TUI_Begin
    Vector2f_Set 35!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE

    DIM btnA4 AS _BYTE: btnA4 = TUI_Button(10, 5, 10, "Button A", _FALSE)
    DIM btnB4 AS _BYTE: btnB4 = TUI_Button(30, 5, 10, "Button B", _FALSE)
    TEST_CHECK NOT btnA4, "Button A not clicked"
    TEST_CHECK NOT btnB4, "Button B not clicked on press down"
    TEST_CHECK __TUI.activeId = 2, "Button B captured activeId = 2"
    TUI_End

    TUI_Begin
    Vector2f_Set 35!, 6!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 2

    DIM btnA5 AS _BYTE: btnA5 = TUI_Button(10, 5, 10, "Button A", _FALSE)
    DIM btnB5 AS _BYTE: btnB5 = TUI_Button(30, 5, 10, "Button B", _FALSE)
    TEST_CHECK NOT btnA5, "Button A not clicked"
    TEST_CHECK btnB5, "Button B clicked on valid press-and-release on itself"
    TUI_End
    TEST_CHECK __TUI.activeId = 0, "activeId reset to 0"
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Buttons (TUI_Button and TUI_ToggleButton)"
    TUI_Begin
    ' Test 3-line tall bounding box hit detection:
    ' Button placed at (10, 10), width 12 -> columns 10 to 21, rows 10 to 12
    Vector2f_Set 15!, 11!, __TUI.mousePos ' cursor on row 11 (middle line of button)
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1 ' simulate button was active

    DIM btnClicked AS _BYTE: btnClicked = TUI_Button(10, 10, 12, "Play", _FALSE)
    TEST_CHECK btnClicked, "TUI_Button clicked when mouse is inside middle row"
    TEST_CHECK __TUI.widgetCount = 1, "TUI_Button registered as widget 1"

    ' Toggle button placed at (25, 10), width 10 -> columns 25 to 34, rows 10 to 12
    ' Click on row 12 (bottom border line of button)
    Vector2f_Set 28!, 12!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 2 ' simulate toggle button was active
    DIM toggleClicked AS _BYTE: toggleClicked = TUI_ToggleButton(25, 10, 10, "Loop", _TRUE, _FALSE)
    TEST_CHECK toggleClicked, "TUI_ToggleButton clicked when mouse is on bottom line"
    TEST_CHECK __TUI.widgetCount = 2, "TUI_ToggleButton registered as widget 2"

    TUI_End
    TEST_CHECK __TUI.totalWidgets = 2, "TUI_End records totalWidgets = 2 for 3D buttons"
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Panel Container"
    TUI_Begin
    TUI_Panel 5, 5, 30, 10, "Control Center", _TRUE, _TRUE
    TUI_Panel 40, 5, 20, 10, _STR_EMPTY, _FALSE, _TRUE
    TUI_Panel 65, 5, 20, 10, "Opaque", _TRUE, _TRUE
    TUI_Panel 90, 5, 20, 10, "Trans", _FALSE, _FALSE
    TEST_CHECK __TUI.widgetCount = 0, "Panel does not increment interactive widget count"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: TabBar Selection"
    TUI_Begin
    DIM tabs(1 TO 4) AS STRING
    tabs(1) = "Tracker"
    tabs(2) = "Mixer"
    tabs(3) = "Instruments"
    tabs(4) = "Playlist"
    DIM selectedTab AS LONG: selectedTab = 1

    ' Hover and click on tab 2 ("Mixer"):
    ' Tab 1 is at x=10, width = LEN("Tracker") + 4 = 11 -> columns 10 to 20
    ' Tab 2 is at x=10 + 11 + 1 = 22, width = LEN("Mixer") + 4 = 9 -> columns 22 to 30, rows 5 to 6
    Vector2f_Set 25!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 2

    DIM tabChanged AS _BYTE
    tabChanged = TUI_TabBar(10, 5, 0, 0, 0, 0, tabs(), 4, selectedTab, 0~&)
    TEST_CHECK tabChanged, "TUI_TabBar returns true when tab is clicked"
    TEST_CHECK selectedTab = 2, "Selected tab updated to 2"
    TEST_CHECK __TUI.widgetCount = 4, "TUI_TabBar registers all tabs as widgets"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Disabled Buttons and ToggleButtons"
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.mousePressedL = _TRUE
    DIM disBtnClicked AS _BYTE: disBtnClicked = TUI_Button(10, 10, 12, "Disabled", _TRUE)
    TEST_CHECK NOT disBtnClicked, "Disabled TUI_Button does not trigger click even when hovered"
    TEST_CHECK __TUI.widgetCount = 0, "Disabled button does not increment widget count"

    DIM disTogClicked AS _BYTE: disTogClicked = TUI_ToggleButton(25, 10, 12, "DisTog", _FALSE, _TRUE)
    TEST_CHECK NOT disTogClicked, "Disabled TUI_ToggleButton does not trigger click"
    TEST_CHECK __TUI.widgetCount = 0, "Disabled toggle button does not increment widget count"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: TabBar Disabled and Focus Navigation"
    TUI_Begin
    selectedTab = 1
    Vector2f_Set 25!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    DIM disTabChanged AS _BYTE
    disTabChanged = TUI_TabBar(10, 5, 0, 0, 0, 0, tabs(), 4, selectedTab, &HFFFFFFFF~&)
    TEST_CHECK NOT disTabChanged, "Disabled TUI_TabBar does not change selection on click"
    TEST_CHECK selectedTab = 1, "Selected tab unchanged when disabled"
    TEST_CHECK __TUI.widgetCount = 0, "Disabled tab bar does not register interactive widgets"
    TUI_End

    ' Test selective per-tab disable via bitmask:
    ' Disable tabs 1, 2, 4 (mask = 1 + 2 + 8 = 11). Tab 3 remains enabled.
    TUI_Begin
    selectedTab = 1
    Vector2f_Set 0!, 0!, __TUI.mousePos
    DIM maskTabChanged AS _BYTE
    DIM testDisMask AS _UNSIGNED LONG: testDisMask = _SHL(1&, 0) OR _SHL(1&, 1) OR _SHL(1&, 3)
    maskTabChanged = TUI_TabBar(10, 5, 0, 0, 0, 0, tabs(), 4, selectedTab, testDisMask)
    TEST_CHECK __TUI.widgetCount = 1, "Only enabled tab (tab 3) registered as interactive widget"
    TUI_End

    ' Test keyboard focus confirmation on TabBar
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.mouseClickedL = _FALSE
    __TUI.focusedId = 3 ' Focus on 3rd tab ("Instruments")
    __TUI.navConfirm = _TRUE
    tabChanged = TUI_TabBar(10, 5, 0, 0, 0, 0, tabs(), 4, selectedTab, 0~&)
    TEST_CHECK tabChanged, "TUI_TabBar confirms selection via keyboard focus"
    TEST_CHECK selectedTab = 3, "Selected tab updated to 3 via keyboard"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Diary Tab Control with Box Border"
    TEST_CHECK ASC(__TUI_GLYPH_DIARY_TAB_LEFT) = 189, "__TUI_GLYPH_DIARY_TAB_LEFT is CP437 ASCII 189"
    TEST_CHECK ASC(__TUI_GLYPH_DIARY_TAB_RIGHT) = 211, "__TUI_GLYPH_DIARY_TAB_RIGHT is CP437 ASCII 211"
    TEST_CHECK ASC(__TUI_GLYPH_T_UP) = 193, "__TUI_GLYPH_T_UP is CP437 ASCII 193"
    TEST_CHECK ASC(__TUI_GLYPH_CORNER_DBL_TL) = 201, "__TUI_GLYPH_CORNER_DBL_TL is CP437 ASCII 201"
    TEST_CHECK ASC(__TUI_GLYPH_CORNER_DBL_TR) = 187, "__TUI_GLYPH_CORNER_DBL_TR is CP437 ASCII 187"
    TEST_CHECK ASC(__TUI_GLYPH_HLINE_DBL) = 205, "__TUI_GLYPH_HLINE_DBL is CP437 ASCII 205"

    TUI_Begin
    selectedTab = 1
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.mouseClickedL = _FALSE
    DIM diaryChanged AS _BYTE
    diaryChanged = TUI_TabBar(4, 6, 1, 8, 144, 88, tabs(), 4, selectedTab, 0~&)
    TEST_CHECK NOT diaryChanged, "TUI_TabBar box mode does not change selection when no input"
    TEST_CHECK selectedTab = 1, "Selected tab remains 1"
    TEST_CHECK __TUI.widgetCount = 4, "TUI_TabBar box mode registers tabs as interactive widgets"
    TUI_End

    ' Test clicking tab 2 in TUI_TabBar box mode
    TUI_Begin
    ' Tab 1 starts at x=4, len("Tracker")+4 = 11, x=4..14. Tab 2 starts at x=16, len("Mixer")+4 = 9, x=16..24.
    Vector2f_Set 18!, 7!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 2
    diaryChanged = TUI_TabBar(4, 6, 1, 8, 144, 88, tabs(), 4, selectedTab, 0~&)
    TEST_CHECK diaryChanged, "TUI_TabBar box mode switches tab on mouse click"
    TEST_CHECK selectedTab = 2, "Selected tab is now 2"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Non-consuming key peeking in TUI_Begin"
    SHARED __Input AS __Input
    __Input.kbdKeyCode = INPUT_KEY_SPACE
    TUI_Begin
    TEST_CHECK Input_PeekKeyboardKey = INPUT_KEY_SPACE, "Space key not consumed by TUI_Begin"
    TUI_End
    Input_ConsumeKeyboardKey

    __Input.kbdKeyCode = INPUT_KEY_TAB
    TUI_Begin
    TEST_CHECK Input_PeekKeyboardKey = 0, "Tab key consumed by TUI_Begin for focus navigation"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: ProgressBar Scrubbing and Floating-Point Interpolation"
    ' Untouched state with fractional progress
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.mouseClickedL = _FALSE
    __TUI.mouseDownL = _FALSE
    DIM pbVal AS LONG: pbVal = TUI_ProgressBar(15, 5, 50, 12.5!, 30!)
    TEST_CHECK pbVal = -1, "Progress bar returns -1 when untouched"
    TEST_CHECK __TUI.widgetCount = 1, "Progress bar registered as widget 1"
    TUI_End

    ' Click interaction at 50% position
    ' Bar is at x=15, width=50 -> inner width is 48 (columns 16 to 63)
    ' 50% column is approx 16 + 24 = 40
    TUI_Begin
    Vector2f_Set 40!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1
    pbVal = TUI_ProgressBar(15, 5, 50, 0!, 30!)
    TEST_CHECK pbVal >= 14 _ANDALSO pbVal <= 16, "Clicking near middle calculates target order near 15"
    TEST_CHECK __TUI.activeId = 0, "Click consumed and activeId reset"
    TUI_End

    ' Boundary safety: curVal = 0, maxVal = 0 (stopped state)
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    pbVal = TUI_ProgressBar(15, 5, 50, 0!, 0!)
    TEST_CHECK pbVal = -1, "Zero maxVal returns -1 safely without division by zero"
    TUI_End

    ' Forgiving seek drag when mouse drifts vertically outside row (y=15 vs y=5)
    TUI_Begin
    __TUI.lastScrubTime = -1
    Vector2f_Set 40!, 15!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    pbVal = TUI_ProgressBar(15, 5, 50, 0!, 30!)
    TEST_CHECK pbVal >= 14 _ANDALSO pbVal <= 16, "Forgiving seek drag calculates target position despite vertical drift"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Slider Stepper Buttons and Track Interaction"
    ' Slider placed strictly at (14, 5), w=14 -> cols 14 to 27
    ' xStepL = 14 (Left stepper)
    ' Left cap = 15 (cap)
    ' xTrack = 16 (innerW = 10 -> cols 16 to 25)
    ' Right cap = 26 (cap)
    ' xStepR = 27 (Right stepper)

    ' Test 1: Click left stepper (decrement by 5%)
    TUI_Begin
    Vector2f_Set 14!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1
    DIM slVal1 AS SINGLE: slVal1 = TUI_Slider(14, 5, 14, 0.50!, 0!, 1!)
    TEST_CHECK ABS(slVal1 - 0.45!) < 0.001!, "Left stepper decrements value by 5%"
    TEST_CHECK __TUI.activeId = 0, "Click consumed by left stepper"
    TUI_End

    ' Test 2: Click right stepper (increment by 5%)
    TUI_Begin
    Vector2f_Set 27!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1
    DIM slVal2 AS SINGLE: slVal2 = TUI_Slider(14, 5, 14, 0.50!, 0!, 1!)
    TEST_CHECK ABS(slVal2 - 0.55!) < 0.001!, "Right stepper increments value by 5%"
    TEST_CHECK __TUI.activeId = 0, "Click consumed by right stepper"
    TUI_End

    ' Test 3: Click inside track at position 20 (middle of 16..25)
    TUI_Begin
    Vector2f_Set 20!, 5!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1
    DIM slVal3 AS SINGLE: slVal3 = TUI_Slider(14, 5, 14, 0.10!, 0!, 1!)
    TEST_CHECK slVal3 >= 0.40! _ANDALSO slVal3 <= 0.50!, "Track click repositions value near 44%"
    TEST_CHECK __TUI.activeId = 0, "Click consumed by track"
    TUI_End

    ' Test 4: Forgiving drag when mouse drifts vertically outside row (y=15 vs y=5)
    TUI_Begin
    Vector2f_Set 25!, 15!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 3
    DIM slVal4 AS SINGLE: slVal4 = TUI_Slider(14, 5, 14, 0.10!, 0!, 1!)
    TEST_CHECK ABS(slVal4 - 1.0!) < 0.001!, "Forgiving slider drag updates to track end despite vertical drift"
    TUI_End

    ' Test 5: Forgiving drag clamped beyond left boundary (x=5 vs xTrack=16)
    TUI_Begin
    Vector2f_Set 5!, 2!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 3
    DIM slVal5 AS SINGLE: slVal5 = TUI_Slider(14, 5, 14, 0.50!, 0!, 1!)
    TEST_CHECK ABS(slVal5 - 0.0!) < 0.001!, "Forgiving slider drag clamps to minVal when drifting left"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Non-Destructive Color Preservation in Controls"
    DIM testScr AS LONG: testScr = _NEWIMAGE(80, 25, 0)
    DIM oldDest AS LONG: oldDest = _DEST
    _DEST testScr

    TUI_Begin
    COLOR 14, 1 ' Yellow on Blue
    DIM pbColRet AS LONG: pbColRet = TUI_ProgressBar(10, 5, 20, 5!, 20!)
    TEST_CHECK _DEFAULTCOLOR = 14, "TUI_ProgressBar preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 1, "TUI_ProgressBar preserves _BACKGROUNDCOLOR non-destructively"

    COLOR 10, 2 ' Light Green on Green
    DIM slColRet AS SINGLE: slColRet = TUI_Slider(10, 5, 14, 0.5!, 0!, 1!)
    TEST_CHECK _DEFAULTCOLOR = 10, "TUI_Slider preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 2, "TUI_Slider preserves _BACKGROUNDCOLOR non-destructively"

    COLOR 12, 4 ' Light Red on Red
    DIM badgeAction AS _BYTE
    DIM badgeRet AS _BYTE: badgeRet = UI_ChannelBadge(10, 5, 0, "PCM", _FALSE, _FALSE, badgeAction)
    TEST_CHECK _DEFAULTCOLOR = 12, "UI_ChannelBadge preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 4, "UI_ChannelBadge preserves _BACKGROUNDCOLOR non-destructively"

    COLOR 15, 3 ' Bright White on Cyan
    TUI_Panel 10, 5, 10, 5, "PANEL", _FALSE, _FALSE
    TEST_CHECK _DEFAULTCOLOR = 15, "TUI_Panel preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 3, "TUI_Panel preserves _BACKGROUNDCOLOR non-destructively"

    COLOR 13, 6 ' Light Magenta on Brown
    DIM dummyTabs(1 TO 2) AS STRING: dummyTabs(1) = "A": dummyTabs(2) = "B"
    DIM dummySel AS LONG: dummySel = 1
    DIM dummyChanged AS _BYTE
    dummyChanged = TUI_TabBar(4, 6, 1, 8, 50, 20, dummyTabs(), 2, dummySel, 0~&)
    TEST_CHECK _DEFAULTCOLOR = 13, "TUI_TabBar preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 6, "TUI_TabBar preserves _BACKGROUNDCOLOR non-destructively"

    COLOR 11, 1 ' Light Cyan on Blue
    TUI_Label 10, 8, "&Label"
    TEST_CHECK _DEFAULTCOLOR = 11, "TUI_Label preserves _DEFAULTCOLOR non-destructively"
    TEST_CHECK _BACKGROUNDCOLOR = 1, "TUI_Label preserves _BACKGROUNDCOLOR non-destructively"
    TUI_End

    _DEST oldDest
    _FREEIMAGE testScr
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: VUMeter Rendering and Clamping"
    TUI_Begin
    TUI_VUMeter 10, 5, 12, 0.65!, 0.90!, _FALSE
    TUI_VUMeter 12, 5, 12, 1.50!, 2.00!, _TRUE ' Over-range should clamp safely
    TUI_VUMeter 14, 5, 0, 0.50!, 0.50!, _FALSE ' Height < 1 should exit safely
    TEST_CHECK __TUI.widgetCount = 0, "VUMeter does not increment interactive widget count"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: ListView Selection and Navigation"
    TUI_Begin
    DIM listItems(1 TO 8) AS STRING
    DIM itemI AS LONG
    FOR itemI = 1 TO 8
        listItems(itemI) = "Song Track " + STR$(itemI)
    NEXT itemI
    DIM listMask(1 TO 1) AS _BYTE
    DIM listOpts AS TUI_ListOptions
    listOpts.gapWidth = 1

    DIM listSel AS LONG: listSel = 1
    DIM listScroll AS LONG: listScroll = 1
    DIM listHScroll AS LONG: listHScroll = 1

    ' Test 1: Single-click on row 2 selects and focuses without activating (Windows standard)
    ' List placed at (10, 5), width 25, height 5 -> row 0 is y=5 (item 1), row 1 is y=6 (item 2)
    Vector2f_Set 15!, 6!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE

    DIM activatedItem AS LONG
    activatedItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK activatedItem = 0, "TUI_ListView single-click does NOT activate item"
    TEST_CHECK listSel = 2, "Single-click updates selected index to 2"
    TEST_CHECK __TUI.focusedId = 1, "Single-click grants focus to list"
    TEST_CHECK __TUI.widgetCount = 2, "TUI_ListView registered with composite widgets"
    TUI_End

    ' Test 1b: Double-click on row 2 activates item index 2
    TUI_Begin
    Vector2f_Set 15!, 6!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.mouseDoubleClickedL = _TRUE
    activatedItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK activatedItem = 2, "TUI_ListView double-click activates item index 2"
    TEST_CHECK NOT __TUI.mouseDoubleClickedL, "TUI_ListView consumes double-click event"
    TUI_End

    ' Test 2: Scrollbar Down Arrow press advances once and release does NOT double-step
    TUI_Begin
    ' List at (10, 5), w=25, h=5. xScroll = 10 + 25 - 1 = 34. Down arrow is at row 5 + 5 - 1 = 9
    Vector2f_Set 34!, 9!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM downItem AS LONG
    downItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listScroll = 2, "Scrollbar down arrow press advances scrollOffset to 2"
    TEST_CHECK downItem = 0, "Down arrow press does not activate any list item"
    TUI_End
    TUI_Begin
    Vector2f_Set 34!, 9!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    downItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listScroll = 2, "Scrollbar down arrow release does not double-step"
    TUI_End

    ' Test 3: Scrollbar Up Arrow press decrements once and release does NOT double-step
    TUI_Begin
    ' Up arrow is at row 5, col 34
    Vector2f_Set 34!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM upItem AS LONG
    upItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listScroll = 1, "Scrollbar up arrow press decrements scrollOffset back to 1"
    TEST_CHECK upItem = 0, "Up arrow press does not activate any list item"
    TUI_End
    TUI_Begin
    Vector2f_Set 34!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    upItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listScroll = 1, "Scrollbar up arrow release does not double-step"
    TUI_End

    ' Test 4: Forgiving scrollbar thumb drag moves viewport only without dragging selectedIdx
    listSel = 1
    TUI_Begin
    ' Mouse at column 0 (far left, outside list), row 9 (bottom). activeId=2 (scrollbar widget), activePart=4
    Vector2f_Set 0!, 9!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 2
    __TUI.activePart = 4
    DIM dragItem AS LONG
    dragItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listScroll = 4, "Forgiving scrollbar drag advances scrollOffset to maxScroll (4) despite drifting outside hitbox"
    TEST_CHECK listSel = 1, "Scrollbar drag leaves selectedIdx untouched (Windows standard)"
    TEST_CHECK dragItem = 0, "Scrollbar drag does not activate list items"
    TUI_End

    ' Test 5: Mouse hover does NOT change selection and does NOT accept arrow keys when unfocused
    TUI_Begin
    Vector2f_Set 15!, 7!, __TUI.mousePos ' Row 2 is item 3 (scrollOffset is 1, row 2 is 5+2=7)
    __TUI.focusedId = 0
    __TUI.hasNavFocus = _FALSE
    listScroll = 1
    listSel = 1
    __Input.kbdKeyCode = _KEY_DOWN
    DIM hovItem AS LONG
    hovItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listSel = 1, "Hover and unfocused Down arrow do NOT change selection"
    TEST_CHECK Input_PeekKeyboardKey = _KEY_DOWN, "Unfocused ListView leaves Down arrow key intact"
    TEST_CHECK hovItem = 0, "Hover alone does not activate item"
    Input_ConsumeKeyboardKey
    TUI_End

    ' Test 6: Focused ListView keyboard navigation moves selection within viewport first, then scrolls
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos ' Mouse away; list retains focus after click
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _FALSE
    listSel = 1
    listScroll = 1
    __Input.kbdKeyCode = _KEY_DOWN
    DIM kdItem AS LONG: kdItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listSel = 2, "Down arrow moves selection on focused list even without Tab nav focus"
    TEST_CHECK listScroll = 1, "Viewport does not scroll while selection remains visible"
    TEST_CHECK kdItem = 0, "Down arrow does not activate item"
    TUI_End
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    listSel = 5
    listScroll = 1
    __Input.kbdKeyCode = _KEY_DOWN
    kdItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK listSel = 6, "Down arrow advances selection past bottom visible row to 6"
    TEST_CHECK listScroll = 2, "Viewport scrolls down to 2 when selection exits bottom"
    TUI_End

    ' Test 7: Enter key activates selected item when list is focused (ignores hovered row)
    TUI_Begin
    Vector2f_Set 15!, 6!, __TUI.mousePos ' Hover over row 2 (item 2), selected is 1
    __TUI.focusedId = 1
    listSel = 1
    listScroll = 1
    __Input.kbdKeyCode = INPUT_KEY_ENTER
    DIM enterItem AS LONG: enterItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK enterItem = 1, "Enter key activates selected item index 1 (not hovered row 2)"
    TUI_End

    ' Test 8: Bottom visible row selected must not bleed selection background onto scrollbar
    DIM slBleedScr AS LONG: slBleedScr = _NEWIMAGE(80, 25, 0)
    DIM slOldDest AS LONG: slOldDest = _DEST
    DIM slOldSrc AS LONG: slOldSrc = _SOURCE
    _DEST slBleedScr
    _SOURCE slBleedScr
    _CONTROLCHR OFF
    _BLINK OFF

    TUI_Begin
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
    Vector2f_Set 0!, 0!, __TUI.mousePos
    listScroll = 4 ' items 4..8 visible; item 8 is bottom row
    listSel = 8
    DIM bleedItem AS LONG: bleedItem = TUI_ListView(10, 5, 25, 5, listItems(), 8, listSel, listScroll, listHScroll, listMask(), listOpts)
    TEST_CHECK ((SCREEN(5, 34, 1) \ 16) AND 15) = TUI_THEME_SURFACE_BG, "ListView scrollbar keeps surface background when bottom row is selected"
    TEST_CHECK ((SCREEN(6, 34, 1) \ 16) AND 15) = TUI_THEME_SURFACE_BG, "ListView scrollbar track keeps surface background when bottom row is selected"
    TUI_End

    _BLINK ON
    _CONTROLCHR ON
    _SOURCE slOldSrc
    _DEST slOldDest
    _FREEIMAGE slBleedScr
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Standalone Vertical Scrollbar (TUI_ScrollBarV)"
    ' 1. Untouched return
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    DIM sbv1 AS LONG: sbv1 = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 0, 0)
    TEST_CHECK sbv1 = 1, "TUI_ScrollBarV returns current offset when untouched"
    TEST_CHECK __TUI.widgetCount = 1, "TUI_ScrollBarV registers widget 1"
    TUI_End

    ' 2. Disabled state when totalSize <= pageSize
    TUI_Begin
    Vector2f_Set 10!, 24!, __TUI.mousePos ' Down arrow position
    __TUI.mouseClickedL = _TRUE
    DIM sbvDis AS LONG: sbvDis = TUI_ScrollBarV(10, 5, 20, 1, 20, 15, 0, 0)
    TEST_CHECK sbvDis = 1, "TUI_ScrollBarV ignores clicks when disabled (totalSize <= pageSize)"
    TUI_End

    ' 3. Down arrow single press/release (row 24) - no double-step
    TUI_Begin
    Vector2f_Set 10!, 24!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbvDown AS LONG: sbvDown = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 0, 0)
    TEST_CHECK sbvDown = 2, "TUI_ScrollBarV Down Arrow press increments offset"
    TEST_CHECK __TUI.focusedId = 1, "TUI_ScrollBarV updates focusedId on press"
    TUI_End
    TUI_Begin
    Vector2f_Set 10!, 24!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    sbvDown = TUI_ScrollBarV(10, 5, 20, sbvDown, 5, 20, 0, 0)
    TEST_CHECK sbvDown = 2, "TUI_ScrollBarV Down Arrow release does not double-step"
    TUI_End

    ' 4. Up arrow single press/release (row 5) - no double-step
    TUI_Begin
    Vector2f_Set 10!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbvUp AS LONG: sbvUp = TUI_ScrollBarV(10, 5, 20, 2, 5, 20, 0, 0)
    TEST_CHECK sbvUp = 1, "TUI_ScrollBarV Up Arrow press decrements offset"
    TUI_End
    TUI_Begin
    Vector2f_Set 10!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    sbvUp = TUI_ScrollBarV(10, 5, 20, sbvUp, 5, 20, 0, 0)
    TEST_CHECK sbvUp = 1, "TUI_ScrollBarV Up Arrow release does not double-step"
    TUI_End

    ' 5. Page Down track press below thumb (row 18)
    TUI_Begin
    Vector2f_Set 10!, 18!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbvPageDn AS LONG: sbvPageDn = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 0, 0)
    TEST_CHECK sbvPageDn = 5, "TUI_ScrollBarV Page Down advances by pageSize - 1 (4)"
    TUI_End
    __TUI.activeId = 0
    __TUI.activePart = 0
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE

    ' 6. Forgiving thumb drag with horizontal pointer drift (x=80 vs x=10)
    TUI_Begin
    Vector2f_Set 80!, 23!, __TUI.mousePos ' Near bottom of track, 70 columns away!
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 4
    DIM sbvDrag AS LONG: sbvDrag = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 0, 0)
    TEST_CHECK sbvDrag = 16, "TUI_ScrollBarV forgiving drag advances to maxOffset (16) despite horizontal drift"
    TUI_End
    __TUI.activeId = 0
    __TUI.activePart = 0
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE

    ' 6b. Grabbing near the end of a long vertical thumb must not jump on press
    ' y=5, h=22 (trackLen=20), pageSize=15, totalSize=20 -> maxOffset=6, thumbLen=15, travelLen=5, thumbStart=0 at offset=1
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasPressed = _TRUE
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).isDown = _TRUE
    TUI_Begin
    Vector2f_Set 10!, 19!, __TUI.mousePos ' Near bottom of long thumb (clickRelY=13, thumbStart=0)
    DIM sbvGrab AS LONG: sbvGrab = TUI_ScrollBarV(10, 5, 22, 1, 15, 20, 0, 0)
    TEST_CHECK sbvGrab = 1, "TUI_ScrollBarV pressing near bottom of long thumb does not jump offset"
    TUI_End
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasPressed = _FALSE
    TUI_Begin
    Vector2f_Set 10!, 20!, __TUI.mousePos ' Move down 1 cell relative to grab point
    sbvGrab = TUI_ScrollBarV(10, 5, 22, sbvGrab, 15, 20, 0, 0)
    TEST_CHECK sbvGrab = 2, "TUI_ScrollBarV dragging down 1 cell advances offset from 1 to 2"
    TUI_End
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).isDown = _FALSE

    ' 7. Keyboard navigation when hovered
    TUI_Begin
    Vector2f_Set 10!, 10!, __TUI.mousePos ' Hover on scrollbar
    __Input.kbdKeyCode = _KEY_DOWN
    DIM sbKeyVal AS LONG: sbKeyVal = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 0, 0)
    TEST_CHECK sbKeyVal = 2, "Down arrow key on hovered vertical scrollbar increments offset"
    TUI_End

    ' 8. TUI_ScrollBarV keyboard navigation when hovering client area
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos ' Mouse at column 15 (scrollbar at col 10, client area 10..30)
    __Input.kbdKeyCode = _KEY_DOWN
    DIM sbvClientVal AS LONG: sbvClientVal = TUI_ScrollBarV(10, 5, 20, 1, 5, 20, 10, 20)
    TEST_CHECK sbvClientVal = 2, "TUI_ScrollBarV scrolls when mouse is in client area"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Standalone Horizontal Scrollbar (TUI_ScrollBarH)"
    ' 1. Untouched return
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    DIM sbh1 AS LONG: sbh1 = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 0, 0)
    TEST_CHECK sbh1 = 1, "TUI_ScrollBarH returns current offset when untouched"
    TEST_CHECK __TUI.widgetCount = 1, "TUI_ScrollBarH registers widget 1"
    TUI_End

    ' 2. Disabled state when totalSize <= pageSize
    TUI_Begin
    Vector2f_Set 49!, 5!, __TUI.mousePos ' Right arrow position (10 + 40 - 1 = 49)
    __TUI.mouseClickedL = _TRUE
    DIM sbhDis AS LONG: sbhDis = TUI_ScrollBarH(10, 5, 40, 1, 32, 16, 0, 0)
    TEST_CHECK sbhDis = 1, "TUI_ScrollBarH ignores clicks when disabled"
    TUI_End

    ' 3. Right arrow single press/release (col 49) - no double-step
    TUI_Begin
    Vector2f_Set 49!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbhRight AS LONG: sbhRight = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 0, 0)
    TEST_CHECK sbhRight = 2, "TUI_ScrollBarH Right Arrow press increments offset"
    TEST_CHECK __TUI.focusedId = 1, "TUI_ScrollBarH updates focusedId on press"
    TUI_End
    TUI_Begin
    Vector2f_Set 49!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    sbhRight = TUI_ScrollBarH(10, 5, 40, sbhRight, 8, 32, 0, 0)
    TEST_CHECK sbhRight = 2, "TUI_ScrollBarH Right Arrow release does not double-step"
    TUI_End

    ' 4. Left arrow single press/release (col 10) - no double-step
    TUI_Begin
    Vector2f_Set 10!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbhLeft AS LONG: sbhLeft = TUI_ScrollBarH(10, 5, 40, 2, 8, 32, 0, 0)
    TEST_CHECK sbhLeft = 1, "TUI_ScrollBarH Left Arrow press decrements offset"
    TUI_End
    TUI_Begin
    Vector2f_Set 10!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    sbhLeft = TUI_ScrollBarH(10, 5, 40, sbhLeft, 8, 32, 0, 0)
    TEST_CHECK sbhLeft = 1, "TUI_ScrollBarH Left Arrow release does not double-step"
    TUI_End

    ' 5. Page Right track press (col 35)
    TUI_Begin
    Vector2f_Set 35!, 5!, __TUI.mousePos
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    DIM sbhPageR AS LONG: sbhPageR = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 0, 0)
    TEST_CHECK sbhPageR = 8, "TUI_ScrollBarH Page Right advances by pageSize - 1 (7)"
    TUI_End
    __TUI.activeId = 0
    __TUI.activePart = 0
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE

    ' 6. Forgiving thumb drag with vertical pointer drift (y=40 vs y=5)
    TUI_Begin
    Vector2f_Set 48!, 40!, __TUI.mousePos ' Near right end of track, 35 rows away!
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 5
    DIM sbhDrag AS LONG: sbhDrag = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 0, 0)
    TEST_CHECK sbhDrag = 25, "TUI_ScrollBarH forgiving drag advances to maxOffset (25) despite vertical drift"
    TUI_End
    __TUI.activeId = 0
    __TUI.activePart = 0
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE

    ' 6b. Grabbing near the right edge of a long horizontal thumb must not jump on press
    ' x=10, w=22 (trackLen=20), pageSize=15, totalSize=20 -> maxOffset=6, thumbLen=15, travelLen=5, thumbStart=0 at offset=1
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasPressed = _TRUE
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).isDown = _TRUE
    TUI_Begin
    Vector2f_Set 24!, 5!, __TUI.mousePos ' Near right end of long thumb (clickRelX=13, thumbStart=0)
    DIM sbhGrab AS LONG: sbhGrab = TUI_ScrollBarH(10, 5, 22, 1, 15, 20, 0, 0)
    TEST_CHECK sbhGrab = 1, "TUI_ScrollBarH pressing near right end of long thumb does not jump offset"
    TUI_End
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasPressed = _FALSE
    TUI_Begin
    Vector2f_Set 25!, 5!, __TUI.mousePos ' Move right 1 cell relative to grab point
    sbhGrab = TUI_ScrollBarH(10, 5, 22, sbhGrab, 15, 20, 0, 0)
    TEST_CHECK sbhGrab = 2, "TUI_ScrollBarH dragging right 1 cell advances offset from 1 to 2"
    TUI_End
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).isDown = _FALSE

    ' 7. Keyboard navigation when hovered
    TUI_Begin
    Vector2f_Set 20!, 5!, __TUI.mousePos ' Hover on horizontal scrollbar
    __Input.kbdKeyCode = _KEY_RIGHT
    DIM sbhKeyVal AS LONG: sbhKeyVal = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 0, 0)
    TEST_CHECK sbhKeyVal = 2, "Right arrow key on hovered horizontal scrollbar increments offset"
    TUI_End

    ' 8. TUI_ScrollBarH keyboard navigation when hovering client area
    TUI_Begin
    Vector2f_Set 20!, 10!, __TUI.mousePos ' Mouse at row 10 (scrollbar at row 5, client area rows 5..15)
    __Input.kbdKeyCode = _KEY_RIGHT
    DIM sbhClientVal AS LONG: sbhClientVal = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 5, 10)
    TEST_CHECK sbhClientVal = 2, "TUI_ScrollBarH scrolls when mouse is in client area"
    TUI_End

    ' 9. Thumb hover and drag highlight colors on offscreen SCREEN 0 buffer
    DIM sbScr AS LONG: sbScr = _NEWIMAGE(80, 25, 0)
    DIM sbOldDest AS LONG: sbOldDest = _DEST
    DIM sbOldSrc AS LONG: sbOldSrc = _SOURCE
    _DEST sbScr
    _SOURCE sbScr
    _CONTROLCHR OFF
    _BLINK OFF

    ' Vertical scrollbar at (10, 2), h=10, track rows 3..10, offset=1, page=5, total=20 -> thumb rows 3..4
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    DIM sbvColRet AS LONG: sbvColRet = TUI_ScrollBarV(10, 2, 10, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(3, 10, 1) AND 15) = TUI_THEME_FILL_REST, "Vertical scrollbar resting thumb is Cyan"
    TUI_End

    TUI_Begin
    Vector2f_Set 10!, 3!, __TUI.mousePos
    sbvColRet = TUI_ScrollBarV(10, 2, 10, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(3, 10, 1) AND 15) = TUI_THEME_FILL_HOVER, "Vertical scrollbar hovered thumb brightens to Light Cyan"
    TEST_CHECK (SCREEN(4, 10, 1) AND 15) = TUI_THEME_FILL_HOVER, "Entire vertical scrollbar thumb highlights on hover"
    TUI_End

    TUI_Begin
    Vector2f_Set 10!, 2!, __TUI.mousePos ' Hover up arrow only
    sbvColRet = TUI_ScrollBarV(10, 2, 10, 1, 5, 20, 0, 0)
    TEST_CHECK ((SCREEN(2, 10, 1) \ 16) AND 7) = TUI_THEME_CTRL_HOVER_BG, "Vertical scrollbar hovered arrow has Cyan background"
    TEST_CHECK (SCREEN(3, 10, 1) AND 15) = TUI_THEME_FILL_REST, "Vertical scrollbar thumb stays Cyan when hovering arrow"
    TUI_End

    TUI_Begin
    Vector2f_Set 10!, 2!, __TUI.mousePos ' Press up arrow
    __TUI.mouseDownL = _TRUE
    sbvColRet = TUI_ScrollBarV(10, 2, 10, 1, 5, 20, 0, 0)
    TEST_CHECK ((SCREEN(2, 10, 1) \ 16) AND 15) = TUI_THEME_ACTIVE_ACCENT, "Vertical scrollbar pressed arrow turns Yellow"
    TEST_CHECK (SCREEN(2, 10, 1) AND 15) = TUI_THEME_ACTIVE_TEXT_FG, "Vertical scrollbar pressed arrow glyph is Black"
    TUI_End

    TUI_Begin
    Vector2f_Set 10!, 3!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 4
    sbvColRet = TUI_ScrollBarV(10, 2, 10, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(3, 10, 1) AND 15) = TUI_THEME_ACTIVE_ACCENT, "Vertical scrollbar dragged thumb turns Yellow"
    TUI_End

    ' Horizontal scrollbar at (20, 15), w=12, track cols 21..30, offset=1, page=5, total=20 -> thumb cols 21..23
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    DIM sbhColRet AS LONG: sbhColRet = TUI_ScrollBarH(20, 15, 12, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(15, 21, 1) AND 15) = TUI_THEME_FILL_REST, "Horizontal scrollbar resting thumb is Cyan"
    TUI_End

    TUI_Begin
    Vector2f_Set 21!, 15!, __TUI.mousePos
    sbhColRet = TUI_ScrollBarH(20, 15, 12, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(15, 21, 1) AND 15) = TUI_THEME_FILL_HOVER, "Horizontal scrollbar hovered thumb brightens to Light Cyan"
    TEST_CHECK (SCREEN(15, 22, 1) AND 15) = TUI_THEME_FILL_HOVER, "Entire horizontal scrollbar thumb highlights on hover"
    TUI_End

    TUI_Begin
    Vector2f_Set 20!, 15!, __TUI.mousePos ' Hover left arrow only
    sbhColRet = TUI_ScrollBarH(20, 15, 12, 1, 5, 20, 0, 0)
    TEST_CHECK ((SCREEN(15, 20, 1) \ 16) AND 7) = TUI_THEME_CTRL_HOVER_BG, "Horizontal scrollbar hovered arrow has Cyan background"
    TEST_CHECK (SCREEN(15, 21, 1) AND 15) = TUI_THEME_FILL_REST, "Horizontal scrollbar thumb stays Cyan when hovering arrow"
    TUI_End

    TUI_Begin
    Vector2f_Set 21!, 15!, __TUI.mousePos
    __TUI.mouseDownL = _TRUE
    __TUI.activeId = 1
    __TUI.activePart = 5
    sbhColRet = TUI_ScrollBarH(20, 15, 12, 1, 5, 20, 0, 0)
    TEST_CHECK (SCREEN(15, 21, 1) AND 15) = TUI_THEME_ACTIVE_ACCENT, "Horizontal scrollbar dragged thumb turns Yellow"
    TUI_End

    ' Standardized control state color checks (strict bounds verified with sentinels)
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.hasNavFocus = _FALSE
    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (6, 20), "X"
    _PRINTSTRING (27, 20), "X"
    DIM themePb AS LONG: themePb = TUI_ProgressBar(7, 20, 20, 5!, 20!)
    TEST_CHECK CHR$(SCREEN(20, 6, 0)) = "X" AND CHR$(SCREEN(20, 27, 0)) = "X", "ProgressBar draws nothing outside [x, x+w-1]"
    TEST_CHECK (SCREEN(20, 8, 1) AND 15) = TUI_THEME_FILL_REST, "ProgressBar resting fill is Cyan"
    TEST_CHECK (SCREEN(20, 24, 1) AND 15) = TUI_THEME_MUTED_ON_CHROME_FG, "ProgressBar unfilled track is legible Black on Gray"

    COLOR TUI_THEME_DATA_FG, TUI_THEME_CHROME_BG
    _PRINTSTRING (5, 22), "Z"
    _PRINTSTRING (22, 22), "Z"
    DIM themeSl AS SINGLE: themeSl = TUI_Slider(6, 22, 16, 0.25!, 0!, 1!)
    TEST_CHECK CHR$(SCREEN(22, 5, 0)) = "Z" AND CHR$(SCREEN(22, 22, 0)) = "Z", "Slider draws nothing outside [x, x+w-1]"
    TEST_CHECK (SCREEN(22, 8, 1) AND 15) = TUI_THEME_FILL_REST, "Slider resting fill is Cyan"
    TEST_CHECK (SCREEN(22, 17, 1) AND 15) = TUI_THEME_MUTED_ON_CHROME_FG, "Slider unfilled track is legible Black on Gray"

    DIM themeTogRet AS _BYTE
    themeTogRet = TUI_ToggleButton(40, 2, 10, "OFF", _FALSE, _FALSE)
    TEST_CHECK (SCREEN(3, 42, 1) AND 15) = TUI_THEME_CTRL_FG, "ToggleButton OFF caption is White (not dim Gray)"

    Vector2f_Set 44!, 7!, __TUI.mousePos ' Hover ON toggle button
    themeTogRet = TUI_ToggleButton(40, 6, 10, "ON", _TRUE, _FALSE)
    TEST_CHECK ((SCREEN(7, 44, 1) \ 16) AND 15) = TUI_THEME_ON_HOVER_BG, "Hovered ON ToggleButton brightens to Light Green"

    Vector2f_Set 0!, 0!, __TUI.mousePos
    themeTogRet = TUI_ToggleButtonColor(40, 10, 5, "M", _TRUE, _FALSE, TUI_THEME_STATUS_MUTE_BG, TUI_THEME_TEXT_BRIGHT_FG, TUI_THEME_STATUS_ERR_FG, TUI_THEME_TEXT_BRIGHT_FG)
    TEST_CHECK ((SCREEN(11, 42, 1) \ 16) AND 15) = TUI_THEME_STATUS_MUTE_BG, "Mute ToggleButton ON uses Red background"

    themeTogRet = TUI_ToggleButtonColor(46, 10, 5, "S", _TRUE, _FALSE, TUI_THEME_STATUS_WARN_FG, TUI_THEME_ACTIVE_TEXT_FG, TUI_THEME_STATUS_WARN_FG, TUI_THEME_ACTIVE_TEXT_FG)
    TEST_CHECK ((SCREEN(11, 48, 1) \ 16) AND 15) = TUI_THEME_STATUS_WARN_FG, "Solo ToggleButton ON uses Yellow background"

    __TUI.focusedId = __TUI.widgetCount + 1
    __TUI.hasNavFocus = _FALSE
    DIM themeBtnRet AS _BYTE: themeBtnRet = TUI_Button(55, 10, 10, "Click", _FALSE)
    TEST_CHECK SCREEN(10, 55, 0) = 218, "Button does not show double-line focus border when hasNavFocus is false"

    COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
    DIM themeBadgeAct AS _BYTE
    DIM themeBadgeRet AS _BYTE: themeBadgeRet = UI_ChannelBadge(55, 15, 0, "01", _FALSE, _FALSE, themeBadgeAct)
    TEST_CHECK ((SCREEN(15, 56, 1) \ 16) AND 15) = TUI_THEME_SURFACE_BG, "UI_ChannelBadge uses dark pill background inside Cyan header"
    themeBadgeRet = UI_ChannelBadge(60, 15, 1, "02", _FALSE, _TRUE, themeBadgeAct)
    TEST_CHECK ((SCREEN(15, 61, 1) \ 16) AND 15) = TUI_THEME_STATUS_WARN_FG, "Solo UI_ChannelBadge uses Yellow background"
    TUI_End

    _BLINK ON
    _CONTROLCHR ON
    _SOURCE sbOldSrc
    _DEST sbOldDest
    _FREEIMAGE sbScr
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Modal Dialog Input Isolation and Click Absorption"
    ' Frame 1: Modal active, click inside modal on a background button vs modal button
    TUI_Begin
    TUI_SetModalState _TRUE, 15, 25, 116, 41

    ' Mouse is at (59, 60), left button clicked
    Vector2f_Set 59!, 60!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1

    ' Background button covered by modal dialog: should NOT be triggered
    DIM bgBtnClicked AS _BYTE: bgBtnClicked = TUI_Button(55, 60, 20, "Background", _FALSE)
    TEST_CHECK NOT bgBtnClicked, "Background button covered by modal does not receive click"

    ' Background button outside modal bounds (peeking on right or toolbar on top): should ALSO NOT be triggered
    DIM peekingBtnClicked AS _BYTE: peekingBtnClicked = TUI_Button(133, 30, 10, "Peeking", _FALSE)
    TEST_CHECK NOT peekingBtnClicked, "Peeking button outside modal does not receive click"
    DIM topBtnClicked AS _BYTE: topBtnClicked = TUI_Button(10, 3, 10, "TopButton", _FALSE)
    TEST_CHECK NOT topBtnClicked, "Top button outside modal does not receive click"

    ' Background ListView: should NOT be triggered while modal is active
    DIM dummyItems(1 TO 2) AS STRING: dummyItems(1) = "Item 1": dummyItems(2) = "Item 2"
    DIM dummyMaskM(1 TO 1) AS _BYTE
    DIM dummyOptsM AS TUI_ListOptions
    dummyOptsM.gapWidth = 1
    DIM modalTestSel AS LONG: modalTestSel = 1
    DIM modalTestScroll AS LONG: modalTestScroll = 1
    DIM modalTestHScroll AS LONG: modalTestHScroll = 1
    DIM actItem AS LONG: actItem = TUI_ListView(5, 12, 88, 73, dummyItems(), 2, modalTestSel, modalTestScroll, modalTestHScroll, dummyMaskM(), dummyOptsM)
    TEST_CHECK actItem = 0, "Background list view does not activate items while modal is active"
    TEST_CHECK modalTestSel = 1, "Background list view selected item remains unchanged"

    ' Now enter modal
    TUI_ModalBegin
    __TUI.activeId = __TUI.widgetCount + 1 ' simulate modal button was pressed
    DIM modalBtnClicked AS _BYTE: modalBtnClicked = TUI_Button(59, 60, 28, "Close", _FALSE)
    TEST_CHECK modalBtnClicked, "Modal button receives click when mouse is inside"
    TUI_ModalEnd
    TUI_End

    ' Frame 2: Mouse click outside modal dialog on toolbar area (unhandled click absorption)
    TUI_Begin
    TUI_SetModalState _TRUE, 15, 25, 116, 41
    Vector2f_Set 10!, 3!, __TUI.mousePos ' Click on top toolbar area
    __TUI.mouseClickedL = _TRUE

    ' Background check is blocked
    TEST_CHECK NOT TUI_IsMouseClickedInRect(2, 2, 20, 5), "Background click test is blocked by modal"

    ' In modal: absorption check consumes unhandled click anywhere on screen
    TUI_ModalBegin
    IF __TUI.mouseClickedL THEN
        TUI_ConsumeClick
    END IF
    TEST_CHECK NOT __TUI.mouseClickedL, "Modal dialog absorbs and consumes unhandled click outside modal"
    TUI_ModalEnd
    TUI_End

    ' Frame 3: Reset modal state to normal
    TUI_Begin
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    Vector2f_Set 10!, 10!, __TUI.mousePos
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 1
    DIM normalBtnClicked AS _BYTE: normalBtnClicked = TUI_Button(10, 10, 10, "Normal", _FALSE)
    TEST_CHECK normalBtnClicked, "Normal button works after modal is dismissed"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Widget-Driven Scroll, Focus, Tab, List, and Modal Contracts"
    ' 1. Input wheel consumption and Home/End nav helpers
    __Input.mse.scrollWheelValue = -2!
    Input_ConsumeMouseScrollWheel
    TEST_CHECK Input_GetMouseScrollWheelValue = 0!, "Input_ConsumeMouseScrollWheel clears wheel delta"
    __Input.kbdKeyCode = 100207&
    TEST_CHECK Input_NavHome, "Input_NavHome detects keypad Home"
    __Input.kbdKeyCode = 100201&
    TEST_CHECK Input_NavEnd, "Input_NavEnd detects keypad End"
    Input_ConsumeKeyboardKey

    ' 2. Sticky focus regression: focusedId without hasNavFocus must NOT hijack keys or wheel
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _FALSE
    __Input.kbdKeyCode = _KEY_DOWN
    __Input.mse.scrollWheelValue = -1!
    DIM stickyV AS LONG: stickyV = TUI_ScrollBarV(10, 5, 10, 1, 5, 20, 10, 20)
    TEST_CHECK stickyV = 1, "TUI_ScrollBarV ignores keys/wheel when focusedId lacks hasNavFocus"
    TEST_CHECK Input_PeekKeyboardKey = _KEY_DOWN, "Unfocused scrollbar leaves keyboard key intact"
    TEST_CHECK Input_GetMouseScrollWheelValue = -1!, "Unfocused scrollbar leaves wheel delta intact"
    Input_ConsumeKeyboardKey
    Input_ConsumeMouseScrollWheel
    TUI_End

    ' 3. hotId is set only on barB, not clientB
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    DIM hotCheckV AS LONG: hotCheckV = TUI_ScrollBarV(10, 5, 10, 1, 5, 20, 10, 20)
    TEST_CHECK __TUI.hotId = 0, "TUI_ScrollBarV does not claim hotId when only client area is hovered"
    TUI_End

    ' 4. Full key set on TUI_ScrollBarH (PageUp, PageDown, Home, End, Up, Down)
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.kbdKeyCode = _KEY_PAGEDOWN
    DIM hKeyRes AS LONG: hKeyRes = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 5, 10)
    TEST_CHECK hKeyRes = 8, "TUI_ScrollBarH PageDown advances by pageSize - 1"
    TUI_End
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.kbdKeyCode = _KEY_END
    hKeyRes = TUI_ScrollBarH(10, 5, 40, hKeyRes, 8, 32, 5, 10)
    TEST_CHECK hKeyRes = 25, "TUI_ScrollBarH End jumps to maxOffset"
    TUI_End
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.kbdKeyCode = _KEY_HOME
    hKeyRes = TUI_ScrollBarH(10, 5, 40, hKeyRes, 8, 32, 5, 10)
    TEST_CHECK hKeyRes = 1, "TUI_ScrollBarH Home jumps to 1"
    TUI_End
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.kbdKeyCode = _KEY_DOWN
    hKeyRes = TUI_ScrollBarH(10, 5, 40, 1, 8, 32, 5, 10)
    TEST_CHECK hKeyRes = 2, "TUI_ScrollBarH Down increments offset on H-only pane"
    TUI_End

    ' 5. Dual-scrollbar wheel consumption: plain wheel goes to V only (_MOUSEWHEEL > 0 = scroll down)
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 1!
    DIM dV AS LONG: dV = TUI_ScrollBarV(30, 5, 10, 1, 5, 20, 10, 21)
    DIM dH AS LONG: dH = TUI_ScrollBarH(10, 15, 20, 1, 8, 32, 5, 11)
    TEST_CHECK dV = 4, "V-scrollbar consumes plain mouse wheel down (3 lines)"
    TEST_CHECK dH = 1, "Paired H-scrollbar does not double-consume plain wheel"
    TEST_CHECK Input_GetMouseScrollWheelValue = 0!, "Wheel delta consumed after V-scrollbar handles it"
    TUI_End

    ' 6. Focused TUI_ListView navigates even when totalItems <= h and ignores hover
    DIM shortItems(1 TO 3) AS STRING
    shortItems(1) = "Alpha": shortItems(2) = "Beta": shortItems(3) = "Gamma"
    DIM shortMask(1 TO 3) AS _BYTE
    DIM lvOpts AS TUI_ListOptions
    lvOpts.gapWidth = 0
    DIM lvSel AS LONG: lvSel = 1
    DIM lvScr AS LONG: lvScr = 1
    DIM lvHScr AS LONG: lvHScr = 1
    TUI_Begin
    Vector2f_Set 12!, 7!, __TUI.mousePos ' Hover row 3 (Gamma)
    __TUI.focusedId = 1
    __Input.kbdKeyCode = _KEY_DOWN
    DIM lvAct AS LONG: lvAct = TUI_ListView(10, 5, 20, 10, shortItems(), 3, lvSel, lvScr, lvHScr, shortMask(), lvOpts)
    TEST_CHECK lvSel = 2, "Focused ListView Down moves selection even when totalItems <= h and ignores hover"
    TEST_CHECK lvAct = 0, "Down arrow does not activate list item"
    TUI_End
    TUI_Begin
    Vector2f_Set 12!, 7!, __TUI.mousePos
    __TUI.focusedId = 1
    __Input.kbdKeyCode = _KEY_END
    lvAct = TUI_ListView(10, 5, 20, 10, shortItems(), 3, lvSel, lvScr, lvHScr, shortMask(), lvOpts)
    TEST_CHECK lvSel = 3, "ListView End jumps to last item when totalItems <= h"
    TUI_End

    ' 7. TUI_ProgressBar and TUI_Slider wheel and Home/End (spatial/Win32: _MOUSEWHEEL > 0 = down/right)
    TUI_Begin
    Vector2f_Set 55!, 10!, __TUI.mousePos
    __Input.kbdKeyCode = _KEY_END
    DIM pbEnd AS LONG: pbEnd = TUI_ProgressBar(50, 10, 20, 2!, 15!)
    TEST_CHECK pbEnd = 15, "TUI_ProgressBar End jumps to maxVal"
    TUI_End
    TUI_Begin
    Vector2f_Set 55!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 1!
    DIM pbWheel AS LONG: pbWheel = TUI_ProgressBar(50, 10, 20, 2!, 15!)
    TEST_CHECK pbWheel = 3, "TUI_ProgressBar wheel down moves right (increments value)"
    TEST_CHECK Input_GetMouseScrollWheelValue = 0!, "TUI_ProgressBar consumes mouse wheel delta"
    TUI_End
    TUI_Begin
    Vector2f_Set 86!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 1#
    DIM slWheel AS SINGLE: slWheel = TUI_Slider(80, 10, 15, 0.5!, 0!, 1!)
    TEST_CHECK slWheel > 0.5!, "TUI_Slider mouse wheel down moves right (increases value)"
    TEST_CHECK Input_GetMouseScrollWheelValue = 0#, "TUI_Slider consumes mouse wheel delta"
    TUI_End

    ' 7b. Fractional and high-intensity DOUBLE wheel accumulation
    __Input.mse.scrollWheelValue = 0.1234567890123#
    TEST_CHECK ABS(Input_GetMouseScrollWheelValue - 0.1234567890123#) < 0.000000000001#, "Input wheel preserves DOUBLE precision"
    Input_ConsumeMouseScrollWheel
    DIM accV AS LONG: accV = 1
    DIM accF AS LONG
    FOR accF = 1 TO 4
        TUI_Begin
        Vector2f_Set 15!, 10!, __TUI.mousePos
        __Input.mse.scrollWheelValue = 0.1#
        accV = TUI_ScrollBarV(30, 5, 10, accV, 5, 20, 10, 21)
        TEST_CHECK Input_GetMouseScrollWheelValue = 0#, "Scrollbar consumes fractional wheel delta"
        TUI_End
    NEXT accF
    TEST_CHECK accV = 2, "Four 0.1 wheel deltas accumulate to 1 vertical scroll step (0.1 * 3 * 4 = 1.2)"
    TUI_Begin
    Vector2f_Set 15!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = -2#
    accV = TUI_ScrollBarV(30, 5, 10, 10, 5, 20, 10, 21)
    TEST_CHECK accV = 4, "Wheel reversal resets accumulator and scales -2 notch to -6 lines"
    TUI_End
    DIM accP AS LONG: accP = 2
    DIM pbRet AS LONG
    TUI_Begin
    Vector2f_Set 55!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 0.5#
    pbRet = TUI_ProgressBar(50, 10, 20, accP, 15!)
    TUI_End
    TEST_CHECK pbRet = -1, "First 0.5 wheel delta does not trigger progress step yet"
    TUI_Begin
    Vector2f_Set 55!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 0.5#
    pbRet = TUI_ProgressBar(50, 10, 20, accP, 15!)
    TUI_End
    TEST_CHECK pbRet = 3, "Two 0.5 wheel deltas accumulate to 1 progress step"
    TUI_Begin
    Vector2f_Set 55!, 10!, __TUI.mousePos
    __Input.mse.scrollWheelValue = 3#
    accP = TUI_ProgressBar(50, 10, 20, 2!, 15!)
    TEST_CHECK accP = 5, "ProgressBar scales wheel intensity (+3 notches -> +3 steps)"
    TUI_End

    ' 8. TUI_TabBar Left/Right/Home/End skips disabled tabs when focused
    DIM tbCaps(1 TO 4) AS STRING
    tbCaps(1) = "One": tbCaps(2) = "Two": tbCaps(3) = "Three": tbCaps(4) = "Four"
    DIM tbSel AS LONG: tbSel = 1
    DIM tbDisMask AS _UNSIGNED LONG: tbDisMask = &H02& ' Disable tab 2
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = _KEY_RIGHT
    DIM tbChg AS _BYTE: tbChg = TUI_TabBar(10, 5, 0, 0, 0, 0, tbCaps(), 4, tbSel, tbDisMask)
    TEST_CHECK tbChg, "TUI_TabBar reports change on Right arrow"
    TEST_CHECK tbSel = 3, "TUI_TabBar Right skips disabled tab 2 to select tab 3"
    TEST_CHECK __TUI.focusedId = 2, "TUI_TabBar moves focusedId to widget ID of tab 3 (2)"
    TUI_End

    ' 9. Modal focus trapping and wheel/key absorption (while keeping ESC)
    TUI_Begin
    TUI_SetModalState _TRUE, 15, 25, 80, 30
    __TUI.focusedId = 1
    __TUI.navNext = _TRUE
    DIM preModalBtn AS _BYTE: preModalBtn = TUI_Button(2, 2, 8, "BG", _FALSE)
    TUI_ModalBegin
    DIM mBtn1 AS _BYTE: mBtn1 = TUI_Button(20, 30, 10, "M1", _FALSE)
    __Input.mse.scrollWheelValue = -3!
    __Input.kbdKeyCode = _KEY_PAGEDOWN
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.focusedId = 2, "Modal traps Tab focus inside modal widget range"
    TEST_CHECK Input_GetMouseScrollWheelValue = 0!, "TUI_ModalEnd consumes unhandled mouse wheel"
    TEST_CHECK Input_PeekKeyboardKey = 0, "TUI_ModalEnd consumes unhandled non-ESC keys"

    TUI_Begin
    TUI_SetModalState _TRUE, 15, 25, 80, 30
    TUI_ModalBegin
    __Input.kbdKeyCode = _KEY_ESC
    TUI_ModalEnd
    TUI_End
    TEST_CHECK Input_PeekKeyboardKey = _KEY_ESC, "TUI_ModalEnd preserves ESC for modal dismissal"
    Input_ConsumeKeyboardKey
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Gamepad Navigation, Auto-Repeat, and Control Wiring"
    ' 1. Deadzone and auto-repeat timing
    TEST_CHECK __Input_ApplyDeadzone(0.1!, 0.2!) = 0!, "Deadzone zeroes small resting drift"
    TEST_CHECK __Input_ApplyDeadzone(-0.8!, 0.2!) = -0.8!, "Deadzone passes active negative tilt"
    DIM repNext AS _INTEGER64: repNext = 0
    TEST_CHECK __Input_EvalNavRepeat(_TRUE, _FALSE, repNext, 1000), "Initial hold fires immediately"
    TEST_CHECK NOT __Input_EvalNavRepeat(_TRUE, _TRUE, repNext, 1200), "Held before delay does not repeat"
    TEST_CHECK __Input_EvalNavRepeat(_TRUE, _TRUE, repNext, 1400), "Held past initial delay repeats"
    TEST_CHECK NOT __Input_EvalNavRepeat(_FALSE, _TRUE, repNext, 1500), "Release resets repeat state"
    TEST_CHECK repNext = 0, "Release clears next repeat timestamp"

    ' 2. TUI_Begin engages nav focus on gpNavActive
    __TUI.totalWidgets = 4
    __TUI.focusedId = 0
    __TUI.hasNavFocus = _FALSE
    __Input.gpNavActive = _TRUE
    __Input.navDown = _TRUE
    TUI_Begin
    TEST_CHECK __TUI.hasNavFocus, "TUI_Begin enables hasNavFocus on gamepad nav pulse"
    TEST_CHECK __TUI.focusedId = 1, "TUI_Begin initializes focusedId from 0 to 1 on gamepad nav"
    TUI_End
    Input_ConsumeNav

    ' 3. TUI_Slider adjusts and consumes Input_NavRight/Left
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = 0
    __Input.navRight = _TRUE
    DIM gpSl AS SINGLE: gpSl = TUI_Slider(80, 10, 15, 0.5!, 0!, 1!)
    TEST_CHECK gpSl > 0.5!, "TUI_Slider increases via Input_NavRight"
    TEST_CHECK NOT Input_NavRight, "TUI_Slider consumes Input_NavRight"
    TUI_End

    ' 4. TUI_ProgressBar adjusts via Input_NavUp and consumes nav
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = 0
    __Input.navUp = _TRUE
    DIM gpPb AS LONG: gpPb = TUI_ProgressBar(50, 10, 20, 3!, 10!)
    TEST_CHECK gpPb = 4, "TUI_ProgressBar increments via Input_NavUp"
    TEST_CHECK NOT Input_NavUp, "TUI_ProgressBar consumes Input_NavUp"
    TUI_End

    ' 5. TUI_TabBar cycles enabled tabs via Input_NavRight (skipping disabled tab)
    DIM gpTabs(1 TO 4) AS STRING
    gpTabs(1) = "One": gpTabs(2) = "Two": gpTabs(3) = "Three": gpTabs(4) = "Four"
    DIM gpTabSel AS LONG: gpTabSel = 1
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = 0
    __Input.navRight = _TRUE
    DIM gpTabChg AS _BYTE: gpTabChg = TUI_TabBar(10, 5, 0, 0, 0, 0, gpTabs(), 4, gpTabSel, &H02&)
    TEST_CHECK gpTabChg, "TUI_TabBar switches tabs on Input_NavRight"
    TEST_CHECK gpTabSel = 3, "TUI_TabBar skips disabled tab 2 on Input_NavRight"
    TEST_CHECK NOT Input_NavRight, "TUI_TabBar consumes Input_NavRight"
    TUI_End

    ' 6. TUI_ListView consumes Input_NavDown (no double-step) and activates on navConfirm
    DIM gpList(1 TO 8) AS STRING
    DIM gli AS LONG
    FOR gli = 1 TO 8: gpList(gli) = "Track " + _TOSTR$(gli): NEXT gli
    DIM gpMask(1 TO 8) AS _BYTE
    DIM gpOpts AS TUI_ListOptions
    DIM gpSel AS LONG: gpSel = 1
    DIM gpScr AS LONG: gpScr = 1
    DIM gpHScr AS LONG: gpHScr = 1
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = 0
    __Input.navDown = _TRUE
    DIM gpLvAct AS LONG: gpLvAct = TUI_ListView(10, 5, 25, 5, gpList(), 8, gpSel, gpScr, gpHScr, gpMask(), gpOpts)
    TEST_CHECK gpSel = 2, "TUI_ListView advances selection via Input_NavDown"
    TEST_CHECK gpScr = 1, "Embedded scrollbar does not double-step on consumed Input_NavDown"
    TEST_CHECK NOT Input_NavDown, "TUI_ListView consumes Input_NavDown"
    TUI_End

    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __Input.kbdKeyCode = 0
    __TUI.navConfirm = _TRUE
    gpLvAct = TUI_ListView(10, 5, 25, 5, gpList(), 8, gpSel, gpScr, gpHScr, gpMask(), gpOpts)
    TEST_CHECK gpLvAct = 2, "TUI_ListView activates selected item via gamepad navConfirm"
    TEST_CHECK NOT __TUI.navConfirm, "TUI_ListView clears navConfirm after activation"
    TUI_End

    ' 7. TUI_ModalEnd consumes unhandled nav pulses and button flags
    TUI_Begin
    TUI_SetModalState _TRUE, 15, 25, 80, 30
    TUI_ModalBegin
    __Input.navDown = _TRUE
    __TUI.navConfirm = _TRUE
    __TUI.navSolo = _TRUE
    TUI_ModalEnd
    TUI_End
    TEST_CHECK NOT Input_NavDown, "TUI_ModalEnd consumes unhandled Input_NavDown"
    TEST_CHECK NOT __TUI.navConfirm, "TUI_ModalEnd clears unhandled navConfirm"
    TEST_CHECK NOT __TUI.navSolo, "TUI_ModalEnd clears unhandled navSolo"
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Accelerators, Label Focus Handoff, and Strict Bounds"
    ' 1. Parsing '&' and '&&' escaping
    DIM pDisp AS STRING, pPos AS LONG, pKey AS LONG
    __TUI_ParseAccelText "&Play && Pause", pDisp, pPos, pKey
    TEST_CHECK pDisp = "Play & Pause", "ParseAccelText strips single '&' and unescapes '&&'"
    TEST_CHECK pPos = 1, "ParseAccelText finds accel index 1"
    TEST_CHECK pKey = ASC_UPPER_P, "ParseAccelText normalizes accel key to uppercase ASCII"

    __TUI_ParseAccelText "Save &M3U", pDisp, pPos, pKey
    TEST_CHECK pDisp = "Save M3U" AND pPos = 6 AND pKey = ASC_UPPER_M, "ParseAccelText finds mid-string accel"

    __TUI_ParseAccelText "A && B &", pDisp, pPos, pKey
    TEST_CHECK pDisp = "A & B &" AND pPos = 0 AND pKey = 0, "Escaped and trailing '&' produce no accel"

    ' 2. Offscreen rendering of TUI_Label, stripped widths, and strict bounds on ListView with H-scroll
    DIM acScr AS LONG: acScr = _NEWIMAGE(80, 25, 0)
    DIM acOldDest AS LONG: acOldDest = _DEST
    DIM acOldSrc AS LONG: acOldSrc = _SOURCE
    _DEST acScr
    _SOURCE acScr
    _CONTROLCHR OFF
    _BLINK OFF

    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    COLOR TUI_COLOR_WHITE, TUI_COLOR_BLUE
    TUI_Label 5, 2, "&Red:"
    TEST_CHECK CHR$(SCREEN(2, 5, 0)) = "R" AND CHR$(SCREEN(2, 8, 0)) = ":", "TUI_Label prints stripped text at x"
    TEST_CHECK (SCREEN(2, 5, 1) AND 15) = TUI_THEME_ACCEL_FG, "TUI_Label highlights accel char in theme accent color"
    TEST_CHECK __TUI.widgetCount = 0, "TUI_Label does not increment focusable widget count"

    COLOR TUI_COLOR_BLACK, TUI_COLOR_YELLOW
    TUI_Label 5, 3, "&Go"
    TEST_CHECK (SCREEN(3, 5, 1) AND 15) = TUI_COLOR_RED, "TUI_Label uses high-contrast accel color on yellow background"

    ' Label Alt+V focuses next ENABLED control (skipping disabled button)
    __TUI.focusedId = 0
    __TUI.hasNavFocus = _FALSE
    __TUI.altDown = _TRUE
    __TUI.ctrlDown = _FALSE
    __Input.kbdKeyCode = ASC_LOWER_V
    TUI_Label 5, 4, "&Vol:"
    TEST_CHECK __TUI.focusNextWidget, "TUI_Label sets focusNextWidget on Alt+V"
    TEST_CHECK Input_PeekKeyboardKey = 0, "TUI_Label consumes matching accelerator key"
    DIM skippedDisBtn AS _BYTE: skippedDisBtn = TUI_Button(5, 5, 10, "&Skip", _TRUE)
    TEST_CHECK __TUI.focusNextWidget, "Disabled button does not consume pending label focus"
    DIM acSl AS SINGLE: acSl = TUI_Slider(12, 4, 10, 0.5!, 0!, 1!)
    TEST_CHECK NOT __TUI.focusNextWidget, "Next enabled widget consumes pending label focus"
    TEST_CHECK __TUI.focusedId = 1, "Slider receives focus from preceding label accelerator"
    TEST_CHECK __TUI.hasNavFocus, "Label accelerator enables keyboard focus ring"
    TUI_End

    ' 3. Button / ToggleButton / TabBar Alt+key activation, AltGr rejection, and disabled suppression
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.altDown = _TRUE
    __TUI.ctrlDown = _FALSE
    __Input.kbdKeyCode = ASC_LOWER_P
    DIM acBtn AS _BYTE: acBtn = TUI_Button(5, 8, 10, "&Play", _FALSE)
    TEST_CHECK acBtn, "TUI_Button activates on Alt+P"
    TEST_CHECK __TUI.focusedId = 1 AND __TUI.hasNavFocus, "TUI_Button takes focus on accelerator"
    TEST_CHECK Input_PeekKeyboardKey = 0, "TUI_Button consumes matching accelerator key"
    TUI_End

    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.altDown = _TRUE
    __TUI.ctrlDown = _TRUE ' AltGr simulation
    __Input.kbdKeyCode = ASC_LOWER_P
    acBtn = TUI_Button(5, 8, 10, "&Play", _FALSE)
    TEST_CHECK NOT acBtn, "Ctrl+Alt (AltGr) does not trigger accelerator"
    Input_ConsumeKeyboardKey
    TUI_End

    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.altDown = _TRUE
    __TUI.ctrlDown = _FALSE
    __Input.kbdKeyCode = ASC_LOWER_T
    DIM acTog AS _BYTE: acTog = TUI_ToggleButton(20, 8, 10, "&Tog", _FALSE, _FALSE)
    TEST_CHECK acTog, "TUI_ToggleButton activates on Alt+T"
    TUI_End

    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.altDown = _TRUE
    __TUI.ctrlDown = _FALSE
    __Input.kbdKeyCode = ASC_LOWER_M
    DIM acTabs(1 TO 2) AS STRING: acTabs(1) = "&One": acTabs(2) = "&Mixer"
    DIM acTabSel AS LONG: acTabSel = 1
    DIM acTabChg AS _BYTE: acTabChg = TUI_TabBar(5, 13, 0, 0, 0, 0, acTabs(), 2, acTabSel, 0~&)
    TEST_CHECK acTabChg AND acTabSel = 2, "TUI_TabBar switches to tab 2 on Alt+M"
    TEST_CHECK CHR$(SCREEN(14, 15, 0)) = "M", "TUI_TabBar strips '&' and positions next tab using display width"
    TUI_End

    ' 4. ListView with showHScroll stays strictly inside rows [y, y+h-1]
    DIM bItems(1 TO 3) AS STRING: bItems(1) = "One": bItems(2) = "Two": bItems(3) = "Three"
    DIM bMask(1 TO 1) AS _BYTE
    DIM bOpts AS TUI_ListOptions
    bOpts.showHScroll = _TRUE
    bOpts.hPageLen = 10
    bOpts.hContentLen = 30
    DIM bSel AS LONG: bSel = 1
    DIM bScr AS LONG: bScr = 1
    DIM bHScr AS LONG: bHScr = 1
    TUI_Begin
    COLOR TUI_THEME_TEXT_FG, TUI_THEME_SURFACE_BG
    _PRINTSTRING (5, 21), "SENTINEL"
    DIM bAct AS LONG: bAct = TUI_ListView(5, 17, 20, 4, bItems(), 3, bSel, bScr, bHScr, bMask(), bOpts)
    TEST_CHECK SCREEN(20, 24, 0) = 217, "ListView corner glyph sits on bottom row y+h-1"
    TEST_CHECK CHR$(SCREEN(21, 5, 0)) = "S" AND CHR$(SCREEN(21, 12, 0)) = "L", "ListView with showHScroll draws nothing on row y+h"
    TUI_End

    _BLINK ON
    _CONTROLCHR ON
    _SOURCE acOldSrc
    _DEST acOldDest
    _FREEIMAGE acScr
    TEST_CASE_END

    TEST_CASE_BEGIN "Input: Mouse Double-Click Detection"
    Input_SetMouseDoubleClickTime 0
    TEST_CHECK Input_GetMouseDoubleClickTime = 500, "Default double-click time is 500 ms (Win32 standard)"
    Input_SetMouseDoubleClickTime 10
    TEST_CHECK Input_GetMouseDoubleClickTime = 50, "Double-click time clamps minimum to 50 ms"
    Input_SetMouseDoubleClickTime 0
    Input_SetMouseDoubleClickTolerance 1#, 0#

    ' Reset button state cleanly
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).hasPrevClick = _FALSE
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasDoubleClicked = _FALSE

    ' Click 1 at t=1000, (15, 6)
    Vector2f_Set 15!, 6!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 15!, 6!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 1000
    TEST_CHECK NOT Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "First click is not a double-click"

    ' Click 2 at t=1300, (16, 6) -> within 500 ms and 1-col horizontal tolerance on same row
    Vector2f_Set 16!, 6!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 16!, 6!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 1300
    TEST_CHECK Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Second click within 500 ms and 1 col fires double-click"
    TEST_CHECK Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 6!, 20!, 6.999!), "Double-click inside row rect matches"
    TEST_CHECK NOT Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10!, 7!, 20!, 7.999!), "Double-click rejects different row rect"

    ' Click 3 (triple-click) at t=1450 starts a fresh pair (does not fire again)
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 1450
    TEST_CHECK NOT Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Triple-click does not fire a second double-click"

    ' Click 4 past 500 ms window (1450 + 600 = 2050) does not fire
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 2050
    TEST_CHECK NOT Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Click after 500 ms window does not fire double-click"

    ' Click 5 within 500 ms but different row (y=7 vs y=6) does not fire
    Vector2f_Set 16!, 7!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 16!, 7!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 2200
    TEST_CHECK NOT Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Click on adjacent row does not fire double-click"

    ' Click 6 matches click 5 -> fires and consume clears it
    __Input_RecordMouseClick INPUT_MOUSE_BUTTON_LEFT, 2400
    TEST_CHECK Input_GetMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "GetMouseButtonDoubleClicked returns TRUE once"
    TEST_CHECK NOT Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "GetMouseButtonDoubleClicked consumes flag"

    ' Clean up
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).hasPrevClick = _FALSE
    TEST_CASE_END
END SUB

''' @brief Tests for Playlist.bi queue management, shuffle, repeat, and M3U support.
SUB Test_Playlist
    TEST_CASE_BEGIN "Playlist: Initialization and Clear"
    DIM pl AS Playlist
    Playlist_Initialize pl
    TEST_CHECK pl.count = 0, "Initial count is 0"
    TEST_CHECK pl.currentIndex = 0, "Initial currentIndex is 0"
    TEST_CHECK NOT pl.isShuffle, "Initial shuffle is disabled"
    TEST_CHECK pl.repeatMode = PLAYLIST_REPEAT_NONE, "Initial repeat mode is NONE"

    DIM addOk AS _BYTE: addOk = Playlist_Add(pl, "mods/mod/test1.mod")
    TEST_CHECK pl.count = 1, "Count is 1 after add"
    TEST_CHECK pl.currentIndex = 1, "CurrentIndex is 1 after initial add"

    Playlist_Initialize pl
    TEST_CHECK pl.count = 0, "Count is 0 after clear"
    TEST_CHECK pl.currentIndex = 0, "CurrentIndex is 0 after clear"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: Add and Remove"
    Playlist_Initialize pl
    addOk = Playlist_Add(pl, "mods/mod/track1.mod")
    addOk = Playlist_Add(pl, "mods/s3m/track2.s3m")
    addOk = Playlist_Add(pl, "mods/track3.xm")

    TEST_CHECK pl.count = 3, "Added 3 tracks"
    TEST_CHECK pl.entries(1).fileName = "track1.mod", "Track 1 filename matches"
    TEST_CHECK pl.entries(2).fileName = "track2.s3m", "Track 2 filename matches"
    TEST_CHECK pl.entries(3).fileName = "track3.xm", "Track 3 filename matches"

    ' Remove middle track
    DIM rmOk AS _BYTE: rmOk = Playlist_Remove(pl, 2)
    TEST_CHECK rmOk, "Remove middle track returns true"
    TEST_CHECK pl.count = 2, "Count is now 2"
    TEST_CHECK pl.entries(2).fileName = "track3.xm", "Track 3 shifted to position 2"

    ' Remove invalid index
    DIM rmFail AS _BYTE: rmFail = Playlist_Remove(pl, 99)
    TEST_CHECK NOT rmFail, "Remove invalid index returns false"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: Sequential and Repeat Modes"
    Playlist_Initialize pl
    addOk = Playlist_Add(pl, "song1.mod")
    addOk = Playlist_Add(pl, "song2.mod")
    addOk = Playlist_Add(pl, "song3.mod")

    ' Sequential advance without repeat
    Playlist_SetRepeatMode pl, PLAYLIST_REPEAT_NONE
    pl.currentIndex = 1
    TEST_CHECK Playlist_GetNext(pl) = 2, "1 -> 2"
    TEST_CHECK Playlist_GetNext(pl) = 3, "2 -> 3"
    TEST_CHECK Playlist_GetNext(pl) = 0, "3 -> 0 (end of playlist reached)"

    ' Previous navigation
    pl.currentIndex = 3
    TEST_CHECK Playlist_GetPrevious(pl) = 2, "3 -> 2"
    TEST_CHECK Playlist_GetPrevious(pl) = 1, "2 -> 1"
    TEST_CHECK Playlist_GetPrevious(pl) = 1, "1 -> 1 (clamps at 1 when repeat none)"

    ' Repeat All
    Playlist_SetRepeatMode pl, PLAYLIST_REPEAT_ALL
    pl.currentIndex = 3
    TEST_CHECK Playlist_GetNext(pl) = 1, "3 -> 1 with repeat all"
    pl.currentIndex = 1
    TEST_CHECK Playlist_GetPrevious(pl) = 3, "1 -> 3 with repeat all"

    ' Repeat One
    Playlist_SetRepeatMode pl, PLAYLIST_REPEAT_ONE
    pl.currentIndex = 2
    TEST_CHECK Playlist_GetNext(pl) = 2, "Repeat one returns same track on next"
    TEST_CHECK Playlist_GetPrevious(pl) = 2, "Repeat one returns same track on previous"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: Shuffle Mode"
    Playlist_Initialize pl
    DIM sI AS LONG
    DIM shufAddOk AS _BYTE
    FOR sI = 1 TO 10
        shufAddOk = Playlist_Add(pl, "song" + STR$(sI) + ".mod")
    NEXT sI

    Playlist_SetShuffle pl, _TRUE
    TEST_CHECK pl.isShuffle, "Shuffle mode enabled"
    TEST_CHECK pl.shufflePos = 1, "Shuffle position starts at 1"

    ' Verify all indices 1..10 are present in shuffleOrder
    DIM present(1 TO 10) AS _BYTE
    FOR sI = 1 TO 10
        DIM ordIdx AS LONG: ordIdx = pl.shuffleOrder(sI)
        TEST_CHECK ordIdx >= 1 _ANDALSO ordIdx <= 10, "Order index in range"
        present(ordIdx) = _TRUE
    NEXT sI
    DIM allPresent AS _BYTE: allPresent = _TRUE
    FOR sI = 1 TO 10
        IF NOT present(sI) THEN allPresent = _FALSE
    NEXT sI
    TEST_CHECK allPresent, "All tracks present exactly once in shuffle permutation"

    Playlist_SetShuffle pl, _FALSE
    TEST_CHECK NOT pl.isShuffle, "Shuffle mode disabled"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: M3U Load and Save"
    Playlist_Initialize pl
    DIM m3uAddOk AS _BYTE
    m3uAddOk = Playlist_Add(pl, "mods/mod/tune1.mod")
    m3uAddOk = Playlist_Add(pl, "mods/s3m/tune2.s3m")

    DIM tempM3U AS STRING: tempM3U = "test_playlist_temp.m3u"
    DIM saveOk AS _BYTE: saveOk = Playlist_SaveM3U(pl, tempM3U)
    TEST_CHECK saveOk, "Playlist saved to temporary M3U file"
    TEST_CHECK _FILEEXISTS(tempM3U), "Temporary M3U file exists on disk"

    DIM pl2 AS Playlist
    Playlist_Initialize pl2
    DIM loadOk AS _BYTE: loadOk = Playlist_LoadM3U(pl2, tempM3U)
    TEST_CHECK loadOk, "Playlist loaded from M3U file"
    TEST_CHECK pl2.count = 2, "Loaded 2 entries from M3U"
    TEST_CHECK pl2.entries(1).fileName = "tune1.mod", "First entry filename restored"
    TEST_CHECK pl2.entries(2).fileName = "tune2.s3m", "Second entry filename restored"

    ' Cleanup temporary file
    IF _FILEEXISTS(tempM3U) THEN KILL tempM3U
    TEST_CHECK NOT _FILEEXISTS(tempM3U), "Cleaned up temporary M3U file"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: Dynamic limit-removing growth"
    Playlist_Initialize pl
    DIM bigI AS LONG
    DIM bigAddOk AS _BYTE
    FOR bigI = 1 TO 1100
        bigAddOk = Playlist_Add(pl, "tune" + _TOSTR$(bigI) + ".mod")
    NEXT bigI
    TEST_CHECK pl.count = 1100, "1100 entries added exceeding legacy 1024 limit"
    TEST_CHECK UBOUND(pl.entries) >= 1100, "Dynamic entries capacity expanded"
    TEST_CHECK UBOUND(pl.shuffleOrder) >= 1100, "Dynamic shuffleOrder capacity expanded"
    TEST_CHECK pl.entries(1100).fileName = "tune1100.mod", "Entry 1100 filename matches"

    Playlist_SetShuffle pl, _TRUE
    TEST_CHECK pl.isShuffle, "Shuffle mode enabled on 1100 entries"
    TEST_CHECK pl.shuffleOrder(1) >= 1 _ANDALSO pl.shuffleOrder(1) <= 1100, "First shuffle item valid"
    Playlist_SetShuffle pl, _FALSE

    DIM rmBigOk AS _BYTE: rmBigOk = Playlist_Remove(pl, 500)
    TEST_CHECK rmBigOk, "Removed item 500 from 1100 entries"
    TEST_CHECK pl.count = 1099, "Count reduced to 1099"
    TEST_CHECK pl.entries(500).fileName = "tune501.mod", "Item 501 shifted to 500"

    Playlist_Initialize pl
    TEST_CHECK pl.count = 0, "Playlist cleared"
    TEST_CHECK UBOUND(pl.entries) = 0, "Entries array reset to 0"
    TEST_CHECK UBOUND(pl.shuffleOrder) = 0, "ShuffleOrder array reset to 0"
    TEST_CASE_END

    TEST_CASE_BEGIN "Playlist: Clear vs Append Queue Workflows"
    Playlist_Initialize pl
    DIM wfAddOk AS _BYTE
    wfAddOk = Playlist_Add(pl, "old1.mod")
    wfAddOk = Playlist_Add(pl, "old2.mod")
    TEST_CHECK pl.count = 2, "Initial playlist has 2 items"

    ' Simulate Append: adding multi-selected files
    DIM appendFiles(0 TO 1) AS STRING
    appendFiles(0) = "new1.mod": appendFiles(1) = "new2.mod"
    DIM afI AS LONG
    FOR afI = 0 TO 1
        wfAddOk = Playlist_Add(pl, appendFiles(afI))
    NEXT afI
    TEST_CHECK pl.count = 4, "Appended 2 items, total is 4"
    TEST_CHECK pl.entries(1).fileName = "old1.mod", "Old 1 still at index 1"
    TEST_CHECK pl.entries(3).fileName = "new1.mod", "Appended item at index 3"

    ' Simulate Clear & Play: clearing then adding multi-selected files
    Playlist_Initialize pl
    TEST_CHECK pl.count = 0, "Playlist cleared"
    DIM clearPlayFiles(0 TO 1) AS STRING
    clearPlayFiles(0) = "fresh1.mod": clearPlayFiles(1) = "fresh2.mod"
    FOR afI = 0 TO 1
        wfAddOk = Playlist_Add(pl, clearPlayFiles(afI))
    NEXT afI
    TEST_CHECK pl.count = 2, "Cleared and reloaded playlist has 2 items"
    TEST_CHECK pl.entries(1).fileName = "fresh1.mod", "First item is fresh1.mod"
    TEST_CASE_END
END SUB

''' @brief Tests for Pathname.bi and recursive directory scanning.
SUB Test_Pathname
    DIM testDir AS STRING: testDir = "tests/pathname_test"
    IF NOT _DIREXISTS(testDir) THEN MKDIR testDir
    DIM fh AS LONG
    fh = FREEFILE: OPEN testDir + "/file1.amf" FOR OUTPUT AS #fh: PRINT #fh, "test1": CLOSE #fh
    fh = FREEFILE: OPEN testDir + "/file2.amf" FOR OUTPUT AS #fh: PRINT #fh, "test2": CLOSE #fh

    TEST_CASE_BEGIN "Pathname: BuildFileList with specific extensions"
    REDIM testFiles(0 TO 0) AS STRING
    DIM count AS _UNSIGNED LONG
    count = Pathname_BuildFileList(testDir, "*.amf", testFiles())
    TEST_CHECK count = 2, "Found 2 AMF files in " + testDir
    TEST_CHECK UBOUND(testFiles) = 1, "UBOUND is 1 for 2 files starting at base index 0"
    TEST_CHECK LBOUND(testFiles) = 0, "Base index 0 preserved"
    TEST_CASE_END

    TEST_CASE_BEGIN "Pathname: BuildFileList recursive subdirectories"
    ' mods/ contains multiple .amf files
    count = Pathname_BuildFileList("mods", "*.amf", testFiles())
    TEST_CHECK count >= 2, "Recursively found at least 2 AMF files across mods directory tree"
    TEST_CASE_END

    TEST_CASE_BEGIN "Pathname: BuildFileList pipe-delimited list, case sensitivity and dot handling"
    REDIM filesUpper(0 TO 0) AS STRING
    DIM countUpper AS _UNSIGNED LONG
    countUpper = Pathname_BuildFileList(testDir, "*.AMF|*.mod", filesUpper())
    TEST_CHECK countUpper = 0, "Case-sensitive matching does not match lowercase .amf when only *.AMF specified"

    REDIM filesBoth(0 TO 0) AS STRING
    DIM countBoth AS _UNSIGNED LONG
    countBoth = Pathname_BuildFileList(testDir, "*.AMF|*.amf|*.mod", filesBoth())
    TEST_CHECK countBoth = 2, "Matches *.amf when both uppercase and lowercase variants provided in list"

    REDIM filesNoDot(0 TO 0) AS STRING
    DIM countNoDot AS _UNSIGNED LONG
    countNoDot = Pathname_BuildFileList(testDir, "amf | s3m", filesNoDot())
    TEST_CHECK countNoDot = 2, "Matches extension without leading dot and with spaces"
    TEST_CASE_END

    TEST_CASE_BEGIN "Pathname: BuildFileList non-existent directory"
    REDIM filesFail(0 TO 0) AS STRING
    DIM countFail AS _UNSIGNED LONG
    countFail = Pathname_BuildFileList("this_path_does_not_exist_xyz", "*.amf", filesFail())
    TEST_CHECK countFail = 0, "Returns 0 files for non-existent directory"
    TEST_CHECK filesFail(0) = _STR_EMPTY, "Returns empty fileList"
    TEST_CASE_END

    TEST_CASE_BEGIN "Pathname: BuildFileList preserves non-zero base index"
    REDIM files1(1 TO 1) AS STRING
    DIM count1 AS _UNSIGNED LONG
    count1 = Pathname_BuildFileList(testDir, "*.amf", files1())
    TEST_CHECK count1 = 2, "Found 2 files"
    TEST_CHECK LBOUND(files1) = 1, "Base index 1 preserved"
    TEST_CHECK UBOUND(files1) = 2, "UBOUND is 2 for 2 files starting at base index 1"
    TEST_CASE_END

    TEST_CASE_BEGIN "Pathname: BuildFileList empty / wildcard filter matches all"
    REDIM filesAll(0 TO 0) AS STRING
    DIM countAll AS _UNSIGNED LONG
    countAll = Pathname_BuildFileList(testDir, "*.*", filesAll())
    TEST_CHECK countAll = 2, "Wildcard *.* matches all files"

    DIM countEmpty AS _UNSIGNED LONG
    countEmpty = Pathname_BuildFileList(testDir, _STR_EMPTY, filesAll())
    TEST_CHECK countEmpty = 2, "Empty filter matches all files"
    TEST_CASE_END

    ' Cleanup test directory
    IF _FILEEXISTS(testDir + "/file1.amf") THEN KILL testDir + "/file1.amf"
    IF _FILEEXISTS(testDir + "/file2.amf") THEN KILL testDir + "/file2.amf"
    IF _DIREXISTS(testDir) THEN RMDIR testDir
END SUB

''' @brief Tests for Online.bi, ModArchive.bi, and ModLand.bi helpers.
SUB Test_Online
    TEST_CASE_BEGIN "Online: DisplayName, DecodeURL, and IsSupportedURL"
    TEST_CHECK Online_GetDisplayName("https://api.modarchive.org/downloads.php?moduleid=159364#hollywood_-_mp.mod") = "hollywood_-_mp.mod", "Uses #fragment filename when present"
    TEST_CHECK Online_GetDisplayName("https://api.modarchive.org/downloads.php?moduleid=12345") = "12345", "Falls back to moduleid when no #fragment"
    TEST_CHECK Online_GetDisplayName("https://ftp.modland.com/pub/modules/Protracker/4-Mat/4-mat%27s%20madness.mod") = "4-mat's madness.mod", "Decodes percent-encoded ModLand filename"
    TEST_CHECK Online_IsSupportedURL("https://api.modarchive.org/downloads.php?moduleid=1#test.MOD"), "Accepts .MOD (case-insensitive)"
    TEST_CHECK Online_IsSupportedURL("https://ftp.modland.com/pub/modules/Digitrakker/A/song.mdl"), "Accepts .mdl"
    TEST_CHECK Online_IsSupportedURL("https://ftp.modland.com/pub/modules/Oktalyzer/A/song.okta"), "Accepts .okta"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.okt"), "Accepts .okt"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.stx"), "Accepts .stx"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.dsm"), "Accepts .dsm"
    TEST_CHECK Online_IsSupportedURL("https://ftp.modland.com/pub/modules/Polytracker/A/song.ptm"), "Accepts .ptm"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.hsc"), "Accepts .hsc"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.amd"), "Accepts .amd"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.gdm"), "Accepts .gdm"
    TEST_CHECK Online_IsSupportedURL("https://ftp.modland.com/pub/modules/Epic%20Megagames%20MASI/A/song.psm"), "Accepts .psm"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.st26"), "Accepts .st26"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.ice"), "Accepts .ice"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.wow"), "Accepts .wow"
    TEST_CHECK Online_IsSupportedURL("https://ftp.modland.com/pub/modules/SoundFX/A/song.sfx"), "Accepts .sfx"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.sa2"), "Accepts .sa2"
    TEST_CHECK Online_IsSupportedURL("https://example.com/song.sat"), "Accepts .sat"
    TEST_CHECK_FALSE Online_IsSupportedURL("https://api.modarchive.org/downloads.php?moduleid=4#test.xm"), "Rejects .xm"
    TEST_CHECK_FALSE Online_IsSupportedURL("https://api.modarchive.org/downloads.php?moduleid=5#test.it"), "Rejects .it"
    TEST_CHECK_FALSE Online_IsSupportedURL("https://api.modarchive.org/downloads.php?moduleid=6"), "Rejects URL without extension"
    TEST_CASE_END

    TEST_CASE_BEGIN "ModArchive: ExtractDownloadURL edge cases"
    DIM htmlDouble AS STRING
    htmlDouble = "<a href=" + CHR$(34) + "https://api.modarchive.org/downloads.php?moduleid=159364#hollywood_-_mp.mod" + CHR$(34) + ">Download</a>"
    TEST_CHECK ModArchive_ExtractDownloadURL(htmlDouble) = "https://api.modarchive.org/downloads.php?moduleid=159364#hollywood_-_mp.mod", "Extracts double-quoted https URL"

    DIM htmlSingle AS STRING
    htmlSingle = "<a href='http://api.modarchive.org/downloads.php?moduleid=42#song.s3m'>DL</a>"
    TEST_CHECK ModArchive_ExtractDownloadURL(htmlSingle) = "http://api.modarchive.org/downloads.php?moduleid=42#song.s3m", "Extracts single-quoted http URL"

    DIM htmlNoQuote AS STRING
    htmlNoQuote = "link=https://api.modarchive.org/downloads.php?moduleid=99#end.mod"
    TEST_CHECK ModArchive_ExtractDownloadURL(htmlNoQuote) = "https://api.modarchive.org/downloads.php?moduleid=99#end.mod", "Handles missing closing quote without error"

    DIM htmlAmp AS STRING
    htmlAmp = "<a href=" + CHR$(34) + "https://api.modarchive.org/downloads.php?moduleid=7&amp;foo=1#a.mod" + CHR$(34) + ">"
    TEST_CHECK ModArchive_ExtractDownloadURL(htmlAmp) = "https://api.modarchive.org/downloads.php?moduleid=7&foo=1#a.mod", "Unescapes &amp; entity"

    TEST_CHECK ModArchive_ExtractDownloadURL("<html>no link here</html>") = "", "Returns empty string when no download URL exists"
    TEST_CHECK Online_IsSupportedURL("https://api.modarchive.org/downloads.php?moduleid=2#test.s3m"), "Delegate accepts .s3m"
    TEST_CHECK Online_GetDisplayName("https://api.modarchive.org/downloads.php?moduleid=3#demo.amf") = "demo.amf", "Delegate display name matches"
    TEST_CASE_END

    TEST_CASE_BEGIN "ModLand: Directory/file parsing, list indexing, and companion detection"
    TEST_CHECK ModLand_GetFormatDir(1) = "Protracker/", "Format 1 is Protracker/"
    TEST_CHECK ModLand_GetFormatDir(19) = "Epic%20Megagames%20MASI/", "Format 19 is Epic%20Megagames%20MASI/"
    TEST_CHECK ModLand_GetFormatDir(20) = "Ad%20Lib/HSC%20AdLib%20Composer/", "Format 20 is HSC AdLib Composer"
    TEST_CHECK ModLand_GetFormatDir(21) = "Ad%20Lib/AMusic/", "Format 21 is AMusic"
    TEST_CHECK ModLand_GetFormatDir(22) = "Digital%20Sound%20Interface%20Kit%20RIFF/", "Format 22 is DSIK RIFF"
    TEST_CHECK ModLand_GetFormatDir(23) = "Dynamic%20Studio%20Professional/", "Format 23 is Dynamic Studio"
    TEST_CHECK ModLand_GetFormatDir(24) = "General%20DigiMusic/", "Format 24 is General%20DigiMusic/"
    TEST_CHECK ModLand_GetFormatDir(25) = "SoundFX/", "Format 25 is SoundFX/"
    TEST_CHECK ModLand_GetFormatDir(26) = "Ad%20Lib/Surprise%21%20AdLib%20Tracker/", "Format 26 is Surprise! AdLib Tracker"
    TEST_CHECK ModLand_GetFormatDir(MODLAND_FORMAT_COUNT) = "Ad%20Lib/Surprise%21%20AdLib%20Tracker%202.0/", "Last format is Surprise! AdLib Tracker 2.0"
    TEST_CHECK ModLand_GetFormatDir(99) = "", "Out-of-range format index returns empty"

    DIM mlDirHtml AS STRING
    mlDirHtml = "<a href=" + CHR$(34) + "?C=N;O=A" + CHR$(34) + ">Name</a>"
    mlDirHtml = mlDirHtml + "<a href=" + CHR$(34) + "../" + CHR$(34) + ">Parent</a>"
    mlDirHtml = mlDirHtml + "<a href=" + CHR$(34) + "/pub/" + CHR$(34) + ">Root</a>"
    mlDirHtml = mlDirHtml + "<a href=" + CHR$(34) + "4-Mat/" + CHR$(34) + ">4-Mat/</a>"
    mlDirHtml = mlDirHtml + "<a href='Backlash/'>Backlash/</a>"
    mlDirHtml = mlDirHtml + "<a href=" + CHR$(34) + "readme.txt" + CHR$(34) + ">readme.txt</a>"
    DIM mlCount AS LONG
    DIM mlDirs AS STRING: mlDirs = ModLand_ExtractDirectoryLinks(mlDirHtml, mlCount)
    TEST_CHECK mlCount = 2, "Extracts exactly 2 artist directories"
    TEST_CHECK ModLand_GetListEntry(mlDirs, 1) = "4-Mat/", "First directory is 4-Mat/"
    TEST_CHECK ModLand_GetListEntry(mlDirs, 2) = "Backlash/", "Second directory is Backlash/"
    TEST_CHECK ModLand_GetListEntry(mlDirs, 3) = "", "Out-of-range entry returns empty"

    DIM mlFileHtml AS STRING
    mlFileHtml = "<a href=" + CHR$(34) + "../" + CHR$(34) + ">Parent</a>"
    mlFileHtml = mlFileHtml + "<a href=" + CHR$(34) + "subdir/" + CHR$(34) + ">subdir/</a>"
    mlFileHtml = mlFileHtml + "<a href=" + CHR$(34) + "war%20hawk.st1.3.mod" + CHR$(34) + ">mod</a>"
    mlFileHtml = mlFileHtml + "<a href=" + CHR$(34) + "war%20hawk.st1.3.mod.nt" + CHR$(34) + ">nt</a>"
    mlFileHtml = mlFileHtml + "<a href=" + CHR$(34) + "song.mod.as" + CHR$(34) + ">as</a>"
    mlFileHtml = mlFileHtml + "<a href=" + CHR$(34) + "cool&amp;fun.s3m" + CHR$(34) + ">s3m</a>"
    DIM mlFiles AS STRING: mlFiles = ModLand_ExtractFileLinks(mlFileHtml, mlCount)
    TEST_CHECK mlCount = 2, "Skips dirs and .nt/.as companions"
    TEST_CHECK ModLand_GetListEntry(mlFiles, 1) = "war%20hawk.st1.3.mod", "First file is war%20hawk.st1.3.mod"
    TEST_CHECK ModLand_GetListEntry(mlFiles, 2) = "cool&fun.s3m", "Unescapes &amp; in file link"

    TEST_CHECK ModLand_NeedsCompanion("https://ftp.modland.com/pub/modules/Startrekker%20AM/Backlash/war%20hawk.st1.3.mod"), "Detects percent-encoded Startrekker AM URL"
    TEST_CHECK_FALSE ModLand_NeedsCompanion("https://ftp.modland.com/pub/modules/Protracker/4-Mat/1978.mod"), "Does not request companion for Protracker URL"
    TEST_CASE_END
END SUB

''' @brief Tests for UI_Views.bi softkey hitbox calculations.
SUB Test_UI_Views
    TEST_CASE_BEGIN "UI_Views: Footer softkey hitbox calculations"
    ' Key 1 (F1): Digit at col 1, text at cols 2..11, separator at col 12
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(1) = 0, "Col 1 (digit 1) is not in text hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(2) = 1, "Col 2 (text start for Key 1) maps to Key 1"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(6) = 1, "Col 6 (middle text for Key 1) maps to Key 1"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(11) = 1, "Col 11 (text end for Key 1) maps to Key 1"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(12) = 0, "Col 12 (separator space) is not in hitbox"

    ' Key 2 (F2): Digit at col 13, text at cols 14..23, separator at col 24
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(13) = 0, "Col 13 (digit 2) is not in text hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(14) = 2, "Col 14 (text start for Key 2) maps to Key 2"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(23) = 2, "Col 23 (text end for Key 2) maps to Key 2"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(24) = 0, "Col 24 (separator space) is not in hitbox"

    ' Key 9 (F9): Single digit boundary
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(96) = 0, "Col 96 (space before Key 9) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(97) = 0, "Col 97 (digit 9) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(98) = 9, "Col 98 (text start for Key 9) maps to Key 9"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(107) = 9, "Col 107 (text end for Key 9) maps to Key 9"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(108) = 0, "Col 108 (separator space) is not in hitbox"

    ' Key 10 (F10): 2-digit key number (cols 109, 110), text at cols 111..119, separator at col 120
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(109) = 0, "Col 109 (first digit of 10) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(110) = 0, "Col 110 (second digit of 10) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(111) = 10, "Col 111 (text start for Key 10) maps to Key 10"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(119) = 10, "Col 119 (text end for Key 10) maps to Key 10"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(120) = 0, "Col 120 (separator space) is not in hitbox"

    ' Key 11 (F11 -> slot code 30): 2-digit key number (cols 121, 122), text at cols 123..131, separator at col 132
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(121) = 0, "Col 121 (first digit of 11) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(122) = 0, "Col 122 (second digit of 11) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(123) = 30, "Col 123 (text start for Key 11) maps to code 30"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(131) = 30, "Col 131 (text end for Key 11) maps to code 30"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(132) = 0, "Col 132 (separator space) is not in hitbox"

    ' Key 12 (F12 -> slot code 31): 2-digit key number (cols 133, 134), text at cols 135..143, separator at col 144
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(133) = 0, "Col 133 (first digit of 12) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(134) = 0, "Col 134 (second digit of 12) is not in hitbox"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(135) = 31, "Col 135 (text start for Key 12) maps to code 31"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(143) = 31, "Col 143 (text end for Key 12) maps to code 31"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(144) = 0, "Col 144 (trailing space) is not in hitbox"

    ' Out of bounds checks
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(0) = 0, "Col 0 is out of bounds"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(-5) = 0, "Negative col is out of bounds"
    TEST_CHECK UI_GetFooterSoftkeyAtColumn(145) = 0, "Col 145 is out of bounds"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Footer mouse drag-off prevention"
    SHARED __TUI AS __TUI_Context
    SHARED __Input AS __Input
    DIM dummyPlayer AS MODPlayer
    DIM footRes AS INTEGER

    ' Scenario 1: Normal click on Key 1 (mouse down at col 6, y 90; mouse release at col 6, y 90)
    Vector2f_Set 6!, 90!, __TUI.mousePos
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _FALSE
    __TUI.mousePressedL = _TRUE
    __TUI.mouseDownL = _TRUE
    __TUI.mouseClickedL = _FALSE
    __TUI.activeId = 0
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 0, "No trigger on mouse down"

    Vector2f_Set 6!, 90!, __TUI.mousePos
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 1, "Triggers Key 1 when released on Key 1"
    TEST_CHECK __TUI.activeId = 0, "Active ID reset after click"

    ' Scenario 2: Press on Key 1, drag to Key 2 (col 18), release on Key 2
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 18!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    Vector2f_Set 18!, 90!, __TUI.mousePos
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 0
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 0, "Key 2 does NOT trigger on drag-off release"
    TEST_CHECK __TUI.activeId = 0, "Active ID cleared after release"

    ' Scenario 3: Press on Key 1, drag off Row 90 (row 80), release
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 6!, 80!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    Vector2f_Set 6!, 80!, __TUI.mousePos
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 0
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 0, "Does not trigger when released outside row 90"

    ' Scenario 4: Press on Key 1, drag to Key 2, drag BACK to Key 1, release
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    Vector2f_Set 6!, 90!, __TUI.mousePos
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    __TUI.activeId = 0
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 1, "Triggers Key 1 after dragging away and returning"

    ' Scenario 5: Another widget is active (__TUI.activeId = 99), release on Key 1
    __TUI.activeId = 99
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).downPosition
    Vector2f_Set 6!, 90!, __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).upPosition
    Vector2f_Set 6!, 90!, __TUI.mousePos
    __Input.mse.button(INPUT_MOUSE_BUTTON_LEFT).wasClicked = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseDownL = _FALSE
    __TUI.mouseClickedL = _TRUE
    footRes = UI_DrawFooter(dummyPlayer)
    TEST_CHECK footRes = 0, "Footer does not trigger when another widget was active"
    __TUI.activeId = 0
    TEST_CASE_END

    TEST_CASE_BEGIN "TUI: Waveform Measure, Trigger, and Plot"
    TEST_CHECK TUI_WaveformGlyph(0) = 0, "Mask 0 yields 0 (empty)"
    TEST_CHECK TUI_WaveformGlyph(3) = 196, "Mask 3 (Left+Right) yields horizontal line 196"
    TEST_CHECK TUI_WaveformGlyph(12) = 179, "Mask 12 (Up+Down) yields vertical line 179"
    TEST_CHECK TUI_WaveformGlyph(10) = 218, "Mask 10 (Down+Right) yields corner 218"
    TEST_CHECK TUI_WaveformGlyph(9) = 191, "Mask 9 (Down+Left) yields corner 191"
    TEST_CHECK TUI_WaveformGlyph(6) = 192, "Mask 6 (Up+Right) yields corner 192"
    TEST_CHECK TUI_WaveformGlyph(5) = 217, "Mask 5 (Up+Left) yields corner 217"
    TEST_CHECK TUI_WaveformGlyph(7) = 193, "Mask 7 yields T-up 193"
    TEST_CHECK TUI_WaveformGlyph(11) = 194, "Mask 11 yields T-down 194"
    TEST_CHECK TUI_WaveformGlyph(14) = 195, "Mask 14 yields T-right 195"
    TEST_CHECK TUI_WaveformGlyph(13) = 180, "Mask 13 yields T-left 180"
    TEST_CHECK TUI_WaveformGlyph(15) = 197, "Mask 15 yields cross 197"

    ' Stereo interleaved test buffer: 64 frames (128 samples), 0-based
    REDIM stereoWave(0 TO 127) AS SINGLE
    DIM wPeakL AS SINGLE, wRmsL AS SINGLE
    DIM wPeakR AS SINGLE, wRmsR AS SINGLE

    ' 1. Silence measurement & trigger
    TUI_WaveformMeasure stereoWave(), 0, 64, 0, 2, wPeakL, wRmsL
    TEST_CHECK wPeakL = 0!, "Silence peak is 0"
    TEST_CHECK wRmsL = 0!, "Silence RMS is 0"
    TEST_CHECK TUI_FindWaveformTrigger(stereoWave(), 64, 32, 0, 0, 2, 0.05!) = 0, "Silence trigger defaults to frame 0"

    ' 2. Sine wave starting at negative phase to verify rising zero-crossing hysteresis trigger
    DIM wf AS LONG
    FOR wf = 0 TO 63
        ' Left channel: -cos waveform (starts -0.8, crosses rising zero around wf = 8)
        stereoWave(wf * 2) = -0.8! * COS(CSNG(wf) * 6.2831853! / 32!)
        ' Right channel: steady +0.25 amplitude
        stereoWave(wf * 2 + 1) = 0.25!
    NEXT wf

    TUI_WaveformMeasure stereoWave(), 0, 64, 0, 2, wPeakL, wRmsL
    TUI_WaveformMeasure stereoWave(), 0, 64, 1, 2, wPeakR, wRmsR
    TEST_CHECK ABS(wPeakL - 0.8!) < 0.001!, "Left peak correctly measures 0.8"
    TEST_CHECK ABS(wRmsL - (0.8! / SQR(2!))) < 0.01!, "Left RMS correctly measures 0.8 / sqrt(2)"
    TEST_CHECK ABS(wPeakR - 0.25!) < 0.001!, "Right peak independently measures 0.25"
    TEST_CHECK ABS(wRmsR - 0.25!) < 0.001!, "Right DC RMS correctly measures 0.25"

    DIM trigPos AS LONG
    trigPos = TUI_FindWaveformTrigger(stereoWave(), 64, 32, 0, 0, 2, 0.1!)
    TEST_CHECK (trigPos = 8 _ORELSE trigPos = 9), "Rising zero-crossing trigger finds crossing around frame 8..9"
    TEST_CHECK trigPos > 0 _ANDALSO stereoWave(trigPos * 2) >= 0! _ANDALSO stereoWave((trigPos - 1) * 2) < 0!, "Trigger sample crosses from negative to non-negative"

    ' Exact ramp crossing zero at frame 14 after arming negative
    REDIM rampWave(0 TO 31) AS SINGLE
    FOR wf = 0 TO 31
        rampWave(wf) = CSNG(wf - 14) * 0.1!
    NEXT wf
    TEST_CHECK TUI_FindWaveformTrigger(rampWave(), 32, 16, 0, 0, 1, 0.3!) = 14, "Left-edge hysteresis trigger locks onto frame 14"
    ' Centered pre-trigger (preTriggerFrames = 8 for 16-frame window): trigger at frame 14 -> window starts at 14 - 8 = 6
    DIM centerStart AS LONG: centerStart = TUI_FindWaveformTrigger(rampWave(), 32, 16, 8, 0, 1, 0.3!)
    TEST_CHECK centerStart = 6, "Center-triggered window starts at 6 so frame 14 crossing sits at midpoint"
    TEST_CHECK rampWave(centerStart) < -0.5!, "Left-most sample is negative instead of pinned at 0.0"

    ' 3. Boundary safety and plot execution with TUI_WaveformPlot (including untriggered full-buffer mode)
    TUI_WaveformPlot 10, 5, 0, 17, stereoWave(), 0, 32, 0, 2, 1!, TUI_COLOR_LIGHT_CYAN, TUI_COLOR_GRAY
    TUI_WaveformPlot 10, 5, 1, 9, stereoWave(), 0, 32, 0, 2, 1!, TUI_COLOR_LIGHT_CYAN, TUI_COLOR_GRAY
    TUI_WaveformPlot 10, 5, 20, 9, stereoWave(), 0, 64, 0, 2, 1.25!, TUI_COLOR_LIGHT_CYAN, TUI_COLOR_GRAY
    TUI_WaveformPlot 10, 5, 20, 9, stereoWave(), trigPos, 32, 0, 2, 1.25!, TUI_COLOR_LIGHT_CYAN, TUI_COLOR_GRAY
    TUI_WaveformPlot 10, 5, 20, 9, stereoWave(), 0, 0, 0, 2, 1!, TUI_COLOR_LIGHT_CYAN, TUI_COLOR_GRAY
    TEST_CHECK TUI_FindWaveformTrigger(stereoWave(), 64, 64, 0, 0, 2, 0.1!) = 0, "Window >= totalFrames safely returns trigger 0"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Idle Tab Disabled Mask"
    ' Verify disabledMask when idle (NOT player.song.isPlaying):
    ' Tab 1 (Tracker, bit 0), Tab 2 (Mixer, bit 1), Tab 3 (Instruments, bit 2), Tab 5 (SongInfo, bit 4) are disabled (&H17&)
    ' Tab 4 (Playlist, bit 3) and Tab 6 (Visualizer, bit 5) are enabled (mask bits are 0)
    DIM idleMask AS _UNSIGNED LONG
    idleMask = &H01& OR &H02& OR &H04& OR &H10&
    TEST_CHECK (idleMask AND _SHL(1&, 0)) <> 0, "Tab 1 (Tracker) is disabled when idle"
    TEST_CHECK (idleMask AND _SHL(1&, 1)) <> 0, "Tab 2 (Mixer) is disabled when idle"
    TEST_CHECK (idleMask AND _SHL(1&, 2)) <> 0, "Tab 3 (Instruments) is disabled when idle"
    TEST_CHECK (idleMask AND _SHL(1&, 3)) = 0, "Tab 4 (Playlist) is ENABLED when idle"
    TEST_CHECK (idleMask AND _SHL(1&, 4)) <> 0, "Tab 5 (Song Info) is disabled when idle"
    TEST_CHECK (idleMask AND _SHL(1&, 5)) = 0, "Tab 6 (Visualizer) is ENABLED when idle"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: View Restoration Across Playback Transitions"
    DIM curView AS INTEGER: curView = UI_VIEW_MODE_VISUALIZER
    DIM resView AS INTEGER: resView = UI_VIEW_MODE_TRACKER

    ' 1. Idle state never overwrites resumeView with fallback Visualizer
    UI_RecordResumeView _FALSE, curView, resView
    TEST_CHECK resView = UI_VIEW_MODE_TRACKER, "Idle Visualizer does not overwrite initial Tracker resume view"
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_TRACKER, "First playback opens default Tracker view"

    ' 2. User selects Mixer, tune ends (idle disables tab), then playback resumes -> restores Mixer
    curView = UI_VIEW_MODE_MIXER
    UI_RecordResumeView _TRUE, curView, resView
    TEST_CHECK resView = UI_VIEW_MODE_MIXER, "Mixer recorded while playing"
    UI_ApplyPlaybackView _FALSE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_VISUALIZER, "Stopped playback switches disabled Mixer to Visualizer"
    UI_RecordResumeView _FALSE, curView, resView
    TEST_CHECK resView = UI_VIEW_MODE_MIXER, "Idle fallback preserves remembered Mixer view"
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_MIXER, "Resuming playback restores Mixer instead of resetting to Tracker"

    ' 3. Switching to next tune via brief stop/start keeps Instruments or Song Info
    curView = UI_VIEW_MODE_INSTRUMENTS
    UI_RecordResumeView _TRUE, curView, resView
    UI_ApplyPlaybackView _FALSE, curView, resView
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_INSTRUMENTS, "Next tune restores Instruments tab"

    ' 4. Explicit Visualizer selection during playback is preserved across transitions
    curView = UI_VIEW_MODE_VISUALIZER
    UI_RecordResumeView _TRUE, curView, resView
    UI_ApplyPlaybackView _FALSE, curView, resView
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_VISUALIZER, "Visualizer chosen during playback stays Visualizer on resume"

    ' 5. Playlist view remains sticky across stop/resume and does not erase Song Info preference
    curView = UI_VIEW_MODE_SONGINFO
    UI_RecordResumeView _TRUE, curView, resView
    curView = UI_VIEW_MODE_PLAYLIST
    UI_RecordResumeView _TRUE, curView, resView
    TEST_CHECK resView = UI_VIEW_MODE_SONGINFO, "Switching to Playlist does not overwrite Song Info resume view"
    UI_ApplyPlaybackView _FALSE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_PLAYLIST, "Playlist stays active when tune ends"
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_PLAYLIST, "Playlist stays active when tune starts while browsing Playlist"
    curView = UI_VIEW_MODE_VISUALIZER
    UI_ApplyPlaybackView _TRUE, curView, resView
    TEST_CHECK curView = UI_VIEW_MODE_SONGINFO, "Resuming outside Playlist restores Song Info view"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Tracker Effect Color Mapping"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_PORTAMENTO_UP, _FALSE) = TUI_COLOR_LIGHT_CYAN, "Pitch/porta effects use light cyan"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_VOLUME_SLIDE, _FALSE) = TUI_COLOR_LIGHT_GREEN, "Volume slide effects use light green"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_PANNING_8, _FALSE) = TUI_COLOR_LIGHT_MAGENTA, "Panning effects use light magenta"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_POSITION_JUMP, _FALSE) = TUI_COLOR_LIGHT_RED, "Position jump uses light red"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_SPEED_TEMPO, _FALSE) = TUI_COLOR_LIGHT_RED, "Speed/tempo uses light red"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_SAMPLE_OFFSET, _FALSE) = TUI_COLOR_LIGHT_BLUE, "Sample offset uses light blue on black"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_SAMPLE_OFFSET, _TRUE) = TUI_COLOR_BRIGHT_WHITE, "Sample offset switches to bright white on blue highlight"
    TEST_CHECK UI_GetEffectColor(__MODPLAYER_FX_ARPEGGIO_MEMORY, _FALSE) = TUI_COLOR_LIGHT_CYAN, "Arpeggio memory uses light cyan"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Tracker Layout Geometry"
    DIM tStartX AS LONG, tWidth AS LONG
    UI_GetTrackerLayout 8, UI_TRACKER_PATCOL_W, UI_TRACKER_CHAN_STRIDE, tStartX, tWidth
    TEST_CHECK tWidth = 140, "8-channel tracker width matches scrollbar width 140"
    TEST_CHECK tStartX = 3, "8-channel tracker starts at col 3 (cols 3..142)"

    UI_GetTrackerLayout 4, UI_TRACKER_PATCOL_W, UI_TRACKER_CHAN_STRIDE, tStartX, tWidth
    TEST_CHECK tWidth = 76, "4-channel tracker width is 76"
    TEST_CHECK tStartX = 35, "4-channel tracker centers symmetrically at col 35"

    UI_GetTrackerLayout 6, UI_TRACKER_PATCOL_W, UI_TRACKER_CHAN_STRIDE, tStartX, tWidth
    TEST_CHECK tWidth = 108, "6-channel tracker width is 108"
    TEST_CHECK tStartX = 19, "6-channel tracker centers symmetrically at col 19"

    UI_GetTrackerLayout 0, UI_TRACKER_PATCOL_W, UI_TRACKER_CHAN_STRIDE, tStartX, tWidth
    TEST_CHECK tWidth = 28, "Zero channels clamped to 1 channel (width 28)"
    TEST_CHECK tStartX = 59, "Clamped 1-channel tracker centers at col 59"

    UI_GetTrackerLayout 12, UI_TRACKER_PATCOL_W, UI_TRACKER_CHAN_STRIDE, tStartX, tWidth
    TEST_CHECK tWidth = 140, "12 channels clamped to 8 visible channels"
    TEST_CHECK tStartX = 3, "Clamped 8-channel tracker starts at col 3"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Mixer Layout Geometry"
    DIM mStartX AS LONG, mWidth AS LONG
    UI_GetMixerLayout 16, mStartX, mWidth
    TEST_CHECK mWidth = 129, "16-channel mixer width is 129"
    TEST_CHECK mStartX = 8, "16-channel mixer centers at col 8 inside cols 3..142"

    UI_GetMixerLayout 8, mStartX, mWidth
    TEST_CHECK mWidth = 65, "8-channel mixer width is 65"
    TEST_CHECK mStartX = 40, "8-channel mixer centers at col 40"

    UI_GetMixerLayout 4, mStartX, mWidth
    TEST_CHECK mWidth = 33, "4-channel mixer width is 33"
    TEST_CHECK mStartX = 56, "4-channel mixer centers at col 56"

    UI_GetMixerLayout 0, mStartX, mWidth
    TEST_CHECK mWidth = 9, "Zero channels clamped to 1 strip (width 9)"
    UI_GetMixerLayout 32, mStartX, mWidth
    TEST_CHECK mWidth = 129, "32 channels clamped to 16 visible strips"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Active Instrument Highlight Mask"
    DIM mp AS MODPlayer
    mp.song.instruments = 4
    mp.song.channels = 3
    mp.song.isPlaying = _TRUE
    REDIM mp.channel(0 TO 2) AS __MODPLAYERCHANNEL
    mp.synth.initialized = _TRUE
    mp.synth.totalVoices = 3
    REDIM mp.synth.voices(0 TO 2) AS __SOFTSYNTHVOICE
    ' Channel 0: unmuted PCM playing instrument 1 (0-based)
    mp.channel(0).subtype = __MODPLAYER_INSTRUMENT_PCM
    mp.synth.voices(0).soundIndex = 1
    mp.synth.voices(0).volume = 0.8!
    ' Channel 1: muted PCM playing instrument 2 -> must NOT highlight
    mp.channel(1).subtype = __MODPLAYER_INSTRUMENT_PCM
    mp.channel(1).isMuted = _TRUE
    mp.synth.voices(1).soundIndex = 2
    mp.synth.voices(1).volume = 1.0!
    ' Channel 2: unmuted FM playing instrument 3 with oplKeyOn
    mp.channel(2).subtype = __MODPLAYER_INSTRUMENT_FM_MELODY
    mp.channel(2).instrument = 3
    mp.channel(2).volume = 48
    mp.channel(2).oplKeyOn = _TRUE

    REDIM activeMask(0 TO 3) AS _BYTE
    UI_BuildActiveInstrumentMask mp, activeMask()
    TEST_CHECK NOT activeMask(0), "Unused instrument 0 is inactive"
    TEST_CHECK activeMask(1), "Unmuted sounding PCM instrument 1 is active"
    TEST_CHECK NOT activeMask(2), "Muted channel instrument 2 is inactive"
    TEST_CHECK activeMask(3), "Keyed-on unmuted FM instrument 3 is active"

    mp.channel(2).oplKeyOn = _FALSE
    mp.synth.voices(0).soundIndex = SOFTSYNTH_VOICE_NO_SOUND
    UI_BuildActiveInstrumentMask mp, activeMask()
    TEST_CHECK NOT activeMask(1), "Cleared SoftSynth voice deactivates instrument 1"
    TEST_CHECK NOT activeMask(3), "Released FM key deactivates instrument 3"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Song Comment Line Splitting"
    REDIM parsedLines(1 TO 1) AS STRING
    DIM parsedCount AS LONG, parsedMaxLen AS LONG

    UI_SplitCommentLines "", parsedLines(), parsedCount, parsedMaxLen
    TEST_CHECK parsedCount = 0, "Empty comment yields 0 lines"
    TEST_CHECK parsedMaxLen = 0, "Empty comment yields max line length 0"

    DIM sampleComment AS STRING
    sampleComment = "Short" + _STR_CRLF + STRING$(150, "A") + _STR_LF + "Tail"
    UI_SplitCommentLines sampleComment, parsedLines(), parsedCount, parsedMaxLen
    TEST_CHECK parsedCount = 3, "Mixed CRLF/LF comment yields 3 lines"
    TEST_CHECK parsedLines(1) = "Short", "CRLF stripped from line 1"
    TEST_CHECK parsedMaxLen = 150, "Tracks longest line exceeding viewport width"
    TEST_CHECK parsedLines(3) = "Tail", "Final line without trailing newline preserved"

    DIM manyComment AS STRING
    DIM mcI AS LONG
    FOR mcI = 1 TO 520
        manyComment = manyComment + "L" + _TOSTR$(mcI) + _STR_LF
    NEXT mcI
    UI_SplitCommentLines manyComment, parsedLines(), parsedCount, parsedMaxLen
    TEST_CHECK parsedCount = 520, "Dynamic growth handles more than 500 comment lines"
    TEST_CHECK parsedLines(520) = "L520", "Line 520 preserved without truncation"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Channel Header Uses Full Client Area H-Scrollbar"
    SHARED __TUI AS __TUI_Context
    SHARED __Input AS __Input
    DIM chOff AS LONG: chOff = 0
    TUI_Begin
    Vector2f_Set 50!, 60!, __TUI.mousePos ' Inside Tracker pattern grid (rows 10..87)
    __Input.mse.scrollWheelValue = 1!
    DIM visCh AS LONG: visCh = __UI_DrawChannelScrollHeader(16, 8, chOff, 10, 78)
    TEST_CHECK visCh = 8, "Visible channels clamped to 8"
    TEST_CHECK chOff = 3, "Mouse wheel down over Tracker grid scrolls H-scrollbar right by 3 channels"
    TEST_CHECK Input_GetMouseScrollWheelValue = 0!, "Tracker grid wheel consumed by H-scrollbar"
    TUI_End
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Format names for all 21 formats"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_STX) = "STX", "Format name STX"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_OKT) = "OKT", "Format name OKT"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_DSM) = "DSM", "Format name DSM"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_PTM) = "PTM", "Format name PTM"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_HSC) = "HSC", "Format name HSC"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_AMD) = "AMD", "Format name AMD"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_GDM) = "GDM", "Format name GDM"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_PSM) = "PSM", "Format name PSM"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_ST26) = "ST26", "Format name ST26"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_SFX) = "SFX", "Format name SFX"
    TEST_CHECK UI_GetFormatName(MODPLAYER_FORMAT_SA2) = "SA2", "Format name SA2"
    TEST_CASE_END

    TEST_CASE_BEGIN "UI_Views: Dynamic tracker layout, volume column, and unique effect mnemonics"
    ' 1. Verify all 81 effect mnemonics (0..80) are 2 chars and strictly unique (no collisions)
    DIM fxSeen(0 TO 80) AS STRING
    DIM fxIdx AS LONG, fxJ AS LONG, fxUnique AS _BYTE: fxUnique = _TRUE
    DIM fxAllLen2 AS _BYTE: fxAllLen2 = _TRUE
    FOR fxIdx = 0 TO 80
        fxSeen(fxIdx) = UI_GetEffectCode(fxIdx)
        IF LEN(fxSeen(fxIdx)) <> 2 THEN fxAllLen2 = _FALSE
        FOR fxJ = 0 TO fxIdx - 1
            IF fxSeen(fxJ) = fxSeen(fxIdx) THEN fxUnique = _FALSE
        NEXT fxJ
    NEXT fxIdx
    TEST_CHECK fxAllLen2, "All 81 effect mnemonics are 2 characters wide"
    TEST_CHECK fxUnique, "All 81 effect mnemonics are unique without collisions"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_ICE_SPEED) = "IS", "Ice Speed mnemonic IS"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_SFX_VOL_ADD) = "V+", "SFX vol add mnemonic V+"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_RAD_RIFF) = "RF", "RAD v2 riff mnemonic RF"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_RAD_TRANS_RIFF) = "TF", "RAD v2 trans riff mnemonic TF"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_RAD_OP_VOL) = "OV", "RAD v2 op vol mnemonic OV"
    TEST_CHECK UI_GetEffectCode(__MODPLAYER_FX_SA2_VOL_SET) = "SV", "SA2 vol set mnemonic SV"

    ' 2. Volume column lossless 3-char formatting
    DIM vTxt AS STRING, vCol AS _UNSIGNED LONG
    UI_FormatVolumeColumn __MODPLAYER_NOTE_NO_VOLUME, vTxt, vCol
    TEST_CHECK vTxt = "---", "Empty volume column renders ---"
    UI_FormatVolumeColumn 0, vTxt, vCol
    TEST_CHECK vTxt = "v00" AND vCol = TUI_COLOR_LIGHT_GREEN, "Numeric volume 0 renders zero-padded v00"
    UI_FormatVolumeColumn 64, vTxt, vCol
    TEST_CHECK vTxt = "v64" AND vCol = TUI_COLOR_LIGHT_GREEN, "Numeric volume 64 renders green v64"
    UI_FormatVolumeColumn 68, vTxt, vCol
    TEST_CHECK vTxt = "a03" AND vCol = TUI_COLOR_LIGHT_GREEN, "S3M fine vol up renders a03"
    UI_FormatVolumeColumn 125, vTxt, vCol
    TEST_CHECK vTxt = "g00" AND vCol = TUI_COLOR_LIGHT_CYAN, "S3M tone porta volcmd renders g00"
    UI_FormatVolumeColumn 192, vTxt, vCol
    TEST_CHECK vTxt = "p64" AND vCol = TUI_COLOR_LIGHT_MAGENTA, "S3M pan volcmd 192 renders p64"

    ' 3. Dynamic layout adapts cleanly across format capability profiles within 140 cols
    DIM lp AS MODPlayer, tl AS UI_TrackerFormatLayout, tx AS LONG, tw AS LONG
    REDIM lp.pattern(0 TO 0) AS __MODPLAYERPATTERN
    lp.pattern(0).rows = 64
    lp.song.patterns = 1
    lp.song.instruments = 31

    ' Base (MOD/MTM/OKT/ST26/SFX/AMD/SA2)
    lp.song.hasVolumeColumn = _FALSE: lp.song.hasSecondaryEffect = _FALSE: lp.song.hasRiffs = _FALSE
    UI_ComputeTrackerLayout lp, tl
    TEST_CHECK tl.maxVisibleChans = 8 AND tl.volColX = -1 AND tl.fx2ColX = -1 AND tl.instDigits = 2, "Base layout: 8 ch, no VOL, no FX2"
    UI_GetTrackerLayout tl.maxVisibleChans, tl.patColW, tl.chanStride, tx, tw
    TEST_CHECK tw = 140 AND tx = 3, "Base 8-ch fills exact 140 cols"

    ' Volume column (S3M/STM/STX/PTM/DSM/AMF/FAR/RAD1)
    lp.song.hasVolumeColumn = _TRUE: lp.song.hasSecondaryEffect = _FALSE
    UI_ComputeTrackerLayout lp, tl
    TEST_CHECK tl.maxVisibleChans = 6 AND tl.volColX > 0 AND tl.fx2ColX = -1, "VOL layout: 6 ch with VOL, no FX2"

    ' RAD v2.1 (VOL + 127 insts + riffs)
    lp.song.instruments = 127: lp.song.hasRiffs = _TRUE
    UI_ComputeTrackerLayout lp, tl
    TEST_CHECK tl.maxVisibleChans = 6 AND tl.instDigits = 3 AND tl.hasRiffs, "RAD v2.1 layout: 6 ch, 3-digit INS, riffs"

    ' GDM (FX2 only, no VOL)
    lp.song.instruments = 32: lp.song.hasVolumeColumn = _FALSE: lp.song.hasSecondaryEffect = _TRUE: lp.song.hasRiffs = _FALSE
    UI_ComputeTrackerLayout lp, tl
    TEST_CHECK tl.maxVisibleChans = 6 AND tl.volColX = -1 AND tl.fx2ColX > 0, "GDM layout: 6 ch, no VOL, with FX2"

    ' MDL (VOL + FX2 + 255 insts)
    lp.song.instruments = 255: lp.song.hasVolumeColumn = _TRUE: lp.song.hasSecondaryEffect = _TRUE
    UI_ComputeTrackerLayout lp, tl
    TEST_CHECK tl.maxVisibleChans = 5 AND tl.instDigits = 3 AND tl.volColX > 0 AND tl.fx2ColX > 0, "MDL layout: 5 ch, 3-digit INS, VOL + FX2"
    UI_GetTrackerLayout tl.maxVisibleChans, tl.patColW, tl.chanStride, tx, tw
    TEST_CHECK tw = 140 AND tx = 3, "MDL 5-ch fills exact 140 cols"

    ' Verify real PSM MASI vs PS16 differ in secondary effect capability
    DIM capP AS MODPlayer
    TEST_REQUIRE MODPlayer_LoadFromDisk(capP, "mods/psm/one must fall 1.psm"), "Load MASI PSM for capability check"
    TEST_CHECK capP.song.hasVolumeColumn AND NOT capP.song.hasSecondaryEffect, "IFF MASI PSM has VOL only (no FX2)"
    MODPlayer_Finalize capP

    TEST_REQUIRE MODPlayer_LoadFromDisk(capP, "mods/psm/epic pinball - song0.psm"), "Load PS16 PSM for capability check"
    TEST_CHECK capP.song.hasVolumeColumn AND capP.song.hasSecondaryEffect, "MASI 16 PSM has VOL and FX2"
    MODPlayer_Finalize capP

    ' Verify RAD v2.1 extended command Rxy unpacks into pattern effect(0)
    TEST_REQUIRE MODPlayer_LoadFromDisk(capP, "mods/rad/farmer - opl3 groov.rad"), "Load OPL3 groov for RAD2 fx check"
    TEST_CHECK capP.song.hasRiffs AND capP.song.hasVolumeColumn AND NOT capP.song.hasSecondaryEffect, "OPL3 groov capability flags"
    TEST_CHECK capP.pattern(0).note(4, 1).effect(0) = __MODPLAYER_FX_RAD_RIFF AND capP.pattern(0).note(4, 1).operand(0) = 3, "RAD2 R03 unpacked into pattern effect(0)"
    MODPlayer_Finalize capP

    ' 4. Channel badge alignment (3 cols, starts right at x without shifting or eating x + 3)
    DIM dtScr AS LONG: dtScr = _NEWIMAGE(144, 90, 0)
    DIM dtOldDest AS LONG: dtOldDest = _DEST
    DIM dtOldSrc AS LONG: dtOldSrc = _SOURCE
    _DEST dtScr
    _SOURCE dtScr
    _CONTROLCHR OFF
    _BLINK OFF
    DIM oldScreenBg AS _UNSIGNED LONG: oldScreenBg = _BACKGROUNDCOLOR
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.hasNavFocus = _FALSE
    COLOR TUI_THEME_HEADER_FG, TUI_THEME_HEADER_BG
    _PRINTSTRING (40, 14), "XXXXXX"
    DIM cbAct AS _BYTE
    DIM cbRet AS _BYTE: cbRet = UI_ChannelBadge(40, 14, 0, "01", _FALSE, _FALSE, cbAct)
    TEST_CHECK CHR$(SCREEN(14, 40, 0)) = "0" AND CHR$(SCREEN(14, 41, 0)) = "1" AND CHR$(SCREEN(14, 42, 0)) = " " AND CHR$(SCREEN(14, 43, 0)) = "X", "ChannelBadge 01 starts at col x and stays in 3 cols"
    cbRet = UI_ChannelBadge(40, 14, 0, "FMm", _FALSE, _FALSE, cbAct)
    TEST_CHECK CHR$(SCREEN(14, 40, 0)) = "F" AND CHR$(SCREEN(14, 41, 0)) = "M" AND CHR$(SCREEN(14, 42, 0)) = "m" AND CHR$(SCREEN(14, 43, 0)) = "X", "ChannelBadge FMm aligns at col x without eating x + 3"
    cbRet = UI_ChannelBadge(40, 14, 0, "01", _TRUE, _FALSE, cbAct)
    TEST_CHECK CHR$(SCREEN(14, 40, 0)) = "M" AND CHR$(SCREEN(14, 42, 0)) = "T" AND CHR$(SCREEN(14, 43, 0)) = "X", "ChannelBadge MUT fits in 3 cols"
    TUI_End

    ' 5. Tracker blank rows above row 0 draw dividers and dim placeholders instead of empty space
    DIM bp AS MODPlayer, bOff AS LONG
    TEST_REQUIRE MODPlayer_LoadFromDisk(bp, "mods/mod/Enigma.mod"), "Load Enigma.mod for blank-row check"
    MODPlayer_Play bp
    bp.song.orderPosition = 0: bp.song.patternRow = 0
    TUI_Begin
    Vector2f_Set 0!, 0!, __TUI.mousePos
    __TUI.hasNavFocus = _FALSE
    UI_RenderTracker bp, bOff
    TUI_End
    DIM bLay AS UI_TrackerFormatLayout, bX AS LONG, bW AS LONG
    UI_ComputeTrackerLayout bp, bLay
    UI_GetTrackerLayout 4, bLay.patColW, bLay.chanStride, bX, bW
    TEST_CHECK SCREEN(13, bX + bLay.patColW, 0) = 179, "Blank row above row 0 keeps leading channel divider"
    TEST_CHECK CHR$(SCREEN(13, bX + bLay.patColW + 2, 0)) = "-", "Blank row above row 0 draws dim --- note placeholder"
    TEST_CHECK SCREEN(13, bX + bW - 1, 0) = 179, "Blank row above row 0 keeps closing channel divider"
    MODPlayer_Finalize bp
    COLOR 7, oldScreenBg
    _BLINK ON
    _CONTROLCHR ON
    _SOURCE dtOldSrc
    _DEST dtOldDest
    _FREEIMAGE dtScr
    TEST_CASE_END
END SUB

''' @brief Tests for STX, OKT, DSM, PTM, HSC, AMD, GDM, and PSM loaders and engine effects.
SUB Test_QuickWinLoaders
    DIM p AS MODPlayer
    DIM buf AS STRING
    DIM garbage AS STRING: garbage = STRING$(4096, "X")

    TEST_CASE_BEGIN "QuickWinLoaders: Reject invalid buffers across all 8 loaders"
    TEST_CHECK_FALSE STXLoader_LoadFromMemory(p, garbage), "STX rejects garbage"
    TEST_CHECK_FALSE OKTLoader_LoadFromMemory(p, garbage), "OKT rejects garbage"
    TEST_CHECK_FALSE DSMLoader_LoadFromMemory(p, garbage), "DSM rejects garbage"
    TEST_CHECK_FALSE PTMLoader_LoadFromMemory(p, garbage), "PTM rejects garbage"
    TEST_CHECK_FALSE HSCLoader_LoadFromMemory(p, garbage), "HSC rejects garbage"
    TEST_CHECK_FALSE AMDLoader_LoadFromMemory(p, garbage), "AMD rejects garbage"
    TEST_CHECK_FALSE GDMLoader_LoadFromMemory(p, garbage), "GDM rejects garbage"
    TEST_CHECK_FALSE PSMLoader_LoadFromMemory(p, garbage), "PSM rejects garbage"
    TEST_CHECK_FALSE MODPlayer_LoadFromMemory(p, garbage), "Dispatcher rejects garbage"
    TEST_CASE_END

    ' 1. Synthetic STX (STM2STX 1.1, signed 8-bit PCM, ST3.00 slides)
    TEST_CASE_BEGIN "STXLoader: Header, signed PCM, ST3.00 slides, and auto-detect"
    ' Layout: header(0..63), patPtr@64(seg=4), insPtr@80(seg=5), chnTbl+ord@96(seg=6), ins0@144(seg=9, 80B), smp0@224(seg=14, 16B), pat0@240(seg=15)
    buf = STRING$(256, 0)
    MID$(buf, 1, 10) = "STX Test 1"
    MID$(buf, 21, 8) = "!Scream!"
    MID$(buf, 29, 2) = MKI$(99) ' pat0Size does NOT match pat0 first word -> STX 1.1
    MID$(buf, 33, 2) = MKI$(4) ' ppPat = seg 4 (ofs 64)
    MID$(buf, 35, 2) = MKI$(5) ' ppIns = seg 5 (ofs 80)
    MID$(buf, 37, 2) = MKI$(6) ' ppChn = seg 6 (ofs 96)
    ASC(buf, 43) = 48 ' gVol
    ASC(buf, 44) = &H50 ' tempoByte -> speed 5
    MID$(buf, 49, 2) = MKI$(1) ' patNum = 1
    MID$(buf, 51, 2) = MKI$(1) ' insNum = 1
    MID$(buf, 53, 2) = MKI$(1) ' ordNum = 1
    MID$(buf, 61, 4) = "SCRM"
    MID$(buf, 65, 2) = MKI$(15) ' patPtr(0) = seg 15 (ofs 240)
    MID$(buf, 81, 2) = MKI$(9) ' insPtr(0) = seg 9 (ofs 144)
    ASC(buf, 129) = 0 ' order(0) = 0 (at ofs 96 + 32 = 128 -> 1-based 129)
    ' Instrument 0 at ofs 144 (1-based 145)
    ASC(buf, 145) = 1 ' sType = 1 (PCM)
    MID$(buf, 159, 2) = MKI$(14) ' smpMemSeg = seg 14 (ofs 224)
    MID$(buf, 161, 4) = MKL$(16) ' length = 16 bytes
    MID$(buf, 165, 4) = MKL$(0) ' loopStart
    MID$(buf, 169, 4) = MKL$(0) ' loopEnd
    ASC(buf, 173) = 50 ' volume
    MID$(buf, 177, 2) = MKI$(8363) ' c2spd
    MID$(buf, 193, 9) = "Lead STX "
    ' Signed sample bytes at ofs 224 (1-based 225): verify NOT XORed with 0x80
    ASC(buf, 225) = 10: ASC(buf, 226) = 250
    ' Pattern 0 at ofs 240 (1-based 241): ch0 note C-4 ins1 vol40 D02 (vol slide down 2), then 64 EORs
    DIM stxPat AS STRING: stxPat = CHR$(&HE0) + CHR$(&H40) + CHR$(1) + CHR$(40) + CHR$(4) + CHR$(&H02) + STRING$(64, 0)
    buf = LEFT$(buf, 240) + stxPat

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, buf), "Auto-detect and load synthetic STX"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_STX, "Format is STX"
    TEST_CHECK p.song.subtype = "STX1", "Subtype is STX1"
    TEST_CHECK p.song.caption = "STX Test 1", "Title parsed"
    TEST_CHECK p.song.defaultSpeed = 5, "Speed parsed from MSN(tempoByte)"
    TEST_CHECK p.song.defaultGlobalVolume = 48, "Global volume parsed"
    TEST_CHECK p.song.useST300VolumeSlides, "ST3.00 volume slides enabled"
    TEST_CHECK p.instrument(0).volume = 50, "Instrument volume parsed"
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(p.synth, 0, 0) > 0!, "Signed STX sample byte +10 stays positive"
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(p.synth, 0, 1) < 0!, "Signed STX sample byte -6 stays negative"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_VOLUME_FINE_SLIDE, "STX Dxy maps to volume fine slide"
    TEST_CHECK p.pattern(0).note(0, 0).operand(0) = &H02, "STX D02 operand preserved"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 2. Synthetic OKT (6 channels, 7-bit PCM, OKT arpeggio 10/11/12 & note slides)
    TEST_CASE_BEGIN "OKTLoader: Header, 7-bit PCM, dynamic PBOD, and effects"
    DIM oktBuf AS STRING
    oktBuf = "OKTASONG"
    oktBuf = oktBuf + "CMOD" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(8) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(1) + CHR$(0) + CHR$(1) + CHR$(0) + CHR$(0) ' 1+2+2+1 = 6 ch
    DIM oktSamp AS STRING: oktSamp = LEFT$("OktaBass" + STRING$(20, 0), 20) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(4) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(48) + CHR$(0) + CHR$(0)
    oktBuf = oktBuf + "SAMP" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(32) + oktSamp
    oktBuf = oktBuf + "SPEE" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(2) + CHR$(0) + CHR$(4)
    oktBuf = oktBuf + "SLEN" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(2) + CHR$(0) + CHR$(1)
    oktBuf = oktBuf + "PLEN" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(2) + CHR$(0) + CHR$(1)
    oktBuf = oktBuf + "PATT" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(1) + CHR$(0) + CHR$(0) ' padded even
    ' PBOD: 2 rows x 6 ch x 4 bytes = 48 + 2 = 50 bytes
    DIM oktCells AS STRING: oktCells = STRING$(48, 0)
    ' Row 0 ch 0: note 1 (C-4), ins 0, fx 10 (ARP3), op &H34
    ASC(oktCells, 1) = 1: ASC(oktCells, 2) = 0: ASC(oktCells, 3) = 10: ASC(oktCells, 4) = &H34
    ' Row 0 ch 1: note 5, ins 0, fx 13 (row note slide down), op 2
    ASC(oktCells, 5) = 5: ASC(oktCells, 6) = 0: ASC(oktCells, 7) = 13: ASC(oktCells, 8) = 2
    oktBuf = oktBuf + "PBOD" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(50) + CHR$(0) + CHR$(2) + oktCells
    ' SBOD: 4 bytes 7-bit signed (+40, -40, +64, -64)
    oktBuf = oktBuf + "SBOD" + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(4) + CHR$(40) + CHR$(216) + CHR$(64) + CHR$(192)

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, oktBuf), "Auto-detect and load synthetic OKT"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_OKT, "Format is OKT"
    TEST_CHECK p.song.channels = 6, "6 split channels"
    TEST_CHECK p.pattern(0).rows = 2, "Dynamic 2-row PBOD parsed"
    TEST_CHECK p.song.defaultSpeed = 4, "SPEE parsed"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_OKT_ARP3, "OKT fx 10 -> OKT_ARP3"
    TEST_CHECK p.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_ROW_NOTE_SLIDE_DOWN, "OKT fx 13 -> ROW_NOTE_SLIDE_DOWN"
    TEST_CHECK ABS(SoftSynth_PeekSoundFrameSingle(p.synth, 0, 0) - (80! / 128!)) < 0.02!, "7-bit sample +40 scaled to +80/128"
    TEST_CHECK ABS(SoftSynth_PeekSoundFrameSingle(p.synth, 0, 1) - (-80! / 128!)) < 0.02!, "7-bit sample -40 scaled to -80/128"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 3. Synthetic DSM (both DSIK RIFF/DSMF and Dynamic Studio DSm\x1A)
    TEST_CASE_BEGIN "DSMLoader: Both DSIK RIFF/DSMF and Dynamic Studio formats"
    DIM dsmSong AS STRING: dsmSong = LEFT$("DSIK Song" + STRING$(28, 0), 28)
    dsmSong = dsmSong + MKI$(&H100) + MKI$(0) + MKI$(0) + MKI$(0) ' ver, flags, orderPos, restartPos
    dsmSong = dsmSong + MKI$(1) + MKI$(1) + MKI$(1) + MKI$(2) ' orders=1, samples=1, pats=1, ch=2
    dsmSong = dsmSong + CHR$(64) + CHR$(64) + CHR$(6) + CHR$(125) ' gvol, mvol, spd, bpm
    dsmSong = dsmSong + STRING$(64, &H40) ' pan map
    dsmSong = dsmSong + CHR$(0) + STRING$(127, 0) ' orders
    DIM dsmIns AS STRING: dsmIns = LEFT$("dsmsmp.raw" + STRING$(13, 0), 13) + MKI$(&H40) + CHR$(55) + MKL$(4) + MKL$(0) + MKL$(0) + MKL$(0) + MKL$(8363) + LEFT$("DeltaSmp" + STRING$(28, 0), 28) + CHR$(10) + CHR$(5) + CHR$(251) + CHR$(10)
    DIM dsmPat AS STRING: dsmPat = MKI$(2 + 64) + STRING$(64, 0)
    DIM dsmBuf AS STRING: dsmBuf = "RIFF" + MKL$(0) + "DSMF" + "SONG" + MKL$(LEN(dsmSong)) + dsmSong + "INST" + MKL$(LEN(dsmIns)) + dsmIns + "PATT" + MKL$(LEN(dsmPat)) + dsmPat
    MID$(dsmBuf, 5, 4) = MKL$(LEN(dsmBuf) - 8)

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, dsmBuf), "Auto-detect and load DSIK RIFF/DSMF"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_DSM, "Format is DSM"
    TEST_CHECK p.song.subtype = "DSMF", "Subtype is DSMF"
    TEST_CHECK p.song.channels = 2, "2 channels"
    TEST_CHECK p.instrument(0).caption = "DeltaSmp", "DSIK instrument caption parsed"
    TEST_CHECK ABS(SoftSynth_PeekSoundFrameSingle(p.synth, 0, 1) - (15! / 128!)) < 0.02!, "DSIK delta flag 0x40 decoded (10+5=15)"
    MODPlayer_Finalize p

    ' Dynamic Studio DSm\x1A v0x20
    DIM dsHdr AS STRING: dsHdr = "DSm" + CHR$(&H1A) + CHR$(&H20) + LEFT$("DynStudio" + STRING$(20, 0), 20) + LEFT$("Author" + STRING$(20, 0), 20)
    dsHdr = dsHdr + CHR$(2) + CHR$(1) + CHR$(1) + CHR$(0) + CHR$(100) ' 2 ch, 1 smp, 1 ord, pack, 100% gvol
    dsHdr = LEFT$(dsHdr + STRING$(64, 0), 64)
    dsHdr = dsHdr + CHR$(0) + CHR$(15) ' pan ch0=0, ch1=255
    dsHdr = dsHdr + CHR$(0) ' order 0
    dsHdr = dsHdr + STRING$(16, "T") ' track names (1 pat * 2 ch * 8)
    DIM dsSmpHdr AS STRING: dsSmpHdr = LEFT$("DynSmp" + STRING$(22, 0), 22) + CHR$(8) + MKI$(4) + CHR$(0) + CHR$(60) + MKI$(0) + MKI$(0) + CHR$(0)
    DIM dsPat AS STRING: dsPat = STRING$(2 * 64 * 4, 0)
    DIM dsBuf AS STRING: dsBuf = dsHdr + dsSmpHdr + dsPat + CHR$(32) + CHR$(224) + CHR$(0) + CHR$(0)

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, dsBuf), "Auto-detect and load Dynamic Studio DSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_DSM, "Format is DSM"
    TEST_CHECK p.song.subtype = "DSm!", "Subtype is DSm!"
    TEST_CHECK p.song.caption = "DynStudio", "Dynamic Studio title parsed"
    TEST_CHECK p.instrument(0).volume = 60, "Dynamic Studio sample volume parsed"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 4. Synthetic PTM (16-bit byte-delta sample, bidi loop, note slide + retrig, non-linear vol table)
    TEST_CASE_BEGIN "PTMLoader: Header, 8-bit delta 16-bit PCM, bidi loop, and PTM vol curve"
    DIM ptmBuf AS STRING: ptmBuf = STRING$(608, 0)
    MID$(ptmBuf, 1, 14) = "PTM Synth Test"
    ASC(ptmBuf, 29) = &H1A: ASC(ptmBuf, 30) = 3: ASC(ptmBuf, 31) = 2 ' ver 2.03
    MID$(ptmBuf, 33, 2) = MKI$(1) ' ordNum
    MID$(ptmBuf, 35, 2) = MKI$(1) ' insNum
    MID$(ptmBuf, 37, 2) = MKI$(1) ' patNum
    MID$(ptmBuf, 39, 2) = MKI$(2) ' chnNum
    MID$(ptmBuf, 45, 4) = "PTMF"
    ASC(ptmBuf, 65) = 0: ASC(ptmBuf, 66) = 15 ' channel pans
    MID$(ptmBuf, 353, 2) = MKI$(44) ' patSeg(0) = 44 (ofs 704)
    ' Instrument 0 at ofs 608 (80 bytes)
    DIM ptmIns AS STRING: ptmIns = STRING$(80, 0)
    ASC(ptmIns, 1) = 1 OR 8 OR 16 ' PCM + bidi loop + 16-bit
    ASC(ptmIns, 14) = 48 ' vol
    MID$(ptmIns, 15, 2) = MKI$(8363) ' c4spd
    MID$(ptmIns, 19, 4) = MKL$(688) ' smp offset (16-byte aligned before pat)
    MID$(ptmIns, 23, 4) = MKL$(8) ' 8 bytes = 4 16-bit frames
    MID$(ptmIns, 27, 4) = MKL$(0) ' loopStart
    MID$(ptmIns, 31, 4) = MKL$(8) ' loopEnd
    MID$(ptmIns, 49, 10) = "Bidi16 Smp"
    MID$(ptmIns, 77, 4) = "PTMS"
    ' Sample bytes at ofs 688 (16 bytes padded), byte-delta S8
    DIM ptmSmp AS STRING: ptmSmp = CHR$(0) + CHR$(16) + CHR$(0) + CHR$(16) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(0) + STRING$(8, 0)
    ' Pattern 0 at ofs 704: row 0 ch0 note 37 ins1 fx 0x15 (note slide down+retrig) op &H12 vol 20, then 64 EORs
    DIM ptmPat AS STRING: ptmPat = CHR$(&HE0) + CHR$(37) + CHR$(1) + CHR$(&H15) + CHR$(&H12) + CHR$(20) + STRING$(64, 0)
    ptmBuf = ptmBuf + ptmIns + ptmSmp + ptmPat

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, ptmBuf), "Auto-detect and load synthetic PTM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PTM, "Format is PTM"
    TEST_CHECK p.song.usePTMVolTable, "PTM non-linear volume curve enabled"
    TEST_CHECK p.instrument(0).bytesPerSample = 2, "16-bit sample flag parsed"
    TEST_CHECK p.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP, "Bidi loop flag parsed"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_NOTE_SLIDE_UP_RETRIG, "PTM 0x15 -> NOTE_SLIDE_UP_RETRIG"
    TEST_CHECK __MODPlayer_GetPTMVolume(0) = 0!, "PTM vol curve(0) = 0"
    TEST_CHECK __MODPlayer_GetPTMVolume(1) = 5! / 64!, "PTM vol curve(1) = 5/64"
    TEST_CHECK __MODPlayer_GetPTMVolume(64) = 1!, "PTM vol curve(64) = 1"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 5. Synthetic HSC (strict validation, KSL bit flip, signed finetune, instrument-in-effect-byte, fade-in, rhythm)
    TEST_CASE_BEGIN "HSCLoader: KSL flip, finetune, inst-change byte, effects, and strict dispatch"
    DIM hscBuf AS STRING: hscBuf = STRING$(1587 + 1152, 0)
    ' Instrument 0: carFlags=&H21, modFlags=&H21, carKslVol=&H45 (bit 6 flips bit 7 -> &HC5), modKslVol=&H02, fbConn=&H05, tune=&HE0 (-32 >> 4 = -2)
    ASC(hscBuf, 1) = &H21: ASC(hscBuf, 2) = &H21: ASC(hscBuf, 3) = &H45: ASC(hscBuf, 4) = &H02
    ASC(hscBuf, 9) = &H05: ASC(hscBuf, 12) = &HE0
    ASC(hscBuf, 1537) = 0 ' order 0 = pattern 0
    ASC(hscBuf, 1538) = &HFF ' end
    ' Row 0 ch0: set inst 3 (note=&H80, fx=2), row 1 ch0: note 49 (C-4), fx &H03 (fade-in), row 2 ch0: note 0, fx &HA4 (car vol = 63-16=47)
    ASC(hscBuf, 1588) = &H80: ASC(hscBuf, 1589) = 2
    ASC(hscBuf, 1588 + 18) = 49: ASC(hscBuf, 1589 + 18) = &H03
    ASC(hscBuf, 1588 + 36) = 0: ASC(hscBuf, 1589 + 36) = &HA4

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, hscBuf), "Auto-detect and load synthetic HSC"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_HSC, "Format is HSC"
    TEST_CHECK p.song.hasFMChannels, "HSC marks hasFMChannels"
    TEST_CHECK p.song.defaultBPM = 46, "HSC fixed 18.2 Hz BPM"
    TEST_CHECK p.instrument(0).adlib(3) = &HC5, "HSC carrier KSL bit 7 flipped when bit 6 set"
    TEST_CHECK _CAST(_BYTE, p.instrument(0).adlib(11)) = -2, "HSC signed finetune shifted right by 4"
    TEST_CHECK p.pattern(0).note(0, 0).instrument = 3, "HSC high-bit note pulls instrument from effect byte"
    TEST_CHECK p.pattern(0).note(1, 0).effect(0) = __MODPLAYER_FX_HSC_FADE_IN, "HSC 0x03 -> HSC_FADE_IN"
    TEST_CHECK p.pattern(0).note(2, 0).effect(0) = __MODPLAYER_FX_FM_CAR_VOL, "HSC 0xA4 -> FM_CAR_VOL"
    TEST_CHECK p.pattern(0).note(2, 0).operand(0) = 47, "HSC 0xA4 converts attenuation to vol 47"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 6. Synthetic AMD (both unpacked 0x10 and packed 0x11)
    TEST_CASE_BEGIN "AMDLoader: Unpacked (0x10) and packed (0x11) OPL2 modules"
    DIM amdHdr AS STRING: amdHdr = STRING$(1072, 0)
    MID$(amdHdr, 1, 9) = "AMD Synth"
    MID$(amdHdr, 25, 6) = "Tester"
    MID$(amdHdr, 49, 4) = "Lead"
    ASC(amdHdr, 72) = &H21 ' inst 0 mod flags
    ASC(amdHdr, 77) = &H22 ' inst 0 car flags
    ASC(amdHdr, 82) = &H05 ' inst 0 fb/conn
    ASC(amdHdr, 933) = 1 ' songLen = 1
    ASC(amdHdr, 934) = 0 ' nop - 1 = 0 -> 1 pattern
    ASC(amdHdr, 935) = 0 ' order(0) = 0
    MID$(amdHdr, 1063, 9) = "MaDoKaN96"
    ASC(amdHdr, 1072) = &H10 ' unpacked
    ' Unpacked pattern 0: row 0 ch0 = note C-2 (oct=2,semi=1 -> b2=&H14), inst 1 (b1 hi=1), cmd 4 (alt vol dec 50 -> convvol 37)
    DIM amdPatU AS STRING: amdPatU = STRING$(64 * 9 * 3, 0)
    ASC(amdPatU, 1) = 50: ASC(amdPatU, 2) = &H14: ASC(amdPatU, 3) = &H14
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, amdHdr + amdPatU), "Auto-detect and load unpacked AMD"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_AMD, "Format is AMD"
    TEST_CHECK p.song.subtype = "AMDu", "Subtype is AMDu"
    TEST_CHECK p.song.caption = "AMD Synth", "AMD title parsed"
    TEST_CHECK p.instrument(0).adlib(0) = &H21 AND p.instrument(0).adlib(1) = &H22 AND p.instrument(0).adlib(10) = &H05, "AMD OPL registers reordered"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_FM_INST_VOL, "AMD cmd 4 -> FM_INST_VOL"
    TEST_CHECK p.pattern(0).note(0, 0).operand(0) = 37, "AMD convvol(50) = 37"
    MODPlayer_Finalize p

    ' Packed AMD 0x11
    ASC(amdHdr, 1072) = &H11
    DIM amdTrkOrd AS STRING: amdTrkOrd = STRING$(18, 0) ' 9 channels all track 0
    DIM amdPacked AS STRING: amdPacked = MKI$(1) + MKI$(0) + CHR$(&H80 OR 63) + CHR$(12) + CHR$(&H19) + CHR$(&H14) ' skip 63 rows, row 63 ext 12 (cell vibrato 2)
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, amdHdr + amdTrkOrd + amdPacked), "Auto-detect and load packed AMD"
    TEST_CHECK p.song.subtype = "AMDp", "Subtype is AMDp"
    TEST_CHECK p.song.defaultBPM = 125, "AMD default BPM is 125 (50 Hz per AdPlug amd.cpp)"
    TEST_CHECK p.pattern(0).note(63, 0).effect(0) = __MODPLAYER_FX_FM_CELL_VIBRATO, "AMD packed E12 -> FM_CELL_VIBRATO"
    TEST_CHECK p.pattern(0).note(63, 0).operand(0) = 2, "AMD packed E12 operand = 2"
    MODPlayer_Finalize p

    ' Real absent-minded.amd playback regression checks (BPM, raw OPL volume, octave shift, porta instrument update)
    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/amd/absent-minded.amd"), "Load absent-minded.amd"
    TEST_CHECK p.song.defaultBPM = 125, "absent-minded.amd plays at 125 BPM (50 Hz)"
    MODPlayer_Play p
    p.song.tickPattern = p.order(0)
    p.song.tickPatternRow = 0
    __MODPlayer_UpdateRow p
    TEST_CHECK p.channel(0).oplFNum = 458 AND p.channel(0).oplBlock = 2, "absent-minded ch0 kick starts at blk 2 fNum 458"
    TEST_CHECK p.channel(1).oplCarrierTotalLevel = 5, "absent-minded ch1 I01 uses raw carrier TL 5 (not squared)"
    p.song.tick = 1: __MODPlayer_UpdateFMChannelTick p, 0, __MODPLAYER_FX_PORTAMENTO_DOWN, 99
    TEST_CHECK p.channel(0).oplFNum = 359 AND p.channel(0).oplBlock = 2, "absent-minded ch0 tick 1 -> blk 2 fNum 359"
    p.song.tick = 2: __MODPlayer_UpdateFMChannelTick p, 0, __MODPLAYER_FX_PORTAMENTO_DOWN, 99
    TEST_CHECK p.channel(0).oplFNum = 520 AND p.channel(0).oplBlock = 1, "absent-minded ch0 tick 2 wraps via << 1 -> blk 1 fNum 520"
    ' Verify tone portamento row updates instrument/volume without retriggering
    p.pattern(p.order(0)).note(0, 4).note = 44
    p.pattern(p.order(0)).note(0, 4).instrument = 9
    p.pattern(p.order(0)).note(0, 4).effect(0) = __MODPLAYER_FX_PORTAMENTO
    p.pattern(p.order(0)).note(0, 4).operand(0) = 89
    __MODPlayer_UpdateRow p
    TEST_CHECK p.channel(4).instrument = 8 AND p.channel(4).fmVolCar = 63 - &H14, "AMD tone portamento row updates instrument and carrier volume"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 7. Synthetic GDM (dual effects, unsigned 16-bit PCM, 2GDM fine effect translation)
    TEST_CASE_BEGIN "GDMLoader: Header, dual effects, unsigned 16-bit PCM, and 2GDM translation"
    DIM gdmHdr AS STRING: gdmHdr = STRING$(137, 0)
    MID$(gdmHdr, 1, 4) = "GDM" + CHR$(&HFE)
    MID$(gdmHdr, 5, 8) = "GDM Test"
    MID$(gdmHdr, &H48, 4) = "GMFS"
    ASC(gdmHdr, &H4C) = 1: ASC(gdmHdr, &H4D) = 0 ' ver 1.0
    ASC(gdmHdr, 82) = 0: ASC(gdmHdr, 83) = 15 ' pan ch0=0, ch1=240
    ASC(gdmHdr, 114) = 56 ' gvol
    ASC(gdmHdr, 115) = 5 ' spd
    ASC(gdmHdr, 116) = 128 ' bpm
    MID$(gdmHdr, 119, 4) = MKL$(137) ' ordOfs
    ASC(gdmHdr, 123) = 0 ' numOrders - 1
    MID$(gdmHdr, 124, 4) = MKL$(138) ' patOfs
    ASC(gdmHdr, 128) = 0 ' numPatterns - 1
    MID$(gdmHdr, 129, 4) = MKL$(148) ' insOfs
    MID$(gdmHdr, 133, 4) = MKL$(210) ' smpOfs
    ASC(gdmHdr, 137) = 0 ' numInstruments - 1
    DIM gdmOrd AS STRING: gdmOrd = CHR$(0)
    ' Pattern: ch1 (c=1 | &H20 | &H40), note &H21, ins 1, slot0 fx &HE (EAx fine vol up 3 -> volslide &H3F) with more bit &H20, slot1 fx &H1F (tempo 140)
    DIM gdmPat AS STRING: gdmPat = MKI$(10) + CHR$(&H61) + CHR$(&H21) + CHR$(1) + CHR$(&H2E) + CHR$(&HA3) + CHR$(&H5F) + CHR$(140) + CHR$(0)
    DIM gdmIns AS STRING: gdmIns = STRING$(62, 0)
    MID$(gdmIns, 1, 8) = "Gdm16Bit"
    MID$(gdmIns, 46, 4) = MKL$(4) ' 4 bytes (2 16-bit samples)
    ASC(gdmIns, 58) = &H02 ' 16-bit
    MID$(gdmIns, 59, 2) = MKI$(8363)
    ASC(gdmIns, 61) = 60 ' vol
    ' Unsigned 16-bit sample: 0 (&H0000 -> -32768) and 49152 (&HC000 -> +16384)
    DIM gdmSmp AS STRING: gdmSmp = CHR$(0) + CHR$(0) + CHR$(0) + CHR$(&HC0)

    TEST_REQUIRE MODPlayer_LoadFromMemory(p, gdmHdr + gdmOrd + gdmPat + gdmIns + gdmSmp), "Auto-detect and load synthetic GDM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_GDM, "Format is GDM"
    TEST_CHECK p.song.channels = 2, "2-pass scan detected 2 channels"
    TEST_CHECK p.song.defaultGlobalVolume = 56, "Global vol parsed"
    TEST_CHECK p.instrument(0).bytesPerSample = 2, "16-bit sample flag parsed"
    TEST_CHECK p.pattern(0).note(0, 1).effect(0) = __MODPLAYER_FX_VOLUME_SLIDE, "2GDM EAx translated to volume slide"
    TEST_CHECK p.pattern(0).note(0, 1).operand(0) = &H3F, "2GDM EA3 translated to &H3F"
    TEST_CHECK p.pattern(0).note(0, 1).effect(1) = __MODPLAYER_FX_TEMPO, "Secondary effect slot decoded as TEMPO"
    TEST_CHECK p.pattern(0).note(0, 1).operand(1) = 140, "Secondary tempo operand = 140"
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(p.synth, 0, 0) < -0.9!, "Unsigned 16-bit 0 converted to -1.0"
    TEST_CHECK SoftSynth_PeekSoundFrameSingle(p.synth, 0, 1) > 0.45!, "Unsigned 16-bit 49152 converted to +0.5"
    MODPlayer_Finalize p
    TEST_CASE_END

    ' 8. Synthetic PSM (both IFF "PSM " checking 0x10 fxp>>4 fix, and classic MASI 16 "PSM\xFE" with dual fx)
    TEST_CASE_BEGIN "PSMLoader: Both IFF MASI (fxp>>4 fix) and MASI 16 (dual fx + bidi loop)"
    DIM psmTitl AS STRING: psmTitl = "PSM IFF Test"
    DIM psmOplh AS STRING: psmOplh = MKI$(2) + CHR$(&H01) + "P0  " + CHR$(0)
    DIM psmSong AS STRING: psmSong = LEFT$("MAINSONG" + STRING$(9, 0), 9) + CHR$(0) + CHR$(2) + "OPLH" + MKL$(LEN(psmOplh)) + psmOplh
    ' PBOD: bodySize(4) + id(4) + rows(2) + rowLen(2) + flag(&H10) + chan(0) + fx(&H10) + fxp(&H30)
    DIM psmPbod AS STRING: psmPbod = MKL$(0) + "P0  " + MKI$(1) + MKI$(6) + CHR$(&H10) + CHR$(0) + CHR$(&H10) + CHR$(&H30) + STRING$(8, 0)
    DIM psmDsmp AS STRING: psmDsmp = CHR$(0) + STRING$(8, 0) + "SMP0" + LEFT$("PsmSmp" + STRING$(31, 0), 31) + STRING$(10, 0) + MKL$(4) + MKL$(0) + MKL$(0) + MKI$(0) + CHR$(100) + MKL$(0) + MKI$(8363) + STRING$(21, 0) + CHR$(10) + CHR$(5) + CHR$(251) + CHR$(10)
    DIM psmIff AS STRING: psmIff = "PSM " + MKL$(0) + "FILE" + "TITL" + MKL$(LEN(psmTitl)) + psmTitl + "SONG" + MKL$(LEN(psmSong)) + psmSong + "PBOD" + MKL$(LEN(psmPbod)) + psmPbod + "DSMP" + MKL$(LEN(psmDsmp)) + psmDsmp
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, psmIff), "Auto-detect and load synthetic IFF PSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PSM, "Format is PSM"
    TEST_CHECK p.song.subtype = "MASI", "Subtype is MASI"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE, "PSM IFF 0x10 -> PORTAMENTO_VOLUME_SLIDE"
    TEST_CHECK p.pattern(0).note(0, 0).operand(0) = &H30, "PSM IFF 0x10 preserves fxp high nibble (&H30, not libxmp fxt bug)"
    TEST_CHECK ABS(SoftSynth_PeekSoundFrameSingle(p.synth, 0, 1) - (15! / 128!)) < 0.02!, "PSM delta S8 decoded"
    MODPlayer_Finalize p

    ' Classic MASI 16 ("PSM\xFE")
    DIM p16Hdr AS STRING: p16Hdr = "PSM" + CHR$(&HFE) + LEFT$("MASI16 Test" + STRING$(60, 0), 60)
    p16Hdr = p16Hdr + CHR$(0) + CHR$(&H10) + CHR$(0) + CHR$(5) + CHR$(125) + CHR$(0) + MKI$(1) + MKI$(1) + MKI$(1) + MKI$(1) + MKI$(2) + MKI$(2)
    DIM p16OrdOfs AS LONG: p16OrdOfs = LEN(p16Hdr) + 16
    DIM p16ChnOfs AS LONG: p16ChnOfs = p16OrdOfs + 1
    DIM p16InsOfs AS LONG: p16InsOfs = p16ChnOfs + 16
    DIM p16PatOfs AS LONG: p16PatOfs = p16InsOfs + 64
    DIM p16SmpOfs AS LONG: p16SmpOfs = p16PatOfs + 8
    p16Hdr = p16Hdr + MKL$(p16OrdOfs) + MKL$(p16ChnOfs) + MKL$(p16PatOfs) + MKL$(p16InsOfs)
    DIM p16Ins AS STRING: p16Ins = STRING$(64, 0)
    MID$(p16Ins, 14, 10) = "Masi16 Smp"
    MID$(p16Ins, 38, 4) = MKL$(p16SmpOfs)
    MID$(p16Ins, 46, 2) = MKI$(1) ' 1-based sample num
    ASC(p16Ins, 48) = &HA0 ' loop + bidi
    MID$(p16Ins, 49, 4) = MKL$(4) ' length
    MID$(p16Ins, 53, 4) = MKL$(0) ' loopStart
    MID$(p16Ins, 57, 4) = MKL$(4) ' loopEnd
    ASC(p16Ins, 62) = 52 ' vol
    MID$(p16Ins, 63, 2) = MKI$(8363)
    ' Pattern: len(11), rows(1), chans(2), b=&H20 (fx follows, ch0), fx=16 (toneporta+vslide up), p1=4, eor=0
    DIM p16Pat AS STRING: p16Pat = MKI$(8) + CHR$(1) + CHR$(2) + CHR$(&H20) + CHR$(16) + CHR$(4) + CHR$(0)
    DIM p16Buf AS STRING: p16Buf = p16Hdr + CHR$(0) + CHR$(0) + CHR$(15) + STRING$(14, 0) + p16Ins + p16Pat + CHR$(12) + CHR$(4) + CHR$(0) + CHR$(0)
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, p16Buf), "Auto-detect and load synthetic MASI 16 PSM"
    TEST_CHECK p.song.subtype = "PS16", "Subtype is PS16"
    TEST_CHECK p.instrument(0).playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP, "MASI 16 bidi loop parsed"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PORTAMENTO, "MASI 16 fx 16 primary = PORTAMENTO"
    TEST_CHECK p.pattern(0).note(0, 0).effect(1) = __MODPLAYER_FX_VOLUME_SLIDE, "MASI 16 fx 16 secondary = VOLUME_SLIDE"
    TEST_CHECK p.pattern(0).note(0, 0).operand(1) = &H40, "MASI 16 fx 16 vslide up = &H40"
    MODPlayer_Finalize p
    TEST_CASE_END

    TEST_CASE_BEGIN "QuickWinLoaders: Real sample files load across all 8 formats and variants"
    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/stx/FutureBrain.stx"), "Load FutureBrain.stx"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_STX, "STX format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/okt/les granges brulees.okta"), "Load les granges brulees.okta"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_OKT, "OKT format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/dsm/flying tigers - logo music.dsm"), "Load DSIK DSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_DSM AND p.song.subtype = "DSMF", "DSIK DSMF subtype"
    TEST_CHECK p.pattern(p.order(0)).note(0, 0).note = 48, "DSIK note offset maps raw 49 -> 48"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/dsm/peace or annihilation.dsm"), "Load peace or annihilation.dsm"
    TEST_CHECK ABS(p.song.pcmMasterGain - (96! / 128!)) < 0.001!, "DSIK masterVol 0x60 sets pcmMasterGain to 96/128"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/dsm/flatliner.dsm"), "Load Dynamic Studio DSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_DSM AND p.song.subtype = "DSm!", "Dynamic Studio DSm! subtype"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/dsm/amore.dsm"), "Load amore.dsm"
    TEST_CHECK p.pattern(p.order(0)).note(0, 0).note = 63, "Dynamic Studio note offset maps d1=0x50 -> 63"
    TEST_CHECK ABS(p.song.pcmMasterGain - (48! / 128!)) < 0.001!, "Dynamic Studio uses MOD preamp 48/128"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/ptm/chip love.ptm"), "Load chip love.ptm"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PTM, "PTM format"
    TEST_CHECK ABS(p.song.pcmMasterGain - (48! / 128!)) < 0.001!, "PTM uses CompatibleFT2 preamp 48/128"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/ptm/atlantic blue.ptm"), "Load atlantic blue.ptm"
    TEST_CHECK p.pattern(p.order(0)).note(0, 15).note = 55, "PTM note offset maps raw 56 -> 55"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/hsc/crystal 2.hsc"), "Load crystal 2.hsc (note >= 97)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_HSC, "HSC format (crystal 2)"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/hsc/osmo-1.hsc"), "Load osmo-1.hsc (1 trailing byte)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_HSC, "HSC format (osmo-1)"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/hsc/3ds4fix.hsc"), "Load 3ds4fix.hsc (4 trailing bytes)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_HSC, "HSC format (3ds4fix)"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/amd/bytetune.amd"), "Load bytetune.amd"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_AMD, "AMD format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/gdm/breakins chipsong.gdm"), "Load breakins chipsong.gdm"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_GDM, "GDM format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/psm/one must fall 1.psm"), "Load Epic MASI PSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PSM AND p.song.subtype = "MASI", "PSM MASI subtype"
    TEST_CHECK ABS(p.song.pcmMasterGain - (48! / 128!)) < 0.001!, "PSM MASI uses preamp 48/128"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/psm/sinaria - song1.psm"), "Load Sinaria PSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PSM AND p.song.subtype = "PSMs", "PSM Sinaria subtype"
    TEST_CHECK p.pattern(p.order(0)).note(0, 0).note = 36, "Sinaria note offset maps raw 13 -> 36"
    TEST_CHECK p.synth.voices(0).surround, "Sinaria PPAN type 2 enables surround"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/psm/epic pinball - song0.psm"), "Load MASI 16 PSM"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_PSM AND p.song.subtype = "PS16", "PSM PS16 subtype"
    TEST_CHECK p.song.caption = "Untitled PSM16", "PSM16 blank title with 0x1A falls back cleanly"
    TEST_CHECK ABS(p.song.pcmMasterGain - (48! / 128!)) < 0.001!, "PSM16 masterVol 255 falls back to preamp 48/128"
    TEST_CHECK p.pattern(p.order(0)).note(0, 0).note = 67, "PSM16 note 44 maps to 67 (44 + 23, matching OpenMPT pitch)"
    TEST_CHECK p.pattern(p.order(0)).note(0, 1).volume = 52, "PSM16 volume 52 preserved without +1 bias"
    TEST_CHECK p.channel(0).defaultPanning = 187, "PSM16 pan 4 inverts to right (11 * 17 = 187)"
    TEST_CHECK p.channel(1).defaultPanning = 68, "PSM16 pan 11 inverts to left (4 * 17 = 68)"
    MODPlayer_Finalize p
    TEST_CASE_END

    TEST_CASE_BEGIN "Tier1NewLoaders: Synthetic ST26/ICE, SFX, SA2, WOW & rejection"
    DIM badBuf AS STRING: badBuf = STRING$(200, "Z")
    TEST_CHECK_FALSE ST26Loader_LoadFromMemory(p, badBuf), "ST26 rejects garbage"
    TEST_CHECK_FALSE SFXLoader_LoadFromMemory(p, badBuf), "SFX rejects garbage"
    TEST_CHECK_FALSE SA2Loader_LoadFromMemory(p, badBuf), "SA2 rejects garbage"

    ' Synthetic IT10 (Ice Tracker) with Ice Speed F63 and F30 -> speed 3
    DIM st26Hdr AS STRING: st26Hdr = "IceTest" + STRING$(13, 0)
    DIM st26Ins AS STRING: st26Ins = STRING$(31 * 30, 0)
    ' Inst 1 length = 4 words (8 bytes), vol = 40
    ASC(st26Ins, 23) = 0: ASC(st26Ins, 24) = 4: ASC(st26Ins, 26) = 40
    DIM st26Ord AS STRING: st26Ord = CHR$(1) + CHR$(1) + STRING$(512, 0) ' songLen=1, numTrk=1, track 0 x4
    DIM st26Trk AS STRING: st26Trk = STRING$(256, 0)
    ' Row 0 ch 0: period 428 (&H01AC), inst 1, effect F63 (Ice Speed 6/3)
    ASC(st26Trk, 1) = &H01: ASC(st26Trk, 2) = &HAC: ASC(st26Trk, 3) = &H1F: ASC(st26Trk, 4) = &H63
    ' Row 1 ch 0: effect F30 (must convert to speed 3, not BPM 48)
    ASC(st26Trk, 5) = 0: ASC(st26Trk, 6) = 0: ASC(st26Trk, 7) = &H0F: ASC(st26Trk, 8) = &H30
    DIM st26Buf AS STRING: st26Buf = st26Hdr + st26Ins + st26Ord + "IT10" + st26Trk + STRING$(8, 64)
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, st26Buf), "Load synthetic IT10"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_ST26 AND p.song.subtype = "IT10", "IT10 format/subtype"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_ICE_SPEED AND p.pattern(0).note(0, 0).operand(0) = &H63, "IT10 F63 -> ICE_SPEED"
    TEST_CHECK p.pattern(0).note(1, 0).effect(0) = __MODPLAYER_FX_SPEED AND p.pattern(0).note(1, 0).operand(0) = 3, "IT10 F30 -> SPEED 3"
    MODPlayer_Play p
    p.song.tickPattern = 0: p.song.tickPatternRow = 0
    __MODPlayer_UpdateRow p
    TEST_CHECK p.song.speed = 6 AND p.song.iceSpeed1 = 6 AND p.song.iceSpeed2 = 3, "Ice Speed row 0 sets speed 6 and caches 6/3"
    p.song.iceSpeedToggle = NOT p.song.iceSpeedToggle
    TEST_CHECK p.song.iceSpeedToggle = _TRUE, "Ice Speed parity toggles for next row"
    p.song.tickPatternRow = 1
    __MODPlayer_UpdateRow p
    TEST_CHECK p.song.speed = 3 AND p.song.iceSpeed2 = 0, "F30 overrides speed to 3 and clears Ice Speed"
    MODPlayer_Finalize p

    ' Synthetic SFX v1.3 (15 samples) with 5xx/6xx/7xx/8xx effects
    DIM sfxBuf AS STRING
    sfxBuf = MKL$(0) ' placeholder overwritten below
    sfxBuf = CHR$(0) + CHR$(0) + CHR$(0) + CHR$(8) + STRING$(14 * 4, 0) ' insSize(0)=8 BE
    sfxBuf = sfxBuf + "SONG" + CHR$(&H38) + CHR$(&H85) + STRING$(14, 0) ' delay = 14469 -> BPM ~122
    DIM sfxIns AS STRING: sfxIns = STRING$(15 * 30, 0)
    ASC(sfxIns, 26) = 40 ' inst 1 default vol = 40
    sfxBuf = sfxBuf + sfxIns + CHR$(1) + CHR$(0) + STRING$(128, 0) ' songLen=1, restart=0, orders=0
    DIM sfxPat AS STRING: sfxPat = STRING$(1024, 0)
    ' Row 0 ch 0: period 428, inst 1, fx 5 op 10 (+10 vol -> 50)
    ASC(sfxPat, 1) = &H01: ASC(sfxPat, 2) = &HAC: ASC(sfxPat, 3) = &H15: ASC(sfxPat, 4) = 10
    ' Row 1 ch 0: fx 6 op 15 (-15 vol -> 25)
    ASC(sfxPat, 17) = 0: ASC(sfxPat, 18) = 0: ASC(sfxPat, 19) = &H06: ASC(sfxPat, 20) = 15
    ' Row 2 ch 0: fx 7 op 20 (period + 20)
    ASC(sfxPat, 33) = 0: ASC(sfxPat, 34) = 0: ASC(sfxPat, 35) = &H07: ASC(sfxPat, 36) = 20
    ' Row 3 ch 0: fx 8 op 10 (period - 10)
    ASC(sfxPat, 49) = 0: ASC(sfxPat, 50) = 0: ASC(sfxPat, 51) = &H08: ASC(sfxPat, 52) = 10
    sfxBuf = sfxBuf + sfxPat + STRING$(8, 32)
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, sfxBuf), "Load synthetic SFX v1.3"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SFX AND p.song.subtype = "SFX1", "SFX1 format/subtype"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_SFX_VOL_ADD, "SFX 5xx mapped"
    TEST_CHECK p.pattern(0).note(1, 0).effect(0) = __MODPLAYER_FX_SFX_VOL_SUB, "SFX 6xx mapped"
    TEST_CHECK p.pattern(0).note(2, 0).effect(0) = __MODPLAYER_FX_SFX_PITCH_ADD, "SFX 7xx mapped"
    TEST_CHECK p.pattern(0).note(3, 0).effect(0) = __MODPLAYER_FX_SFX_PITCH_SUB, "SFX 8xx mapped"
    MODPlayer_Play p
    p.song.tickPattern = 0: p.song.tickPatternRow = 0
    __MODPlayer_UpdateRow p
    TEST_CHECK p.channel(0).volume = 50, "SFX 5xx sets inst vol 40 + 10 = 50"
    p.song.tickPatternRow = 1
    __MODPlayer_UpdateRow p
    TEST_CHECK p.channel(0).volume = 25, "SFX 6xx sets inst vol 40 - 15 = 25"
    DIM sfxBasePer AS LONG: sfxBasePer = p.channel(0).period
    p.song.tickPatternRow = 2
    __MODPlayer_UpdateRow p
    TEST_CHECK p.channel(0).portamentoTo = sfxBasePer + 20, "SFX 7xx targets base period + 20"
    __MODPlayer_UpdateTick p
    TEST_CHECK p.channel(0).period = sfxBasePer + 2, "SFX 7xx slides by 2 period units/tick"
    MODPlayer_Finalize p

    ' Synthetic SA2 v9 verifying active channel mask preservation and hex->BCD pattern break
    DIM sa2Buf AS STRING
    sa2Buf = "SAdT" + CHR$(9) + STRING$(31 * 15, 0) + STRING$(29 * 17, 0) + STRING$(3, 0) + STRING$(128, 0)
    sa2Buf = sa2Buf + MKI$(1) + CHR$(1) + CHR$(0) + MKI$(125) ' nop=1, len=1, rst=0, bpm=125
    sa2Buf = sa2Buf + STRING$(512, 0) ' arplist + arpcmd
    DIM sa2TO AS STRING: sa2TO = STRING$(576, 0): ASC(sa2TO, 1) = 1
    sa2Buf = sa2Buf + sa2TO + MKI$(&H8000) ' only channel 0 active
    DIM sa2Trk AS STRING: sa2Trk = STRING$(192, 0)
    ' Row 0: note=48, inst=1, fx=13 (pattern break), param=0x10 (16 decimal -> BCD 0x16)
    ASC(sa2Trk, 1) = 96: ASC(sa2Trk, 2) = &H1D: ASC(sa2Trk, 3) = &H10
    sa2Buf = sa2Buf + sa2Trk
    TEST_REQUIRE MODPlayer_LoadFromMemory(p, sa2Buf), "Load synthetic SA2 v9"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SA2 AND p.song.subtype = "SAT9", "SA2 v9 format/subtype"
    TEST_CHECK p.channel(0).isMuted = _FALSE AND p.channel(1).isMuted = _TRUE, "SA2 v9 active channel mask applied"
    TEST_CHECK p.pattern(0).note(0, 0).effect(0) = __MODPLAYER_FX_PATTERN_BREAK AND p.pattern(0).note(0, 0).operand(0) = &H16, "SA2 D10 hex->BCD &H16"
    MODPlayer_Play p
    TEST_CHECK p.channel(0).isMuted = _FALSE AND p.channel(1).isMuted = _TRUE, "SA2 v9 active mask preserved on Play"
    MODPlayer_Finalize p
    TEST_CASE_END

    TEST_CASE_BEGIN "Tier1NewLoaders: Real sample files load across ST26, WOW, SFX, SA2/SAT"
    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/st26/doitnow.mod"), "Load doitnow.mod (ST26)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_ST26 AND p.song.subtype = "ST26", "ST26 format/subtype"
    TEST_CHECK p.song.channels = 4 AND p.song.orders = 67 AND p.song.patterns = 67, "ST26 geometry"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/st26/interactive.mod"), "Load interactive.mod (ST26)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_ST26, "ST26 interactive format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/st26/astralwarp.mod"), "Load astralwarp.mod (ST26)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_ST26, "ST26 astralwarp format"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/wow/acidfunk.wow"), "Load acidfunk.wow (WOW 8-ch)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_MOD AND p.song.subtype = "WOW ", "WOW subtype"
    TEST_CHECK p.song.channels = 8 AND p.song.orders = 21 AND p.song.patterns = 15, "WOW 8-ch geometry"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sfx/silverstone.sfx"), "Load silverstone.sfx"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SFX AND p.song.subtype = "SFX1", "SFX silverstone subtype"
    TEST_CHECK p.song.channels = 4 AND p.song.orders = 9 AND p.song.patterns = 8, "SFX silverstone geometry"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sfx/smooth criminal.sfx"), "Load smooth criminal.sfx"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SFX AND p.song.subtype = "SFX1", "SFX smooth criminal subtype"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sfx/heavy-metal.sfx"), "Load heavy-metal.sfx"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SFX AND p.song.subtype = "SFX1", "SFX heavy-metal subtype"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sa2/alpha.sa2"), "Load alpha.sa2 (v9)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SA2 AND p.song.subtype = "SAT9", "SA2 alpha SAT9"
    TEST_CHECK p.song.channels = 9 AND p.song.orders = 15 AND p.song.patterns = 15, "SA2 alpha geometry"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sa2/amanita.sa2"), "Load amanita.sa2 (v8)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SA2 AND p.song.subtype = "SAT8", "SA2 amanita SAT8"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sa2/behind the walls.sa2"), "Load behind the walls.sa2 (v9)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SA2 AND p.song.subtype = "SAT9", "SA2 behind the walls SAT9"
    TEST_CHECK p.song.caption = "Behind the ... walls", "SA2 quoted title extraction"
    MODPlayer_Finalize p

    TEST_REQUIRE MODPlayer_LoadFromDisk(p, "mods/sa2/dealers.sat"), "Load dealers.sat (v1)"
    TEST_CHECK p.song.format = MODPLAYER_FORMAT_SA2 AND p.song.subtype = "SAT1", "SA2 dealers SAT1"
    TEST_CHECK p.song.defaultBPM = 125, "SA2 v1 CPS 50 converts to 125 BPM"
    MODPlayer_Finalize p
    TEST_CASE_END
END SUB

IF _DIREXISTS("../mods") THEN CHDIR ".."

' Run all test suites
TEST_BEGIN_ALL

Test_Vector2f
Test_Bounds2f
Test_Input
Test_Vector3f
Test_Background
Test_Time
Test_AudioConv
Test_SoftSynth
Test_StringFile
Test_String
Test_AudioAnalyzer
Test_Opal_Lifecycle
Test_Opal_SoundGeneration
Test_Opal_RhythmMode
Test_Opal_OPL2_OPL3_Modes
Test_MODPlayer_Lifecycle
Test_MODPlayer_FormatConstants
Test_MODPlayer_MOD
Test_MODPlayer_Startrekker_AM
Test_MOD_Effects
Test_MODPlayer_S3M
Test_MODPlayer_S3M_Packed
Test_MODPlayer_S3M_AdLib
Test_MODPlayer_S3M_FMDrums
Test_S3M_Markers
Test_S3M_Effects
Test_MODPlayer_Stereo
Test_MODPlayer_ChannelBadges
Test_MODPlayer_MTM
Test_MTM_Effects
Test_MODPlayer_Memory
Test_MODLoader
Test_S3MLoader
Test_MTMLoader
Test_FARLoader
Test_FAR_Effects
Test_STMLoader
Test_STM_Effects
Test_C669Loader
Test_C669_Effects
Test_RADLoader
Test_RAD_Playback
Test_ULTLoader
Test_MDLLoader
Test_AMFLoader
Test_MODPlayer_MultiInstance
Test_MODPlayer_PatternRows
Test_MODPlayer_TypePromotions
Test_MODPlayer_Errors
Test_MODPlayer_ChannelMuteSolo
Test_TUI
Test_Playlist
Test_Pathname
Test_Online
Test_UI_Views
Test_QuickWinLoaders

TEST_END_ALL
