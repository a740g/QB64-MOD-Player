'-----------------------------------------------------------------------------------------------------------------------
' Simple floating-point stereo PCM software synthesizer
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$UNSTABLE:TYPEFIELDS

CONST SOFTSYNTH_VOICE_NO_SOUND& = -1& ' used to unbind a sound from a voice
CONST SOFTSYNTH_VOICE_PLAY_FORWARD& = 0& ' single-shot forward playback
CONST SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP& = 1& ' forward-looping playback
CONST SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP& = 2& ' bidirectional (ping-pong) looping playback
CONST SOFTSYNTH_VOICE_PLAY_REVERSE& = 3& ' single-shot reverse playback
CONST SOFTSYNTH_VOICE_VOLUME_MAX! = 1! ' maximum volume of any sample
CONST SOFTSYNTH_VOICE_VOLUME_MIN! = 0! ' minimum volume
CONST SOFTSYNTH_VOICE_PAN_LEFT! = -1! ' leftmost panning position
CONST SOFTSYNTH_VOICE_PAN_RIGHT! = 1! ' rightmost panning position
CONST SOFTSYNTH_VOICE_PAN_CENTER! = 0! ' center pan position
CONST SOFTSYNTH_GLOBAL_VOLUME_MAX! = 1! ' max global volume
CONST SOFTSYNTH_MASTER_VOLUME_MAX! = 1! ' max master volume
CONST SOFTSYNTH_SOUND_BUFFER_CHANNELS& = 2& ' stereo
CONST SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE& = _SIZE_OF_SINGLE ' 4 bytes (SINGLE)
CONST SOFTSYNTH_SOUND_BUFFER_FRAME_SIZE& = SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE * SOFTSYNTH_SOUND_BUFFER_CHANNELS
CONST SOFTSYNTH_SOUND_BUFFER_TIME_DEFAULT! = 0.05! ' minimum buffered time before refill

' A single mono sound stored as floating-point frames
TYPE __SoftSynthSound
    _DYNAMIC frames(0 TO 0) AS SINGLE ' mono fp32 sample frames, independently sized per sound
    length AS _UNSIGNED LONG ' number of valid frames
END TYPE

' A single playback voice with all its state
TYPE __SoftSynthVoice
    soundIndex AS LONG ' index into sounds array, or SOFTSYNTH_VOICE_NO_SOUND
    frequency AS _UNSIGNED LONG ' playback frequency in Hz
    pitch AS SINGLE ' frequency / sampleRate - step rate through frames
    volume AS SINGLE ' voice volume (0.0 - 1.0)
    panPosition AS SINGLE ' stereo pan (-1.0 left, 0.0 center, 1.0 right)
    leftGain AS SINGLE ' left channel gain (computed from panPosition)
    rightGain AS SINGLE ' right channel gain (computed from panPosition)
    surround AS _BYTE ' surround mode inverts one stereo side
    position AS SINGLE ' current fractional frame position in the sound buffer
    startPosition AS _UNSIGNED LONG ' loop start or playback start (in frames)
    endPosition AS _UNSIGNED LONG ' loop end or playback end (in frames)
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
    soundBufferMem AS _MEM ' cached memory view of soundBuffer for fast per-tick clears
END TYPE

''' @brief Converts a byte count to audio sample frame count.
''' @param bytes Total number of bytes.
''' @param bytesPerSample Bytes per sample (1 for 8-bit, 2 for 16-bit, 4 for 32-bit).
''' @param channels Channel count (1 for mono, 2 for stereo).
''' @return Number of sample frames.
DECLARE FUNCTION SoftSynth_ConvertBytesToFrames (bytes AS _UNSIGNED LONG, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE) AS _UNSIGNED LONG

''' @brief Checks whether the synthesizer engine is initialized.
''' @param ctx Synthesizer context.
''' @return _TRUE if initialized, _FALSE otherwise.
DECLARE FUNCTION SoftSynth_IsInitialized (ctx AS SoftSynth) AS _BYTE

''' @brief Initializes the SoftSynth and allocates all required audio resources.
''' @param ctx Synthesizer context.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION SoftSynth_Initialize (ctx AS SoftSynth) AS _BYTE

''' @brief Finishes queued audio and closes the current output pipe.
''' @param ctx Synthesizer context.
DECLARE SUB SoftSynth_ClosePipe (ctx AS SoftSynth)

''' @brief Releases the sample data belonging to the previous song.
''' @param ctx Synthesizer context.
DECLARE SUB SoftSynth_ReleaseSounds (ctx AS SoftSynth)

''' @brief Finalizes the SoftSynth and frees all allocated sound and pipe resources.
''' @param ctx Synthesizer context.
DECLARE SUB SoftSynth_Finalize (ctx AS SoftSynth)

''' @brief Gets the output sample rate of the synthesizer engine.
''' @param ctx Synthesizer context.
''' @return Sample rate in Hertz.
DECLARE FUNCTION SoftSynth_GetSampleRate (ctx AS SoftSynth) AS _UNSIGNED LONG

''' @brief Gets the total number of allocated sound slots.
''' @param ctx Synthesizer context.
''' @return Total sound slots count.
DECLARE FUNCTION SoftSynth_GetTotalSounds (ctx AS SoftSynth) AS _UNSIGNED LONG

''' @brief Loads raw PCM audio sample data into a sound slot, converting to internal fp32 format.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index (0-based).
''' @param buffer Raw audio sample data buffer.
''' @param bytesPerSample Bytes per sample (1 for 8-bit, 2 for 16-bit, 4 for 32-bit float).
''' @param channels Channel count (multi-channel sounds are flattened to mono).
DECLARE SUB SoftSynth_LoadSound (ctx AS SoftSynth, snd AS LONG, buffer AS STRING, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE)

''' @brief Reads a single sample frame from a loaded sound as a 32-bit float.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return Normalized sample value (-1.0 to 1.0).
DECLARE FUNCTION SoftSynth_PeekSoundFrameSingle (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS SINGLE

''' @brief Writes a single sample frame to a loaded sound as a 32-bit float.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame Normalized sample value (-1.0 to 1.0).
DECLARE SUB SoftSynth_PokeSoundFrameSingle (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS SINGLE)

''' @brief Reads a single sample frame from a loaded sound as a signed 16-bit integer.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return 16-bit signed sample value (-32768 to 32767).
DECLARE FUNCTION SoftSynth_PeekSoundFrameInteger (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS INTEGER

''' @brief Writes a single sample frame to a loaded sound as a signed 16-bit integer.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame 16-bit signed sample value (-32768 to 32767).
DECLARE SUB SoftSynth_PokeSoundFrameInteger (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS INTEGER)

''' @brief Reads a single sample frame from a loaded sound as a signed 8-bit byte.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @return 8-bit signed sample value (-128 to 127).
DECLARE FUNCTION SoftSynth_PeekSoundFrameByte (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS _BYTE

''' @brief Writes a single sample frame to a loaded sound as a signed 8-bit byte.
''' @param ctx Synthesizer context.
''' @param snd Sound slot index.
''' @param position Sample frame index.
''' @param frame 8-bit signed sample value (-128 to 127).
DECLARE SUB SoftSynth_PokeSoundFrameByte (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS _BYTE)

''' @brief Gets the total number of allocated voice slots.
''' @param ctx Synthesizer context.
''' @return Number of voice slots.
DECLARE FUNCTION SoftSynth_GetTotalVoices (ctx AS SoftSynth) AS _UNSIGNED LONG

''' @brief Sets total number of voice slots (re-allocates and clears all voices).
''' @param ctx Synthesizer context.
''' @param voices Number of voices to allocate.
DECLARE SUB SoftSynth_SetTotalVoices (ctx AS SoftSynth, voices AS _UNSIGNED LONG)

''' @brief Gets the active voice count updated during each audio mixing pass.
''' @param ctx Synthesizer context.
''' @return Number of active voices.
DECLARE FUNCTION SoftSynth_GetActiveVoices (ctx AS SoftSynth) AS _UNSIGNED LONG

''' @brief Sets the volume for a specific voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param volume Volume level (0.0 to 1.0).
DECLARE SUB SoftSynth_SetVoiceVolume (ctx AS SoftSynth, voice AS _UNSIGNED LONG, volume AS SINGLE)

''' @brief Gets the volume level of a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @return Voice volume level (0.0 to 1.0).
DECLARE FUNCTION SoftSynth_GetVoiceVolume (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS SINGLE

''' @brief Sets the stereo pan position for a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param balance Panning balance from -1.0 (left) to 1.0 (right).
DECLARE SUB SoftSynth_SetVoiceBalance (ctx AS SoftSynth, voice AS _UNSIGNED LONG, balance AS SINGLE)

''' @brief Enables or disables phase-inverted stereo surround on a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param enabled Nonzero to invert the left output channel.
DECLARE SUB SoftSynth_SetVoiceSurround (ctx AS SoftSynth, voice AS _UNSIGNED LONG, enabled AS _BYTE)

''' @brief Gets the current stereo pan position of a voice.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @return Pan position from -1.0 (left) to 1.0 (right).
DECLARE FUNCTION SoftSynth_GetVoiceBalance (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS SINGLE

''' @brief Sets the playback frequency of a voice in Hertz.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param frequency Playback frequency in Hertz.
DECLARE SUB SoftSynth_SetVoiceFrequency (ctx AS SoftSynth, voice AS _UNSIGNED LONG, frequency AS _UNSIGNED LONG)

''' @brief Gets the current playback frequency of a voice in Hertz.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @return Playback frequency in Hertz.
DECLARE FUNCTION SoftSynth_GetVoiceFrequency (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS _UNSIGNED LONG

''' @brief Stops playback on a voice and unbinds its sound.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
DECLARE SUB SoftSynth_StopVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG)

''' @brief Starts playback of a sound on a voice with specified parameters and loop points.
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param snd Sound slot index.
''' @param position Initial playback position in sample frames.
''' @param mode Loop mode (SOFTSYNTH_VOICE_PLAY_FORWARD, FORWARD_LOOP, BIDIRECTIONAL_LOOP, or REVERSE).
''' @param startPosition Loop start position in sample frames.
''' @param endPosition Loop end position in sample frames.
DECLARE SUB SoftSynth_PlayVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, position AS _UNSIGNED LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)

''' @brief Queues a sound and loop range to take effect on the next loop or sample end (Amiga Paula sample swap).
''' @param ctx Synthesizer context.
''' @param voice Voice index (0-based).
''' @param snd Next sound slot index, or SOFTSYNTH_VOICE_NO_SOUND to stop when the current cycle finishes.
''' @param mode Next loop mode.
''' @param startPosition Next loop start position in sample frames.
''' @param endPosition Next loop end position in sample frames.
DECLARE SUB SoftSynth_QueueVoiceLoop (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)

''' @brief Sets the global volume multiplier applied across all voices.
''' @param ctx Synthesizer context.
''' @param volume Global volume level (0.0 to 1.0).
DECLARE SUB SoftSynth_SetGlobalVolume (ctx AS SoftSynth, volume AS SINGLE)

''' @brief Gets the current global software volume level.
''' @param ctx Synthesizer context.
''' @return Global volume level (0.0 to 1.0).
DECLARE FUNCTION SoftSynth_GetGlobalVolume (ctx AS SoftSynth) AS SINGLE

''' @brief Sets the master sound pipe volume via the QB64 audio engine.
''' @param ctx Synthesizer context.
''' @param volume Master volume level (0.0 to 1.0).
DECLARE SUB SoftSynth_SetMasterVolume (ctx AS SoftSynth, volume AS SINGLE)

''' @brief Gets the master sound pipe volume level.
''' @param ctx Synthesizer context.
''' @return Master volume level (0.0 to 1.0).
DECLARE FUNCTION SoftSynth_GetMasterVolume (ctx AS SoftSynth) AS SINGLE

''' @brief Gets the amount of queued unplayed audio time remaining in the sound pipe.
''' @param ctx Synthesizer context.
''' @return Remaining buffered audio duration in seconds.
DECLARE FUNCTION SoftSynth_GetBufferedSoundTime (ctx AS SoftSynth) AS DOUBLE

''' @brief Ensures the stereo buffer fits this tick and refreshes its memory view on resize.
''' @param ctx Synthesizer context.
''' @param frames Number of stereo frames required in the buffer.
DECLARE SUB SoftSynth_ResizeBuffer (ctx AS SoftSynth, frames AS _UNSIGNED LONG)

''' @brief Mixes all active voices into the internal buffer without pushing to the sound pipe.
''' @param ctx Synthesizer context.
''' @param frames Number of sample frames to render.
DECLARE SUB SoftSynth_Render (ctx AS SoftSynth, frames AS _UNSIGNED LONG)

''' @brief Feeds the rendered samples in the internal buffer to the QB64 sound pipe.
''' @param ctx Synthesizer context.
DECLARE SUB SoftSynth_PushAudio (ctx AS SoftSynth)
