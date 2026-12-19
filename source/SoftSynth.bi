'-----------------------------------------------------------------------------------------------------------------------
' Simple floating-point stereo PCM software synthesizer
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Math.bi'
'$INCLUDE:'Memory.bi'

$UNSTABLE:TYPEFIELDS

CONST SOFTSYNTH_VOICE_NO_SOUND = -1 ' used to unbind a sound from a voice
CONST SOFTSYNTH_VOICE_PLAY_FORWARD = 0 ' single-shot forward playback
CONST SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP = 1 ' forward-looping playback
CONST SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP = 2 ' bidirectional (ping-pong) looping playback
CONST SOFTSYNTH_VOICE_PLAY_REVERSE = 3 ' single-shot reverse playback
CONST SOFTSYNTH_VOICE_VOLUME_MAX! = 1! ' maximum volume of any sample
CONST SOFTSYNTH_VOICE_VOLUME_MIN! = 0! ' minimum volume
CONST SOFTSYNTH_VOICE_PAN_LEFT! = -1! ' leftmost panning position
CONST SOFTSYNTH_VOICE_PAN_RIGHT! = 1! ' rightmost panning position
CONST SOFTSYNTH_VOICE_PAN_CENTER! = 0! ' center pan position
CONST SOFTSYNTH_GLOBAL_VOLUME_MAX! = 1! ' max global volume
CONST SOFTSYNTH_MASTER_VOLUME_MAX! = 1! ' max master volume
CONST SOFTSYNTH_SOUND_BUFFER_CHANNELS = 2 ' stereo
CONST SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE = _SIZE_OF_SINGLE ' 4 bytes (SINGLE)
CONST SOFTSYNTH_SOUND_BUFFER_FRAME_SIZE = SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE * SOFTSYNTH_SOUND_BUFFER_CHANNELS
CONST SOFTSYNTH_SOUND_BUFFER_TIME_DEFAULT! = 0.05! ' minimum buffered time before refill
CONST __SOFTSYNTH_QUARTER_PI! = _PI(0.25)
CONST __SOFTSYNTH_MULTIPLIER_32_TO_16! = 32768!
CONST __SOFTSYNTH_MULTIPLIER_32_TO_8! = 128!
CONST __SOFTSYNTH_MULTIPLIER_16_TO_32! = 1! / 32768!
CONST __SOFTSYNTH_MULTIPLIER_8_TO_32! = 1! / 128!

' A single mono sound stored as floating-point frames
TYPE __SoftSynthSound
    _DYNAMIC frames(0 TO 0) AS SINGLE ' mono fp32 sample frames, independently sized per sound
    length AS _UNSIGNED LONG ' number of valid frames
END TYPE

' A single playback voice with all its state
TYPE __SoftSynthVoice
    sound AS LONG ' index into sounds array, or SOFTSYNTH_VOICE_NO_SOUND
    frequency AS _UNSIGNED LONG ' playback frequency in Hz
    pitch AS SINGLE ' frequency / sampleRate - step rate through frames
    volume AS SINGLE ' voice volume (0.0 - 1.0)
    panPosition AS SINGLE ' stereo pan (-1.0 left, 0.0 center, 1.0 right)
    leftGain AS SINGLE ' left channel gain (computed from panPosition)
    rightGain AS SINGLE ' right channel gain (computed from panPosition)
    surround AS _BYTE ' surround mode inverts one stereo side
    position AS SINGLE ' current fractional frame position in the sound buffer
    iPosition AS _UNSIGNED LONG ' integer part of position
    startPosition AS _UNSIGNED LONG ' loop start or playback start (in frames)
    endPosition AS _UNSIGNED LONG ' loop end or playback end (in frames)
    frame AS SINGLE ' current interpolated output frame
    oldFrame AS SINGLE ' previous frame (for smooth interpolation and anti-click)
    playMode AS LONG ' SOFTSYNTH_VOICE_PLAY_FORWARD, SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP, or SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP
    isReverse AS _BYTE ' true when voice is in the backward phase of bidirectional loop
    hasPendingLoop AS _BYTE ' true when a deferred loop/sample swap is queued for the next wrap
    nextSound AS LONG ' queued sound index (or SOFTSYNTH_VOICE_NO_SOUND to stop on wrap)
    nextPlayMode AS LONG ' queued playback mode on wrap
    nextStartPosition AS _UNSIGNED LONG ' queued loop start position in frames
    nextEndPosition AS _UNSIGNED LONG ' queued loop end position in frames
END TYPE

' Main synthesizer context - holds all sounds, voices, sound pipe, and mix buffer
TYPE SoftSynth
    _DYNAMIC sounds(0 TO 0) AS __SoftSynthSound ' managed sound slots
    _DYNAMIC voices(0 TO 0) AS __SoftSynthVoice ' managed voice slots
    sampleRate AS _UNSIGNED LONG ' mixer output sample rate
    activeVoices AS _UNSIGNED LONG ' count of currently active voices
    globalVolume AS SINGLE ' global volume multiplier (0.0 - 1.0)
    totalSounds AS LONG ' number of allocated sound slots
    totalVoices AS LONG ' number of allocated voice slots
    initialized AS _BYTE ' TRUE if initialized
    soundBufferFrames AS _UNSIGNED LONG ' size of the render buffer in frames
    soundBufferSamples AS _UNSIGNED LONG ' size of the render buffer in samples
    soundBufferBytes AS _UNSIGNED LONG ' size of the render buffer in bytes
    soundMasterVolume AS SINGLE ' QB64 sound pipe volume
    soundHandle AS LONG ' QB64 sound pipe handle
    _DYNAMIC soundBuffer(0 TO 0) AS SINGLE ' mixer buffer (stereo interleaved)
END TYPE

''' @brief Resets a voice structure to defaults (does NOT reset pan position).
''' @param voice Voice structure to reset.
SUB __SoftSynth_ResetVoice (voice AS __SoftSynthVoice)
    voice.sound = SOFTSYNTH_VOICE_NO_SOUND
    voice.volume = SOFTSYNTH_VOICE_VOLUME_MAX
    voice.frequency = 0
    voice.pitch = 0!
    voice.position = 0!
    voice.iPosition = 0
    voice.startPosition = 0
    voice.endPosition = 0
    voice.frame = 0!
    voice.oldFrame = 0!
    voice.surround = _FALSE
    voice.playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
    voice.isReverse = _FALSE
    voice.hasPendingLoop = _FALSE
    voice.nextSound = SOFTSYNTH_VOICE_NO_SOUND
    voice.nextPlayMode = SOFTSYNTH_VOICE_PLAY_FORWARD
    voice.nextStartPosition = 0
    voice.nextEndPosition = 0
END SUB

''' @brief Computes pan gains for a voice using equal-power (-3 dB) pan law.
''' @param voice Voice structure to update.
''' @param pan Panning value from -1.0 (left) to 1.0 (right).
SUB __SoftSynth_SetPanPosition (voice AS __SoftSynthVoice, pan AS SINGLE)
    DIM p AS SINGLE
    DIM panMapped AS SINGLE

    p = _CLAMP(pan, SOFTSYNTH_VOICE_PAN_LEFT, SOFTSYNTH_VOICE_PAN_RIGHT)
    voice.panPosition = p

    ' Map [-1, 1] to [0, PI/2] then use cos/sin for equal-power panning
    panMapped = (p + 1!) * __SOFTSYNTH_QUARTER_PI
    voice.leftGain = COS(panMapped)
    voice.rightGain = SIN(panMapped)
END SUB

''' @brief Converts a byte count to audio sample frame count.
''' @param bytes Total number of bytes.
''' @param bytesPerSample Bytes per sample (1 for 8-bit, 2 for 16-bit, 4 for 32-bit).
''' @param channels Channel count (1 for mono, 2 for stereo).
''' @return Number of sample frames.
FUNCTION SoftSynth_ConvertBytesToFrames~& (bytes AS _UNSIGNED LONG, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE)
    IF bytesPerSample <> 0 _ANDALSO channels <> 0 THEN
        SoftSynth_ConvertBytesToFrames = bytes \ (CLNG(bytesPerSample) * CLNG(channels))
    END IF
END FUNCTION

''' @brief Checks whether the synthesizer engine is initialized.
''' @param ctx Synthesizer context.
''' @return _TRUE if initialized, _FALSE otherwise.
FUNCTION SoftSynth_IsInitialized%% (ctx AS SoftSynth)
    SoftSynth_IsInitialized = ctx.initialized
END FUNCTION

''' @brief Initializes the SoftSynth and allocates all required audio resources.
''' @param ctx Synthesizer context.
''' @return _TRUE on success, _FALSE on failure.
FUNCTION SoftSynth_Initialize%% (ctx AS SoftSynth)
    ' Return true if already initialized
    IF ctx.initialized THEN
        SoftSynth_Initialize = _TRUE
        EXIT FUNCTION
    END IF

    ' Allocate a QB64 sound pipe
    ctx.soundHandle = _SNDOPENRAW
    IF ctx.soundHandle < 1 THEN EXIT FUNCTION

    ' Initialize synth state
    ctx.sampleRate = _SNDRATE
    IF ctx.sampleRate = 0 THEN
        _SNDCLOSE ctx.soundHandle
        ctx.soundHandle = 0
        EXIT FUNCTION
    END IF

    ctx.activeVoices = 0
    ctx.globalVolume = 1!
    ctx.totalSounds = 0
    ctx.totalVoices = 0

    ctx.soundMasterVolume = SOFTSYNTH_MASTER_VOLUME_MAX

    ' Allocate a ~40 ms mixer buffer, rounded down to power of 2
    ctx.soundBufferFrames = Math_RoundDownToPowerOf2(ctx.sampleRate * 0.04!)
    ctx.soundBufferSamples = ctx.soundBufferFrames * SOFTSYNTH_SOUND_BUFFER_CHANNELS
    ctx.soundBufferBytes = ctx.soundBufferSamples * SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE
    REDIM ctx.soundBuffer(0 TO ctx.soundBufferSamples - 1) AS SINGLE

    ctx.initialized = _TRUE
    SoftSynth_Initialize = _TRUE
END FUNCTION

''' @brief Finalizes the SoftSynth and frees all allocated sound and pipe resources.
''' @param ctx Synthesizer context.
SUB SoftSynth_Finalize (ctx AS SoftSynth)
    IF ctx.initialized THEN
        IF ctx.soundHandle > 0 THEN
            _SNDRAWDONE ctx.soundHandle
            _SNDCLOSE ctx.soundHandle
            ctx.soundHandle = 0
        END IF

        ' Release all sound data
        IF ctx.totalSounds > 0 THEN
            DIM i AS LONG
            FOR i = 0 TO ctx.totalSounds - 1
                ERASE ctx.sounds(i).frames
            NEXT
            ERASE ctx.sounds
        END IF

        ' Release all voices
        IF ctx.totalVoices > 0 THEN
            ERASE ctx.voices
        END IF

        ERASE ctx.soundBuffer

        ctx.totalSounds = 0
        ctx.totalVoices = 0
        ctx.initialized = _FALSE
    END IF
END SUB

''' @brief Gets the output sample rate of the synthesizer engine.
''' @param ctx Synthesizer context.
''' @return Sample rate in Hertz.
FUNCTION SoftSynth_GetSampleRate~& (ctx AS SoftSynth)
    SoftSynth_GetSampleRate = ctx.sampleRate
END FUNCTION

''' @brief Gets the total number of allocated sound slots.
''' @param ctx Synthesizer context.
''' @return Total sound slots count.
FUNCTION SoftSynth_GetTotalSounds~& (ctx AS SoftSynth)
    SoftSynth_GetTotalSounds = ctx.totalSounds
END FUNCTION

''' @brief Loads raw PCM audio sample data into a sound slot, converting to internal fp32 format.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index (0-based).
''' @param buffer Raw audio sample data buffer.
''' @param bytesPerSample Bytes per sample (1 for 8-bit, 2 for 16-bit, 4 for 32-bit float).
''' @param channels Channel count (multi-channel sounds are flattened to mono).
SUB SoftSynth_LoadSound (ctx AS SoftSynth, snd AS LONG, buffer AS STRING, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE)
    IF NOT ctx.initialized THEN EXIT SUB
    IF snd < 0 THEN EXIT SUB
    IF channels < 1 THEN EXIT SUB
    IF bytesPerSample <> 1 _ANDALSO bytesPerSample <> 2 _ANDALSO bytesPerSample <> 4 THEN EXIT SUB

    DIM bytes AS _UNSIGNED LONG
    bytes = LEN(buffer)
    IF bytes = 0 THEN EXIT SUB

    ' Ensure sound slot exists - grow the sounds array if needed
    IF snd >= ctx.totalSounds THEN
        DIM newCount AS LONG
        newCount = snd + 1
        IF ctx.totalSounds = 0 THEN
            REDIM ctx.sounds(0 TO newCount - 1) AS __SOFTSYNTHSOUND
        ELSE
            REDIM _PRESERVE ctx.sounds(0 TO newCount - 1) AS __SOFTSYNTHSOUND
        END IF
        ctx.totalSounds = newCount
    END IF

    ' Calculate total frames (mono output)
    DIM totalFrames AS _UNSIGNED LONG
    totalFrames = SoftSynth_ConvertBytesToFrames(bytes, bytesPerSample, channels)
    IF totalFrames = 0 THEN EXIT SUB

    ' Allocate the frame buffer for this sound
    REDIM ctx.sounds(snd).frames(0 TO totalFrames - 1) AS SINGLE
    ctx.sounds(snd).length = totalFrames

    DIM bytePos AS _UNSIGNED LONG: bytePos = 1
    DIM f AS _UNSIGNED LONG
    DIM c AS _UNSIGNED _BYTE
    DIM monoSum AS SINGLE

    SELECT CASE bytesPerSample
        CASE 1 ' 8-bit signed
            FOR f = 0 TO totalFrames - 1
                monoSum = 0!
                FOR c = 1 TO channels
                    DIM rawByte AS _BYTE: rawByte = _CAST(_BYTE, ASC(buffer, bytePos))
                    monoSum = monoSum + CSNG(rawByte) * __SOFTSYNTH_MULTIPLIER_8_TO_32
                    bytePos = bytePos + 1
                NEXT
                ctx.sounds(snd).frames(f) = monoSum
            NEXT

        CASE 2 ' 16-bit signed (little-endian)
            FOR f = 0 TO totalFrames - 1
                monoSum = 0!
                FOR c = 1 TO channels
                    DIM rawInt AS INTEGER
                    rawInt = _CAST(INTEGER, _SHL(_CAST(LONG, ASC(buffer, bytePos + 1)), 8) OR ASC(buffer, bytePos))
                    monoSum = monoSum + CSNG(rawInt) * __SOFTSYNTH_MULTIPLIER_16_TO_32
                    bytePos = bytePos + 2
                NEXT
                ctx.sounds(snd).frames(f) = monoSum
            NEXT

        CASE 4 ' 32-bit float
            FOR f = 0 TO totalFrames - 1
                monoSum = 0!
                FOR c = 1 TO channels
                    DIM rawSingle AS SINGLE: rawSingle = CVS(MID$(buffer, bytePos, 4))
                    monoSum = monoSum + rawSingle
                    bytePos = bytePos + 4
                NEXT
                ctx.sounds(snd).frames(f) = monoSum
            NEXT
    END SELECT
END SUB

''' @brief Reads a single sample frame from a loaded sound as a 32-bit float.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return Normalized sample value (-1.0 to 1.0).
FUNCTION SoftSynth_PeekSoundFrameSingle! (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT FUNCTION
    IF snd < 0 _ORELSE snd >= ctx.totalSounds THEN EXIT FUNCTION
    IF position >= ctx.sounds(snd).length THEN EXIT FUNCTION

    SoftSynth_PeekSoundFrameSingle = ctx.sounds(snd).frames(position)
END FUNCTION

''' @brief Writes a single sample frame to a loaded sound as a 32-bit float.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame Normalized sample value (-1.0 to 1.0).
SUB SoftSynth_PokeSoundFrameSingle (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS SINGLE)
    IF NOT ctx.initialized THEN EXIT SUB
    IF snd < 0 _ORELSE snd >= ctx.totalSounds THEN EXIT SUB
    IF position >= ctx.sounds(snd).length THEN EXIT SUB

    ctx.sounds(snd).frames(position) = frame
END SUB

''' @brief Reads a single sample frame from a loaded sound as a signed 16-bit integer.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return 16-bit signed sample value (-32768 to 32767).
FUNCTION SoftSynth_PeekSoundFrameInteger% (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG)
    SoftSynth_PeekSoundFrameInteger = _CAST(INTEGER, SoftSynth_PeekSoundFrameSingle(ctx, snd, position) * __SOFTSYNTH_MULTIPLIER_32_TO_16)
END FUNCTION

''' @brief Writes a single sample frame to a loaded sound as a signed 16-bit integer.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame 16-bit signed sample value (-32768 to 32767).
SUB SoftSynth_PokeSoundFrameInteger (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS INTEGER)
    SoftSynth_PokeSoundFrameSingle ctx, snd, position, frame * __SOFTSYNTH_MULTIPLIER_16_TO_32
END SUB

''' @brief Reads a single sample frame from a loaded sound as a signed 8-bit byte.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return 8-bit signed sample value (-128 to 127).
FUNCTION SoftSynth_PeekSoundFrameByte%% (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG)
    SoftSynth_PeekSoundFrameByte = _CAST(_BYTE, SoftSynth_PeekSoundFrameSingle(ctx, snd, position) * __SOFTSYNTH_MULTIPLIER_32_TO_8)
END FUNCTION

''' @brief Writes a single sample frame to a loaded sound as a signed 8-bit byte.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame 8-bit signed sample value (-128 to 127).
SUB SoftSynth_PokeSoundFrameByte (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS _BYTE)
    SoftSynth_PokeSoundFrameSingle ctx, snd, position, frame * __SOFTSYNTH_MULTIPLIER_8_TO_32
END SUB

''' @brief Gets the total number of allocated voice slots.
''' @param ctx Synthesizer context.
''' @return Number of voice slots.
FUNCTION SoftSynth_GetTotalVoices~& (ctx AS SoftSynth)
    SoftSynth_GetTotalVoices = ctx.totalVoices
END FUNCTION

''' @brief Sets total number of voice slots (re-allocates and clears all voices).
''' @param ctx Synthesizer context.
''' @param voices Number of voices to allocate.
SUB SoftSynth_SetTotalVoices (ctx AS SoftSynth, voices AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voices < 1 THEN EXIT SUB

    REDIM ctx.voices(0 TO voices - 1) AS __SOFTSYNTHVOICE
    ctx.totalVoices = voices

    ' Initialize all voices with defaults
    DIM v AS _UNSIGNED LONG
    FOR v = 0 TO voices - 1
        __SoftSynth_ResetVoice ctx.voices(v)
        __SoftSynth_SetPanPosition ctx.voices(v), SOFTSYNTH_VOICE_PAN_CENTER
    NEXT
END SUB

''' @brief Gets the active voice count updated during each audio mixing pass.
''' @param ctx Synthesizer context.
''' @return Number of active voices.
FUNCTION SoftSynth_GetActiveVoices~& (ctx AS SoftSynth)
    SoftSynth_GetActiveVoices = ctx.activeVoices
END FUNCTION

''' @brief Sets the volume for a specific voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param volume Volume level (0.0 to 1.0).
SUB SoftSynth_SetVoiceVolume (ctx AS SoftSynth, voice AS _UNSIGNED LONG, volume AS SINGLE)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB

    ctx.voices(voice).volume = _CLAMP(volume, SOFTSYNTH_VOICE_VOLUME_MIN, SOFTSYNTH_VOICE_VOLUME_MAX)
END SUB

''' @brief Gets the volume level of a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @return Voice volume level (0.0 to 1.0).
FUNCTION SoftSynth_GetVoiceVolume! (ctx AS SoftSynth, voice AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT FUNCTION
    IF voice >= ctx.totalVoices THEN EXIT FUNCTION

    SoftSynth_GetVoiceVolume = ctx.voices(voice).volume
END FUNCTION

''' @brief Sets the stereo pan position for a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param balance Panning balance from -1.0 (left) to 1.0 (right).
SUB SoftSynth_SetVoiceBalance (ctx AS SoftSynth, voice AS _UNSIGNED LONG, balance AS SINGLE)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB

    __SoftSynth_SetPanPosition ctx.voices(voice), balance
END SUB

''' @brief Enables or disables phase-inverted stereo surround on a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param enabled Nonzero to invert the left output channel.
SUB SoftSynth_SetVoiceSurround (ctx AS SoftSynth, voice AS _UNSIGNED LONG, enabled AS _BYTE)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB

    ctx.voices(voice).surround = (enabled <> _FALSE)
END SUB

''' @brief Gets the current stereo pan position of a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @return Pan position from -1.0 (left) to 1.0 (right).
FUNCTION SoftSynth_GetVoiceBalance! (ctx AS SoftSynth, voice AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT FUNCTION
    IF voice >= ctx.totalVoices THEN EXIT FUNCTION

    SoftSynth_GetVoiceBalance = ctx.voices(voice).panPosition
END FUNCTION

''' @brief Sets the playback frequency of a voice in Hertz.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param frequency Playback frequency in Hertz.
SUB SoftSynth_SetVoiceFrequency (ctx AS SoftSynth, voice AS _UNSIGNED LONG, frequency AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB
    IF frequency = 0 THEN EXIT SUB

    ctx.voices(voice).frequency = frequency
    ctx.voices(voice).pitch = CSNG(frequency) / CSNG(ctx.sampleRate)
END SUB

''' @brief Gets the current playback frequency of a voice in Hertz.
''' @param ctx Synthesizer context.
''' @return Playback frequency in Hertz.
FUNCTION SoftSynth_GetVoiceFrequency~& (ctx AS SoftSynth, voice AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT FUNCTION
    IF voice >= ctx.totalVoices THEN EXIT FUNCTION

    SoftSynth_GetVoiceFrequency = ctx.voices(voice).frequency
END FUNCTION

''' @brief Stops playback on a voice and unbinds its sound.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
SUB SoftSynth_StopVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB

    __SoftSynth_ResetVoice ctx.voices(voice)
END SUB

''' @brief Starts playback of a sound on a voice with specified parameters and loop points.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param snd Sound slot index.
''' @param position Initial playback position in sample frames.
''' @param mode Loop mode (SOFTSYNTH_VOICE_PLAY_FORWARD, FORWARD_LOOP, BIDIRECTIONAL_LOOP, or REVERSE).
''' @param startPosition Loop start position in sample frames.
''' @param endPosition Loop end position in sample frames.
SUB SoftSynth_PlayVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, position AS _UNSIGNED LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB
    IF snd < 0 _ORELSE snd >= ctx.totalSounds THEN EXIT SUB

    DIM v AS __SoftSynthVoice
    v = ctx.voices(voice) ' work on local copy to preserve pan
    v.hasPendingLoop = _FALSE
    v.nextSound = SOFTSYNTH_VOICE_NO_SOUND
    v.nextPlayMode = SOFTSYNTH_VOICE_PLAY_FORWARD
    v.nextStartPosition = 0
    v.nextEndPosition = 0

    IF mode < SOFTSYNTH_VOICE_PLAY_FORWARD _ORELSE mode > SOFTSYNTH_VOICE_PLAY_REVERSE THEN
        v.playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
    ELSE
        v.playMode = mode
    END IF

    IF v.playMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP _ORELSE v.playMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP THEN
        IF endPosition <= startPosition THEN
            v.playMode = SOFTSYNTH_VOICE_PLAY_FORWARD
        END IF
    END IF

    IF v.playMode = SOFTSYNTH_VOICE_PLAY_REVERSE THEN
        DIM revEnd AS _UNSIGNED LONG: revEnd = endPosition
        IF revEnd = 0 _ORELSE revEnd > ctx.sounds(snd).length THEN revEnd = ctx.sounds(snd).length
        IF revEnd <= startPosition _ORELSE position >= revEnd - startPosition THEN
            v.sound = SOFTSYNTH_VOICE_NO_SOUND
            v.isReverse = _TRUE
            v.position = 0!
            v.iPosition = 0
            v.startPosition = startPosition
            v.endPosition = revEnd
            v.frame = 0!
            v.oldFrame = 0!
        ELSE
            DIM revStartIdx AS _UNSIGNED LONG: revStartIdx = revEnd - 1 - position
            v.isReverse = _TRUE
            v.position = CSNG(revStartIdx)
            v.iPosition = revStartIdx
            v.startPosition = startPosition
            v.endPosition = revEnd
            v.sound = snd
            v.frame = ctx.sounds(snd).frames(revStartIdx)
            v.oldFrame = v.frame
        END IF
    ELSE
        v.isReverse = _FALSE

        v.position = CSNG(position)
        v.iPosition = position
        v.startPosition = startPosition
        v.endPosition = endPosition
        v.sound = snd

        ' Pre-fetch initial frames to avoid clicks/pops at start
        IF position < ctx.sounds(snd).length THEN
            v.frame = ctx.sounds(snd).frames(position)
            v.oldFrame = v.frame
        ELSE
            v.frame = 0!
            v.oldFrame = 0!
        END IF
    END IF

    ctx.voices(voice) = v
END SUB

''' @brief Queues a sound and loop range to take effect on the next loop or sample end (Amiga Paula sample swap).
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param snd Next sound slot index, or SOFTSYNTH_VOICE_NO_SOUND to stop when the current cycle finishes.
''' @param mode Next loop mode.
''' @param startPosition Next loop start position in sample frames.
''' @param endPosition Next loop end position in sample frames.
SUB SoftSynth_QueueVoiceLoop (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)
    IF NOT ctx.initialized THEN EXIT SUB
    IF voice >= ctx.totalVoices THEN EXIT SUB
    IF ctx.voices(voice).sound = SOFTSYNTH_VOICE_NO_SOUND THEN EXIT SUB

    IF snd = SOFTSYNTH_VOICE_NO_SOUND _ORELSE snd < 0 _ORELSE snd >= ctx.totalSounds _ORELSE ctx.sounds(snd).length = 0 _ORELSE mode <> SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP _ORELSE endPosition <= startPosition THEN
        ctx.voices(voice).hasPendingLoop = _TRUE
        ctx.voices(voice).nextSound = SOFTSYNTH_VOICE_NO_SOUND
        ctx.voices(voice).nextPlayMode = SOFTSYNTH_VOICE_PLAY_FORWARD
        ctx.voices(voice).nextStartPosition = 0
        ctx.voices(voice).nextEndPosition = 0
    ELSE
        ctx.voices(voice).hasPendingLoop = _TRUE
        ctx.voices(voice).nextSound = snd
        ctx.voices(voice).nextPlayMode = mode
        ctx.voices(voice).nextStartPosition = startPosition
        ctx.voices(voice).nextEndPosition = endPosition
    END IF
END SUB

''' @brief Sets the global volume multiplier applied across all voices.
''' @param ctx Synthesizer context.
''' @param volume Global volume level (0.0 to 1.0).
SUB SoftSynth_SetGlobalVolume (ctx AS SoftSynth, volume AS SINGLE)
    ctx.globalVolume = _CLAMP(volume, 0!, SOFTSYNTH_GLOBAL_VOLUME_MAX)
END SUB

''' @brief Gets the current global software volume level.
''' @param ctx Synthesizer context.
''' @return Global volume level (0.0 to 1.0).
FUNCTION SoftSynth_GetGlobalVolume! (ctx AS SoftSynth)
    SoftSynth_GetGlobalVolume = ctx.globalVolume
END FUNCTION

''' @brief Sets the master sound pipe volume via the QB64 audio engine.
''' @param ctx Synthesizer context.
''' @param volume Master volume level (0.0 to 1.0).
SUB SoftSynth_SetMasterVolume (ctx AS SoftSynth, volume AS SINGLE)
    ctx.soundMasterVolume = _CLAMP(volume, 0!, SOFTSYNTH_MASTER_VOLUME_MAX)
    _SNDVOL ctx.soundHandle, ctx.soundMasterVolume
END SUB

''' @brief Gets the master sound pipe volume level.
''' @param ctx Synthesizer context.
''' @return Master volume level (0.0 to 1.0).
FUNCTION SoftSynth_GetMasterVolume! (ctx AS SoftSynth)
    SoftSynth_GetMasterVolume = ctx.soundMasterVolume
END FUNCTION

''' @brief Gets the amount of queued unplayed audio time remaining in the sound pipe.
''' @param ctx Synthesizer context.
''' @return Remaining buffered audio duration in seconds.
FUNCTION SoftSynth_GetBufferedSoundTime# (ctx AS SoftSynth)
    SoftSynth_GetBufferedSoundTime = _SNDRAWLEN(ctx.soundHandle)
END FUNCTION

''' @brief Mixes all active voices into the internal buffer without pushing to the sound pipe.
''' @param ctx Synthesizer context.
''' @param frames Number of sample frames to render.
SUB SoftSynth_Render (ctx AS SoftSynth, frames AS _UNSIGNED LONG)
    IF NOT ctx.initialized _ORELSE frames = 0 _ORELSE ctx.totalVoices = 0 THEN EXIT SUB

    DIM totalSamples AS _UNSIGNED LONG: totalSamples = frames * SOFTSYNTH_SOUND_BUFFER_CHANNELS

    ' Resize buffer if frame count changed
    IF ctx.soundBufferFrames <> frames THEN
        ctx.soundBufferFrames = frames
        ctx.soundBufferSamples = totalSamples
        ctx.soundBufferBytes = ctx.soundBufferSamples * SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE
        REDIM ctx.soundBuffer(0 TO ctx.soundBufferSamples - 1) AS SINGLE
    ELSE
        ' Clear the buffer before rendering
        Memory_Set _OFFSET(ctx.soundBuffer(0)), 0, ctx.soundBufferBytes
    END IF

    ' Reset active voice counter
    ctx.activeVoices = 0

    ' Iterate through each voice completely
    DIM v AS _UNSIGNED LONG
    FOR v = 0 TO ctx.totalVoices - 1
        IF ctx.voices(v).sound = SOFTSYNTH_VOICE_NO_SOUND THEN _CONTINUE

        DIM sndIdx AS LONG: sndIdx = ctx.voices(v).sound
        IF sndIdx < 0 _ORELSE sndIdx >= ctx.totalSounds THEN
            ctx.voices(v).sound = SOFTSYNTH_VOICE_NO_SOUND
            _CONTINUE
        END IF

        DIM sndLen AS _UNSIGNED LONG: sndLen = ctx.sounds(sndIdx).length
        IF sndLen = 0 THEN
            ctx.voices(v).sound = SOFTSYNTH_VOICE_NO_SOUND
            _CONTINUE
        END IF

        ctx.activeVoices = ctx.activeVoices + 1

        DIM voicePos AS SINGLE: voicePos = ctx.voices(v).position
        DIM voiceIPos AS _UNSIGNED LONG: voiceIPos = ctx.voices(v).iPosition
        DIM voiceFrame AS SINGLE: voiceFrame = ctx.voices(v).frame
        DIM voiceOldFrame AS SINGLE: voiceOldFrame = ctx.voices(v).oldFrame
        DIM voicePitch AS SINGLE: voicePitch = ctx.voices(v).pitch
        DIM voiceVol AS SINGLE: voiceVol = ctx.voices(v).volume
        DIM voiceLGain AS SINGLE: voiceLGain = ctx.voices(v).leftGain
        DIM voiceRGain AS SINGLE: voiceRGain = ctx.voices(v).rightGain
        IF ctx.voices(v).surround THEN voiceLGain = -voiceLGain
        DIM voiceStartPos AS _UNSIGNED LONG: voiceStartPos = ctx.voices(v).startPosition
        DIM voiceEndPos AS _UNSIGNED LONG: voiceEndPos = ctx.voices(v).endPosition
        DIM voiceMode AS LONG: voiceMode = ctx.voices(v).playMode
        DIM voiceIsReverse AS _BYTE: voiceIsReverse = ctx.voices(v).isReverse
        DIM voiceHasPendingLoop AS _BYTE: voiceHasPendingLoop = ctx.voices(v).hasPendingLoop
        DIM voiceNextSound AS LONG: voiceNextSound = ctx.voices(v).nextSound
        DIM voiceNextMode AS LONG: voiceNextMode = ctx.voices(v).nextPlayMode
        DIM voiceNextStartPos AS _UNSIGNED LONG: voiceNextStartPos = ctx.voices(v).nextStartPosition
        DIM voiceNextEndPos AS _UNSIGNED LONG: voiceNextEndPos = ctx.voices(v).nextEndPosition
        DIM voiceSound AS LONG: voiceSound = sndIdx

        DIM outIdx AS _UNSIGNED LONG: outIdx = 0

        DIM s AS _UNSIGNED LONG
        FOR s = 0 TO frames - 1
            IF voiceMode = SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP THEN
                IF voiceIsReverse THEN
                    IF voicePos < CSNG(voiceStartPos) THEN
                        voiceIsReverse = _FALSE
                        voicePos = CSNG(voiceStartPos) + (CSNG(voiceStartPos) - voicePos)
                        IF voicePos > CSNG(voiceEndPos) THEN voicePos = CSNG(voiceEndPos)
                    END IF
                ELSE
                    IF voicePos > CSNG(voiceEndPos) THEN
                        voiceIsReverse = _TRUE
                        voicePos = CSNG(voiceEndPos) - (voicePos - CSNG(voiceEndPos))
                        IF voicePos < CSNG(voiceStartPos) THEN voicePos = CSNG(voiceStartPos)
                    END IF
                END IF
            ELSEIF voiceMode = SOFTSYNTH_VOICE_PLAY_REVERSE THEN
                IF voicePos < CSNG(voiceStartPos) THEN
                    voiceSound = SOFTSYNTH_VOICE_NO_SOUND
                    EXIT FOR
                END IF
            ELSE
                IF voicePos >= CSNG(voiceEndPos) THEN
                    IF voiceHasPendingLoop THEN
                        voiceHasPendingLoop = _FALSE
                        IF voiceNextSound = SOFTSYNTH_VOICE_NO_SOUND _ORELSE voiceNextSound >= ctx.totalSounds _ORELSE ctx.sounds(voiceNextSound).length = 0 THEN
                            voiceSound = SOFTSYNTH_VOICE_NO_SOUND
                            EXIT FOR
                        END IF
                        voicePos = CSNG(voiceNextStartPos) + (voicePos - CSNG(voiceEndPos))
                        voiceStartPos = voiceNextStartPos
                        voiceEndPos = voiceNextEndPos
                        voiceMode = voiceNextMode
                        sndIdx = voiceNextSound
                        voiceSound = sndIdx
                        sndLen = ctx.sounds(sndIdx).length
                        IF voiceEndPos > voiceStartPos THEN
                            WHILE voicePos >= CSNG(voiceEndPos)
                                voicePos = CSNG(voiceStartPos) + (voicePos - CSNG(voiceEndPos))
                            WEND
                        END IF
                        voiceIPos = sndLen
                    ELSEIF voiceMode = SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP THEN
                        voicePos = CSNG(voiceStartPos) + (voicePos - CSNG(voiceEndPos))
                        IF voiceEndPos > voiceStartPos THEN
                            WHILE voicePos >= CSNG(voiceEndPos)
                                voicePos = CSNG(voiceStartPos) + (voicePos - CSNG(voiceEndPos))
                            WEND
                        END IF
                    ELSE
                        voiceSound = SOFTSYNTH_VOICE_NO_SOUND
                        EXIT FOR
                    END IF
                END IF
            END IF

            IF voicePos < 0! THEN voicePos = 0!

            DIM curIPos AS _UNSIGNED LONG: curIPos = _CAST(_UNSIGNED LONG, voicePos)
            IF curIPos <> voiceIPos THEN
                voiceOldFrame = voiceFrame
                voiceIPos = curIPos
                IF curIPos < sndLen THEN
                    voiceFrame = ctx.sounds(sndIdx).frames(curIPos)
                END IF
            END IF

            DIM interpFrac AS SINGLE
            IF voiceIsReverse THEN
                interpFrac = 1! - (voicePos - CSNG(voiceIPos))
            ELSE
                interpFrac = voicePos - CSNG(voiceIPos)
            END IF
            DIM outFrame AS SINGLE
            outFrame = (voiceOldFrame + (voiceFrame - voiceOldFrame) * interpFrac) * voiceVol

            IF voiceIsReverse THEN
                voicePos = voicePos - voicePitch
            ELSE
                voicePos = voicePos + voicePitch
            END IF

            ctx.soundBuffer(outIdx) = ctx.soundBuffer(outIdx) + outFrame * voiceLGain
            ctx.soundBuffer(outIdx + 1) = ctx.soundBuffer(outIdx + 1) + outFrame * voiceRGain
            outIdx = outIdx + 2
        NEXT

        ctx.voices(v).sound = voiceSound
        ctx.voices(v).position = voicePos
        ctx.voices(v).iPosition = voiceIPos
        ctx.voices(v).startPosition = voiceStartPos
        ctx.voices(v).endPosition = voiceEndPos
        ctx.voices(v).playMode = voiceMode
        ctx.voices(v).frame = voiceFrame
        ctx.voices(v).oldFrame = voiceOldFrame
        ctx.voices(v).isReverse = voiceIsReverse
        ctx.voices(v).hasPendingLoop = voiceHasPendingLoop
    NEXT

    ' Apply global volume if not 1.0
    IF ctx.globalVolume <> 1! THEN
        DIM gVol AS SINGLE: gVol = ctx.globalVolume
        DIM si AS _UNSIGNED LONG
        FOR si = 0 TO totalSamples - 1
            ctx.soundBuffer(si) = ctx.soundBuffer(si) * gVol
        NEXT
    END IF
END SUB

''' @brief Feeds the rendered samples in the internal buffer to the QB64 sound pipe.
''' @param ctx Synthesizer context.
SUB SoftSynth_PushAudio (ctx AS SoftSynth)
    IF NOT ctx.initialized THEN EXIT SUB
    _SNDRAWBATCH ctx.soundBuffer(), SOFTSYNTH_SOUND_BUFFER_CHANNELS, ctx.soundHandle
END SUB
