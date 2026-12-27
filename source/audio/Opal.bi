'-----------------------------------------------------------------------------------------------------------------------
' Opal OPL2/OPL3 FM Synthesizer Emulator
' Copyright (c) 2026 Samuel Gomes
'
' Ported from Opal C11 implementation by RealBitdancer:
' https://github.com/RealBitdancer/opal
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST OPAL_OPL3_SAMPLE_RATE& = 49716&
CONST OPAL_CHANNEL_COUNT& = 18&
CONST OPAL_OPERATOR_COUNT& = 36&
CONST OPAL_DEFAULT_GAIN! = 1.15! ' OPL mixer gain factor to align emulated FM volume with PCM sample volume

' Chip types
CONST OPAL_CHIP_TYPE_OPL2& = 0&
CONST OPAL_CHIP_TYPE_OPL3& = 1&
CONST OPAL_WRITEBUF_SIZE& = 4096&
CONST OPAL_WRITEBUF_DELAY& = 2&

' Sentinel values
CONST OPAL_OP_NONE~%% = 255~%%
CONST OPAL_MOD_OWN_FB~%% = 254~%%
CONST OPAL_CH_NONE~%% = 255~%%

' Envelope stages
CONST OPAL_ENVELOPE_STAGE_OFF& = -1&
CONST OPAL_ENVELOPE_STAGE_ATTACK& = 0&
CONST OPAL_ENVELOPE_STAGE_DECAY& = 1&
CONST OPAL_ENVELOPE_STAGE_SUSTAIN& = 2&
CONST OPAL_ENVELOPE_STAGE_RELEASE& = 3&

' Channel types
CONST OPAL_CHANNEL_TYPE_2OP& = 0&
CONST OPAL_CHANNEL_TYPE_4OP& = 1&
CONST OPAL_CHANNEL_TYPE_4OP2& = 2&
CONST OPAL_CHANNEL_TYPE_DRUM& = 3&

TYPE __OpalOperator
    envelopeStage AS LONG
    egOut AS _UNSIGNED INTEGER
    keyState AS _UNSIGNED _BYTE
    modSource AS _UNSIGNED _BYTE
    outputSample AS INTEGER
    prevOut AS INTEGER
    phase AS _UNSIGNED LONG
    envelope AS _UNSIGNED INTEGER
    tremolo AS _UNSIGNED _BYTE
    vibrato AS _UNSIGNED _BYTE
    sustainHold AS _UNSIGNED _BYTE
    keyScaleRate AS _UNSIGNED _BYTE
    multiple AS _UNSIGNED _BYTE
    keyScaleLevel AS _UNSIGNED _BYTE
    totalLevel AS _UNSIGNED _BYTE
    attackRate AS _UNSIGNED _BYTE
    decayRate AS _UNSIGNED _BYTE
    sustainLevel AS _UNSIGNED _BYTE
    releaseRate AS _UNSIGNED _BYTE
    waveform AS _UNSIGNED _BYTE
    pitchChannel AS _UNSIGNED _BYTE
    baseAttenuation AS _UNSIGNED INTEGER
    sustainBand AS _UNSIGNED _BYTE
    effectiveWaveform AS _UNSIGNED _BYTE
END TYPE

TYPE __OpalChannel
    opSlot(0 TO 3) AS _UNSIGNED _BYTE
    pairIndex AS _UNSIGNED _BYTE
    outSource(0 TO 3) AS _UNSIGNED _BYTE
    chanType AS LONG
    leftPan AS _UNSIGNED INTEGER
    rightPan AS _UNSIGNED INTEGER
    fNumber AS _UNSIGNED INTEGER
    block AS _UNSIGNED _BYTE
    latchedKeyScaleNumber AS _UNSIGNED _BYTE
    feedback AS _UNSIGNED _BYTE
    connection AS _UNSIGNED _BYTE
    outputEnable AS _UNSIGNED _BYTE
    algorithm AS _UNSIGNED _BYTE
END TYPE

TYPE __OpalQueuedWrite
    due AS _UNSIGNED _INTEGER64
    regNum AS _UNSIGNED INTEGER
    value AS _UNSIGNED _BYTE
END TYPE

TYPE Opal
    chipType AS LONG
    sampleRate AS LONG
    sampleAccum AS LONG
    lastOutput(0 TO 1) AS INTEGER
    currOutput(0 TO 1) AS INTEGER
    chan(0 TO 17) AS __OpalChannel
    op(0 TO 35) AS __OpalOperator
    timerReload(0 TO 1) AS _UNSIGNED _BYTE
    timerControl AS _UNSIGNED _BYTE
    timerCount(0 TO 1) AS _UNSIGNED INTEGER
    status AS _UNSIGNED _BYTE
    newMode AS _UNSIGNED _BYTE
    bank1Used AS _BYTE ' Bank 1 can keep sounding after a switch to OPL2 mode
    pairEnable AS _UNSIGNED _BYTE
    rhythmMode AS _UNSIGNED _BYTE
    noteSelect AS _UNSIGNED _BYTE
    tremoloDepth AS _UNSIGNED _BYTE
    vibratoDepth AS _UNSIGNED _BYTE
    waveSelectEnable AS _UNSIGNED _BYTE
    compositeSine AS _UNSIGNED _BYTE
    tremoloPosition AS _UNSIGNED _BYTE
    tremoloLevel AS _UNSIGNED _BYTE
    tremoloDirty AS _BYTE
    sampleCounter AS _UNSIGNED INTEGER
    hiHatPhase AS _UNSIGNED INTEGER
    cymbalPhase AS _UNSIGNED INTEGER
    noise AS _UNSIGNED LONG
    pendingRight AS LONG
    chipSamples AS _UNSIGNED _INTEGER64
    lastDue AS _UNSIGNED _INTEGER64
    queueHead AS _UNSIGNED INTEGER
    queueCount AS _UNSIGNED INTEGER
    queue(0 TO 4095) AS __OpalQueuedWrite
END TYPE

''' @brief Renders and mixes synthesized OPL audio frames into a float buffer.
''' @param opl Opal emulator instance.
''' @param buffer Single-precision interleaved stereo output buffer.
''' @param frames Number of stereo frames to mix.
''' @param volume Master gain multiplier (0.0 to 1.0).
DECLARE SUB Opal_MixSamples (opl AS Opal, buffer() AS SINGLE, frames AS _UNSIGNED LONG, volume AS SINGLE)

''' @brief Resamples the chip output, replacing the buffer for FM-only playback or mixing with PCM.
''' @param opl Opal emulator instance.
''' @param buffer Single-precision interleaved stereo output buffer.
''' @param frames Number of stereo frames to render.
''' @param volume Master gain multiplier (0.0 to 1.0).
''' @param overwrite _TRUE to overwrite buffer entries directly, _FALSE to accumulate into buffer.
DECLARE SUB Opal_RenderSamples (opl AS Opal, buffer() AS SINGLE, frames AS _UNSIGNED LONG, volume AS SINGLE, overwrite AS _BYTE)

''' @brief Writes directly to an OPL register.
''' @param opl Opal emulator instance.
''' @param regNum 9-bit register address (&H000-&H1FF).
''' @param valByte 8-bit data value to write.
DECLARE SUB Opal_Write (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)

''' @brief Sets the output sample rate and resets the resampler accumulator.
''' @param opl Opal emulator instance.
''' @param sampleRate Output audio sampling rate in Hz.
DECLARE SUB Opal_SetSampleRate (opl AS Opal, sampleRate AS LONG)

''' @brief Reads the current OPL timer status register.
''' @param opl Opal emulator instance.
''' @return 8-bit status flags.
DECLARE FUNCTION Opal_ReadStatus (opl AS Opal) AS _UNSIGNED _BYTE

''' @brief Sets stereo balance for an OPL channel.
''' @param opl Opal emulator instance.
''' @param channel Channel index (0-17 or &H100+offset for secondary bank).
''' @param pan Panning value from 0 (full left) to 64 (center) to 127 (full right).
DECLARE SUB Opal_SetPan (opl AS Opal, channel AS _UNSIGNED INTEGER, pan AS _UNSIGNED _BYTE)

''' @brief Initializes an Opal OPL3 emulator instance and ensures lookup tables are populated.
''' @param opl Opal emulator instance.
''' @param sampleRate Output audio sampling rate in Hz.
DECLARE SUB Opal_Initialize (opl AS Opal, sampleRate AS LONG)

''' @brief Gets the current chip mode (OPAL_CHIP_TYPE_OPL2 or OPAL_CHIP_TYPE_OPL3).
''' @param opl Opal emulator instance.
''' @return OPAL_CHIP_TYPE_OPL2 if in OPL2 mode, OPAL_CHIP_TYPE_OPL3 if in OPL3 mode.
DECLARE FUNCTION Opal_GetChipType (opl AS Opal) AS LONG

''' @brief Configures the emulator chip mode.
''' @param opl Opal emulator instance.
''' @param chipType OPAL_CHIP_TYPE_OPL2 or OPAL_CHIP_TYPE_OPL3.
DECLARE SUB Opal_SetChipType (opl AS Opal, chipType AS LONG)

''' @brief Returns whether the emulator is actively running in OPL3 mode (newMode <> 0).
''' @param opl Opal emulator instance.
''' @return _TRUE if running in OPL3 mode, _FALSE if running in OPL2 compatibility mode.
DECLARE FUNCTION Opal_IsOPL3 (opl AS Opal) AS _BYTE

''' @brief Applies all pending queued register writes immediately.
''' @param opl Opal emulator instance.
DECLARE SUB Opal_FlushWriteBuffer (opl AS Opal)

''' @brief Queues a register write with timing delay to simulate bus access delay.
''' @param opl Opal emulator instance.
''' @param regNum 9-bit register address (&H000-&H1FF).
''' @param valByte 8-bit data value to write.
DECLARE SUB Opal_WriteBuffered (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)
