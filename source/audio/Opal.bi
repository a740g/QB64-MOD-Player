'-----------------------------------------------------------------------------------------------------------------------
' Opal OPL2/OPL3 FM Synthesizer Emulator
' Copyright (c) 2026 Samuel Gomes
'
' Ported from Opal C11 implementation by RealBitdancer:
' https://github.com/RealBitdancer/opal
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST OPAL_OPL3_SAMPLE_RATE = 49716
CONST OPAL_CHANNEL_COUNT = 18
CONST OPAL_OPERATOR_COUNT = 36
CONST OPAL_DEFAULT_GAIN! = 1.15! ' OPL mixer gain factor to align emulated FM volume with PCM sample volume

' Chip types
CONST OPAL_CHIP_TYPE_OPL2 = 0
CONST OPAL_CHIP_TYPE_OPL3 = 1

CONST OPAL_WRITEBUF_SIZE = 4096
CONST OPAL_WRITEBUF_DELAY = 2

' Sentinel values
CONST OPAL_OP_NONE~%% = 255~%%
CONST OPAL_MOD_OWN_FB~%% = 254~%%
CONST OPAL_CH_NONE~%% = 255~%%

' Envelope stages
CONST OPAL_ENVELOPE_STAGE_OFF = -1
CONST OPAL_ENVELOPE_STAGE_ATTACK = 0
CONST OPAL_ENVELOPE_STAGE_DECAY = 1
CONST OPAL_ENVELOPE_STAGE_SUSTAIN = 2
CONST OPAL_ENVELOPE_STAGE_RELEASE = 3

' Channel types
CONST OPAL_CHANNEL_TYPE_2OP = 0
CONST OPAL_CHANNEL_TYPE_4OP = 1
CONST OPAL_CHANNEL_TYPE_4OP2 = 2
CONST OPAL_CHANNEL_TYPE_DRUM = 3

' Internal constants
CONST __OPAL_CHANNELS_PER_BANK = 9
CONST __OPAL_OPERATORS_PER_BANK = 18
CONST __OPAL_PAIRS_PER_BANK = 3
CONST __OPAL_VOICE_STRIDE = 3
CONST __OPAL_LEFT_SUM_SLOT = 14
CONST __OPAL_RIGHT_SUM_SLOT = 32
CONST __OPAL_BASS_DRUM_CHANNEL = 6
CONST __OPAL_RHYTHM_FIRST_SLOT = 12
CONST __OPAL_HI_HAT_SLOT = 13
CONST __OPAL_SNARE_SLOT = 16
CONST __OPAL_CYMBAL_SLOT = 17
CONST __OPAL_HI_HAT_PHASE_NOISY = &HD0~%
CONST __OPAL_HI_HAT_PHASE_QUIET = &H34~%
CONST __OPAL_CYMBAL_PHASE = &H80~%
CONST __OPAL_NEW_REGISTER = &H105~%
CONST __OPAL_FOUR_OP_REGISTER = &H104~%
CONST __OPAL_RHYTHM_REGISTER = &HBD~%
CONST __OPAL_PAIR_ENABLE_MASK = &H3F~%
CONST __OPAL_OUTPUT_BOTH_SIDES = 3
CONST __OPAL_WAVEFORM_MASK_NEW = 7
CONST __OPAL_WAVEFORM_MASK_OPL2 = 3
CONST __OPAL_ENVELOPE_SILENT = 511
CONST __OPAL_ENVELOPE_OFF_ZONE = 504
CONST __OPAL_ENVELOPE_PERIOD = 68719476735~&&
CONST __OPAL_RATE_FAST = 48
CONST __OPAL_RATE_INSTANT = 60
CONST __OPAL_TREMOLO_STEPS = 210
CONST __OPAL_TREMOLO_PEAK = 105
CONST __OPAL_AUDIBLE_LEVEL_LIMIT = 3072
CONST __OPAL_EXPONENT_IMPLICIT_ONE = 1024
CONST __OPAL_FULL_GAIN = 256

' Algorithm indices
CONST __OPAL_ALGORITHM_FM = 0
CONST __OPAL_ALGORITHM_ADDITIVE = 1
CONST __OPAL_ALGORITHM_CHAIN = 2
CONST __OPAL_ALGORITHM_TWO_PAIRS = 3
CONST __OPAL_ALGORITHM_SOLO_CHAIN = 4
CONST __OPAL_ALGORITHM_SOLO_PAIR = 5
CONST __OPAL_ALGORITHM_KICK_FM = 6
CONST __OPAL_ALGORITHM_KICK_DIRECT = 7
CONST __OPAL_ALGORITHM_PERCUSSION = 8
CONST __OPAL_ALGORITHM_COUNT = 9

TYPE __OpalOperator
    envelopeStage AS LONG
    egOut AS _UNSIGNED INTEGER
    key AS _UNSIGNED _BYTE
    modSource AS _UNSIGNED _BYTE
    out AS INTEGER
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

TYPE __OpalAlgorithm
    operatorCount AS _UNSIGNED _BYTE
    chainMask AS _UNSIGNED _BYTE
    carrierMask AS _UNSIGNED _BYTE
    gain AS _UNSIGNED _BYTE
    selfFeedback AS _BYTE
END TYPE

TYPE __OpalVibratoStep
    halves AS _UNSIGNED _BYTE
    negative AS _BYTE
END TYPE

TYPE Opal
    chipType AS LONG
    sampleRate AS LONG
    sampleAccum AS LONG
    lastOutput(0 TO 1) AS INTEGER
    currOutput(0 TO 1) AS INTEGER
    chan(0 TO 17) AS __OpalChannel
    op(0 TO 35) AS __OpalOperator
    timer(0 TO 1) AS _UNSIGNED _BYTE
    timerControl AS _UNSIGNED _BYTE
    timerCount(0 TO 1) AS _UNSIGNED INTEGER
    status AS _UNSIGNED _BYTE
    newMode AS _UNSIGNED _BYTE
    pairEnable AS _UNSIGNED _BYTE
    rhythmMode AS _UNSIGNED _BYTE
    noteSelect AS _UNSIGNED _BYTE
    tremoloDepth AS _UNSIGNED _BYTE
    vibratoDepth AS _UNSIGNED _BYTE
    waveSelectEnable AS _UNSIGNED _BYTE
    compositeSine AS _UNSIGNED _BYTE
    tremoloPosition AS _UNSIGNED _BYTE
    tremoloLevel AS _UNSIGNED _BYTE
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

' Module-level lookup tables (shared across instances)
DIM __Opal_LogSinTable(0 TO 255) AS _UNSIGNED INTEGER
DIM __Opal_ExponentRom(0 TO 255) AS _UNSIGNED INTEGER
DIM __Opal_MulTimes2(0 TO 15) AS _UNSIGNED INTEGER
DIM __Opal_OperatorOwner(0 TO 35) AS _UNSIGNED _BYTE
DIM __Opal_RhythmKeyBit(0 TO 5) AS _UNSIGNED _BYTE
DIM __Opal_VibratoSteps(0 TO 7) AS __OpalVibratoStep
DIM __Opal_Algorithms(0 TO 8) AS __OpalAlgorithm
DIM __Opal_KslRom(0 TO 15) AS _UNSIGNED _BYTE
DIM __Opal_TablesInitialized AS _BYTE

''' @brief Initializes internal lookup tables (log-sine, exponent ROM, multipliers, algorithms).
SUB __Opal_InitTables
    SHARED __Opal_TablesInitialized AS _BYTE
    SHARED __Opal_Algorithms() AS __OpalAlgorithm
    SHARED __Opal_ExponentRom() AS _UNSIGNED INTEGER
    SHARED __Opal_KslRom() AS _UNSIGNED _BYTE
    SHARED __Opal_LogSinTable() AS _UNSIGNED INTEGER
    SHARED __Opal_MulTimes2() AS _UNSIGNED INTEGER
    SHARED __Opal_OperatorOwner() AS _UNSIGNED _BYTE
    SHARED __Opal_RhythmKeyBit() AS _UNSIGNED _BYTE
    SHARED __Opal_VibratoSteps() AS __OpalVibratoStep

    IF __Opal_TablesInitialized THEN EXIT SUB

    DIM i AS LONG

    RESTORE __Opal_LogSinData
    FOR i = 0 TO 255
        READ __Opal_LogSinTable(i)
    NEXT i

    RESTORE __Opal_ExponentData
    FOR i = 0 TO 255
        READ __Opal_ExponentRom(i)
    NEXT i

    RESTORE __Opal_MulData
    FOR i = 0 TO 15
        READ __Opal_MulTimes2(i)
    NEXT i

    RESTORE __Opal_OwnerData
    FOR i = 0 TO 35
        READ __Opal_OperatorOwner(i)
    NEXT i

    RESTORE __Opal_RhythmKeyData
    FOR i = 0 TO 5
        READ __Opal_RhythmKeyBit(i)
    NEXT i

    RESTORE __Opal_VibratoData
    FOR i = 0 TO 7
        READ __Opal_VibratoSteps(i).halves
        READ __Opal_VibratoSteps(i).negative
    NEXT i

    RESTORE __Opal_AlgorithmData
    FOR i = 0 TO 8
        READ __Opal_Algorithms(i).operatorCount
        READ __Opal_Algorithms(i).chainMask
        READ __Opal_Algorithms(i).carrierMask
        READ __Opal_Algorithms(i).gain
        READ __Opal_Algorithms(i).selfFeedback
    NEXT i

    RESTORE __Opal_KslData
    FOR i = 0 TO 15
        READ __Opal_KslRom(i)
    NEXT i

    __Opal_TablesInitialized = _TRUE

    __Opal_LogSinData:
    DATA 2137,1731,1543,1419,1326,1252,1190,1137,1091,1050,1013,979,949,920,894,869
    DATA 846,825,804,785,767,749,732,717,701,687,672,659,646,633,621,609
    DATA 598,587,576,566,556,546,536,527,518,509,501,492,484,476,468,461
    DATA 453,446,439,432,425,418,411,405,399,392,386,380,375,369,363,358
    DATA 352,347,341,336,331,326,321,316,311,307,302,297,293,289,284,280
    DATA 276,271,267,263,259,255,251,248,244,240,236,233,229,226,222,219
    DATA 215,212,209,205,202,199,196,193,190,187,184,181,178,175,172,169
    DATA 167,164,161,159,156,153,151,148,146,143,141,138,136,134,131,129
    DATA 127,125,122,120,118,116,114,112,110,108,106,104,102,100,98,96
    DATA 94,92,91,89,87,85,83,82,80,78,77,75,74,72,70,69
    DATA 67,66,64,63,62,60,59,57,56,55,53,52,51,49,48,47
    DATA 46,45,43,42,41,40,39,38,37,36,35,34,33,32,31,30
    DATA 29,28,27,26,25,24,23,23,22,21,20,20,19,18,17,17
    DATA 16,15,15,14,13,13,12,12,11,10,10,9,9,8,8,7
    DATA 7,7,6,6,5,5,5,4,4,4,3,3,3,2,2,2
    DATA 2,1,1,1,1,1,1,1,0,0,0,0,0,0,0,0

    __Opal_ExponentData:
    DATA 0,3,6,8,11,14,17,20,22,25,28,31,34,37,40,42
    DATA 45,48,51,54,57,60,63,66,69,72,75,78,81,84,87,90
    DATA 93,96,99,102,105,108,111,114,117,120,123,126,130,133,136,139
    DATA 142,145,148,152,155,158,161,164,168,171,174,177,181,184,187,190
    DATA 194,197,200,204,207,210,214,217,220,224,227,231,234,237,241,244
    DATA 248,251,255,258,262,265,268,272,276,279,283,286,290,293,297,300
    DATA 304,308,311,315,318,322,326,329,333,337,340,344,348,352,355,359
    DATA 363,367,370,374,378,382,385,389,393,397,401,405,409,412,416,420
    DATA 424,428,432,436,440,444,448,452,456,460,464,468,472,476,480,484
    DATA 488,492,496,501,505,509,513,517,521,526,530,534,538,542,547,551
    DATA 555,560,564,568,572,577,581,585,590,594,599,603,607,612,616,621
    DATA 625,630,634,639,643,648,652,657,661,666,670,675,680,684,689,693
    DATA 698,703,708,712,717,722,726,731,736,741,745,750,755,760,765,770
    DATA 774,779,784,789,794,799,804,809,814,819,824,829,834,839,844,849
    DATA 854,859,864,869,874,880,885,890,895,900,906,911,916,921,927,932
    DATA 937,942,948,953,959,964,969,975,980,986,991,996,1002,1007,1013,1018

    __Opal_MulData:
    DATA 1,2,4,6,8,10,12,14,16,18,20,20,24,24,30,30

    __Opal_OwnerData:
    DATA 0,1,2,0,1,2,3,4,5,3,4,5,6,7,8,6,7,8
    DATA 9,10,11,9,10,11,12,13,14,12,13,14,15,16,17,15,16,17

    __Opal_RhythmKeyData:
    DATA 4,0,2,4,3,1

    __Opal_VibratoData:
    DATA 0,0,1,0,2,0,1,0,0,0,1,-1,2,-1,1,-1

    __Opal_AlgorithmData:
    DATA 2,2,2,1,-1
    DATA 2,0,3,1,-1
    DATA 4,14,8,1,-1
    DATA 4,10,10,1,-1
    DATA 4,12,9,1,-1
    DATA 4,4,13,1,-1
    DATA 2,2,2,2,-1
    DATA 2,0,2,2,-1
    DATA 2,0,3,2,0

    __Opal_KslData:
    DATA 0,32,40,45,48,51,53,55,56,58,59,60,61,62,63,64
END SUB

''' @brief Advances one OPL hardware timer counter and updates IRQ/status flags on overflow.
''' @param opl Opal emulator instance.
''' @param t Timer index (0 or 1).
SUB __Opal_TickTimer (opl AS Opal, t AS LONG)
    IF (opl.timerControl AND _SHL(1, t)) = 0 THEN EXIT SUB
    opl.timerCount(t) = opl.timerCount(t) + 1
    IF opl.timerCount(t) > &HFF THEN
        DIM flag AS _UNSIGNED _BYTE
        flag = _SHR(&H40, t)
        opl.timerCount(t) = opl.timer(t)
        IF (opl.timerControl AND flag) = 0 THEN
            opl.status = opl.status OR (flag OR &H80~%%)
        END IF
    END IF
END SUB

''' @brief Returns non-zero if a channel is the second half of a 4-op channel pair.
''' @param ch Global OPL3 channel index (0-17).
''' @return -1 if tail channel, 0 otherwise.
FUNCTION __Opal_ChannelIsPairTail (ch AS _UNSIGNED LONG) AS INTEGER
    __Opal_ChannelIsPairTail = (((ch MOD __OPAL_CHANNELS_PER_BANK) \ __OPAL_PAIRS_PER_BANK) = 1)
END FUNCTION

''' @brief Returns the register &H104 pairing bit index for an OPL3 channel.
''' @param ch Global OPL3 channel index (0-17).
''' @return Bit index (0-5) shared by the lead and tail channel of a pair.
FUNCTION __Opal_ChannelPairBit (ch AS _UNSIGNED LONG) AS _UNSIGNED LONG
    ' Each bank has three pair bits. The lead and tail of a pair share a bit.
    __Opal_ChannelPairBit = (ch \ __OPAL_CHANNELS_PER_BANK) * __OPAL_PAIRS_PER_BANK + (ch MOD __OPAL_PAIRS_PER_BANK)
END FUNCTION

''' @brief Checks whether an OPL3 channel is currently paired in 4-op mode.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Non-zero if paired, 0 otherwise.
FUNCTION __Opal_ChannelIsPaired (opl AS Opal, ch AS _UNSIGNED LONG) AS INTEGER
    IF (ch MOD __OPAL_CHANNELS_PER_BANK) >= 2 * __OPAL_PAIRS_PER_BANK THEN EXIT FUNCTION
    __Opal_ChannelIsPaired = ((_SHR(opl.pairEnable, __Opal_ChannelPairBit(ch)) AND 1) <> 0)
END FUNCTION

''' @brief Checks whether a channel borrows its F-number/block pitch from a paired lead channel.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Non-zero if pitch is borrowed, 0 otherwise.
FUNCTION __Opal_ChannelBorrowsPitch (opl AS Opal, ch AS _UNSIGNED LONG) AS INTEGER
    __Opal_ChannelBorrowsPitch = (__Opal_ChannelIsPairTail(ch) _ANDALSO __Opal_ChannelIsPaired(opl, ch))
END FUNCTION

''' @brief Checks whether a channel is currently assigned to OPL rhythm/percussion mode.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Non-zero if in rhythm mode, 0 otherwise.
FUNCTION __Opal_ChannelIsRhythm (opl AS Opal, ch AS _UNSIGNED LONG) AS INTEGER
    __Opal_ChannelIsRhythm = (opl.rhythmMode <> 0 _ANDALSO ch >= __OPAL_BASS_DRUM_CHANNEL _ANDALSO ch < __OPAL_CHANNELS_PER_BANK)
END FUNCTION

''' @brief Selects the effective synthesis algorithm index for a channel.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Internal algorithm index (__OPAL_ALGORITHM_*).
FUNCTION __Opal_ChannelPickAlgorithm (opl AS Opal, ch AS _UNSIGNED LONG) AS _UNSIGNED LONG
    IF __Opal_ChannelIsRhythm(opl, ch) THEN
        IF ch <> __OPAL_BASS_DRUM_CHANNEL THEN
            __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_PERCUSSION
            EXIT FUNCTION
        END IF
        IF opl.chan(ch).connection <> 0 THEN
            __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_KICK_DIRECT
        ELSE
            __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_KICK_FM
        END IF
        EXIT FUNCTION
    END IF
    IF __Opal_ChannelIsPaired(opl, ch) THEN
        DIM leadConn AS _UNSIGNED LONG, tailConn AS _UNSIGNED LONG
        IF __Opal_ChannelIsPairTail(ch) THEN
            leadConn = opl.chan(opl.chan(ch).pairIndex).connection
            tailConn = opl.chan(ch).connection
        ELSE
            leadConn = opl.chan(ch).connection
            tailConn = opl.chan(opl.chan(ch).pairIndex).connection
        END IF
        __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_CHAIN + 2 * leadConn + tailConn
        EXIT FUNCTION
    END IF
    IF opl.chan(ch).connection <> 0 THEN
        __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_ADDITIVE
    ELSE
        __Opal_ChannelPickAlgorithm = __OPAL_ALGORITHM_FM
    END IF
END FUNCTION

''' @brief Checks whether a channel's active algorithm spans a 4-operator pair.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Non-zero if the algorithm uses 4 operators, 0 otherwise.
FUNCTION __Opal_ChannelSpansPair (opl AS Opal, ch AS _UNSIGNED LONG) AS INTEGER
    SHARED __Opal_Algorithms() AS __OpalAlgorithm
    __Opal_ChannelSpansPair = (__Opal_Algorithms(opl.chan(ch).algorithm).operatorCount = 4)
END FUNCTION

''' @brief Checks whether a channel emits the combined output for its voice.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Non-zero if the channel carries the voice output, 0 otherwise.
FUNCTION __Opal_ChannelCarriesVoice (opl AS Opal, ch AS _UNSIGNED LONG) AS INTEGER
    IF NOT __Opal_ChannelSpansPair(opl, ch) THEN
        __Opal_ChannelCarriesVoice = -1
    ELSE
        __Opal_ChannelCarriesVoice = __Opal_ChannelIsPairTail(ch)
    END IF
END FUNCTION

''' @brief Returns the first operator slot index for a channel's voice.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Base operator slot index (0-35).
FUNCTION __Opal_ChannelVoiceBase (opl AS Opal, ch AS _UNSIGNED LONG) AS _UNSIGNED LONG
    IF __Opal_ChannelSpansPair(opl, ch) _ANDALSO __Opal_ChannelIsPairTail(ch) THEN
        __Opal_ChannelVoiceBase = opl.chan(opl.chan(ch).pairIndex).opSlot(0)
    ELSE
        __Opal_ChannelVoiceBase = opl.chan(ch).opSlot(0)
    END IF
END FUNCTION

''' @brief Returns an operator slot's position (0-3) within its owning 2-op or 4-op voice.
''' @param opl Opal emulator instance.
''' @param slot Operator slot index (0-35).
''' @return Voice-local operator position (0-3).
FUNCTION __Opal_OperatorVoicePosition (opl AS Opal, slot AS _UNSIGNED LONG) AS _UNSIGNED LONG
    SHARED __Opal_OperatorOwner() AS _UNSIGNED _BYTE
    DIM ch AS _UNSIGNED LONG
    ch = __Opal_OperatorOwner(slot)
    DIM position AS _UNSIGNED LONG
    IF slot = opl.chan(ch).opSlot(0) THEN
        position = 0
    ELSE
        position = 1
    END IF
    IF __Opal_ChannelSpansPair(opl, ch) _ANDALSO __Opal_ChannelIsPairTail(ch) THEN
        position = position + 2
    END IF
    __Opal_OperatorVoicePosition = position
END FUNCTION

''' @brief Returns the public channel type classification (2-op, 4-op lead/tail, or drum).
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @return Channel type constant (OPAL_CHANNEL_TYPE_*).
FUNCTION __Opal_ChannelRoleView (opl AS Opal, ch AS _UNSIGNED LONG) AS LONG
    IF __Opal_ChannelIsRhythm(opl, ch) THEN
        __Opal_ChannelRoleView = OPAL_CHANNEL_TYPE_DRUM
    ELSEIF NOT __Opal_ChannelIsPaired(opl, ch) THEN
        __Opal_ChannelRoleView = OPAL_CHANNEL_TYPE_2OP
    ELSEIF __Opal_ChannelIsPairTail(ch) THEN
        __Opal_ChannelRoleView = OPAL_CHANNEL_TYPE_4OP2
    ELSE
        __Opal_ChannelRoleView = OPAL_CHANNEL_TYPE_4OP
    END IF
END FUNCTION

''' @brief Publishes operator modulation sources and channel carrier output slots from active algorithms.
''' @param opl Opal emulator instance.
SUB __Opal_PublishRouting (opl AS Opal)
    SHARED __Opal_Algorithms() AS __OpalAlgorithm
    SHARED __Opal_OperatorOwner() AS _UNSIGNED _BYTE
    DIM slot AS _UNSIGNED LONG
    FOR slot = 0 TO OPAL_OPERATOR_COUNT - 1
        DIM chOwner AS _UNSIGNED LONG
        chOwner = __Opal_OperatorOwner(slot)
        DIM algoIdx AS _UNSIGNED LONG
        algoIdx = opl.chan(chOwner).algorithm
        DIM position AS _UNSIGNED LONG
        position = __Opal_OperatorVoicePosition(opl, slot)
        DIM source AS _UNSIGNED _BYTE
        source = OPAL_OP_NONE
        IF position = 0 _ANDALSO __Opal_Algorithms(algoIdx).selfFeedback <> 0 THEN
            source = OPAL_MOD_OWN_FB
        ELSEIF (_SHR(__Opal_Algorithms(algoIdx).chainMask, position) AND 1) <> 0 THEN
            source = slot - __OPAL_VOICE_STRIDE
        END IF
        opl.op(slot).modSource = source
    NEXT slot

    DIM ch AS _UNSIGNED LONG
    FOR ch = 0 TO OPAL_CHANNEL_COUNT - 1
        opl.chan(ch).chanType = __Opal_ChannelRoleView(opl, ch)
        DIM k AS LONG
        FOR k = 0 TO 3
            opl.chan(ch).outSource(k) = OPAL_OP_NONE
        NEXT k

        IF __Opal_ChannelCarriesVoice(opl, ch) THEN
            DIM baseVal AS _UNSIGNED LONG
            baseVal = __Opal_ChannelVoiceBase(opl, ch)
            DIM algoIdxCh AS _UNSIGNED LONG
            algoIdxCh = opl.chan(ch).algorithm
            DIM entry AS LONG
            entry = 0
            DIM posIdx AS _UNSIGNED LONG
            FOR posIdx = 0 TO __Opal_Algorithms(algoIdxCh).operatorCount - 1
                IF (_SHR(__Opal_Algorithms(algoIdxCh).carrierMask, posIdx) AND 1) <> 0 THEN
                    DIM cpy AS LONG
                    FOR cpy = 0 TO __Opal_Algorithms(algoIdxCh).gain - 1
                        IF entry <= 3 THEN
                            opl.chan(ch).outSource(entry) = baseVal + __OPAL_VOICE_STRIDE * posIdx
                            entry = entry + 1
                        END IF
                    NEXT cpy
                END IF
            NEXT posIdx
        END IF
    NEXT ch
END SUB

''' @brief Recomputes channel algorithms and refreshes operator/output routing tables.
''' @param opl Opal emulator instance.
SUB __Opal_RefreshRouting (opl AS Opal)
    DIM ch AS _UNSIGNED LONG
    FOR ch = 0 TO OPAL_CHANNEL_COUNT - 1
        opl.chan(ch).algorithm = __Opal_ChannelPickAlgorithm(opl, ch)
    NEXT ch
    __Opal_PublishRouting opl
END SUB

''' @brief Updates the melody key-on bit across a channel's operator slots.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @param slotCount Number of operator slots to update (2 or 4).
''' @param keyState Key state bit (0 = off, 1 = on).
SUB __Opal_ChannelKey (opl AS Opal, ch AS _UNSIGNED LONG, slotCount AS _UNSIGNED LONG, keyState AS _UNSIGNED LONG)
    DIM i AS _UNSIGNED LONG
    FOR i = 0 TO slotCount - 1
        DIM slot AS _UNSIGNED _BYTE
        slot = opl.chan(ch).opSlot(i)
        IF slot <> OPAL_OP_NONE THEN
            DIM prevKey AS _UNSIGNED _BYTE
            prevKey = opl.op(slot).key
            opl.op(slot).key = (prevKey AND 2) OR (keyState AND 1)
            IF (prevKey = 0) XOR (opl.op(slot).key = 0) THEN
                opl.op(slot).envelopeStage = OPAL_ENVELOPE_STAGE_RELEASE
            END IF
        END IF
    NEXT i
END SUB

''' @brief Latches the key-scale number (block + note-select bit) for a channel.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
SUB __Opal_ChannelLatchKeyScale (opl AS Opal, ch AS _UNSIGNED LONG)
    DIM shiftAmount AS LONG
    IF opl.noteSelect <> 0 THEN shiftAmount = 8 ELSE shiftAmount = 9
    DIM noteBit AS _UNSIGNED LONG
    noteBit = _SHR(opl.chan(ch).fNumber, shiftAmount) AND 1
    opl.chan(ch).latchedKeyScaleNumber = 2 * opl.chan(ch).block + noteBit
END SUB

''' @brief Writes a channel's frequency (&HA0) or block/key-on (&HB0) register byte.
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @param high _TRUE for register group &HB0, _FALSE for &HA0.
''' @param valByte 8-bit register value.
SUB __Opal_ChannelWriteFrequency (opl AS Opal, ch AS _UNSIGNED LONG, high AS _BYTE, valByte AS _UNSIGNED _BYTE)
    IF high THEN
        opl.chan(ch).fNumber = (opl.chan(ch).fNumber AND &HFF~%) OR _SHL(valByte AND 3, 8)
        opl.chan(ch).block = _SHR(valByte, 2) AND 7
    ELSE
        opl.chan(ch).fNumber = (opl.chan(ch).fNumber AND &H300~%) OR valByte
    END IF

    IF __Opal_ChannelBorrowsPitch(opl, ch) THEN EXIT SUB

    __Opal_ChannelLatchKeyScale opl, ch
    IF high THEN
        DIM slotCount AS _UNSIGNED LONG
        IF __Opal_ChannelIsPaired(opl, ch) THEN slotCount = 4 ELSE slotCount = 2
        __Opal_ChannelKey opl, ch, slotCount, _SHR(valByte, 5) AND 1
    END IF
END SUB

''' @brief Writes a channel's feedback, connection, and OPL3 stereo output enable bits (&HC0).
''' @param opl Opal emulator instance.
''' @param ch Global OPL3 channel index (0-17).
''' @param valByte 8-bit register value.
SUB __Opal_ChannelWriteConnection (opl AS Opal, ch AS _UNSIGNED LONG, valByte AS _UNSIGNED _BYTE)
    DIM sides AS _UNSIGNED LONG
    IF opl.newMode <> 0 THEN
        sides = _SHR(valByte, 4) AND __OPAL_OUTPUT_BOTH_SIDES
    ELSE
        sides = __OPAL_OUTPUT_BOTH_SIDES
    END IF
    opl.chan(ch).outputEnable = sides
    opl.chan(ch).feedback = _SHR(valByte, 1) AND 7
    opl.chan(ch).connection = valByte AND 1
    __Opal_RefreshRouting opl
END SUB

''' @brief Updates OPL3 4-operator channel pairing bits (&H104) and refreshes routing.
''' @param opl Opal emulator instance.
''' @param valByte 8-bit pairing mask value.
SUB __Opal_WritePairing (opl AS Opal, valByte AS _UNSIGNED _BYTE)
    DIM enabled AS _UNSIGNED LONG
    enabled = valByte AND __OPAL_PAIR_ENABLE_MASK
    DIM released AS _UNSIGNED LONG
    released = opl.pairEnable AND (NOT enabled)

    opl.pairEnable = enabled
    DIM ch AS _UNSIGNED LONG
    FOR ch = 0 TO OPAL_CHANNEL_COUNT - 1
        IF __Opal_ChannelIsPairTail(ch) _ANDALSO ((_SHR(released, __Opal_ChannelPairBit(ch)) AND 1) <> 0) THEN
            __Opal_ChannelLatchKeyScale opl, ch
        END IF
    NEXT ch
    __Opal_RefreshRouting opl
END SUB

''' @brief Writes an operator register byte for groups &H20, &H40, &H60, &H80, or &HE0.
''' @param opl Opal emulator instance.
''' @param slot Operator slot index (0-35).
''' @param group Register group base (&H20, &H40, &H60, &H80, or &HE0).
''' @param valByte 8-bit register value.
SUB __Opal_OperatorWrite (opl AS Opal, slot AS _UNSIGNED LONG, group AS _UNSIGNED LONG, valByte AS _UNSIGNED _BYTE)
    SELECT CASE group
        CASE &H20
            opl.op(slot).tremolo = _SHR(valByte, 7)
            opl.op(slot).vibrato = _SHR(valByte, 6) AND 1
            opl.op(slot).sustainHold = _SHR(valByte, 5) AND 1
            opl.op(slot).keyScaleRate = _SHR(valByte, 4) AND 1
            opl.op(slot).multiple = valByte AND 15
        CASE &H40
            opl.op(slot).keyScaleLevel = _SHR(valByte, 6)
            opl.op(slot).totalLevel = valByte AND 63
        CASE &H60
            opl.op(slot).attackRate = _SHR(valByte, 4)
            opl.op(slot).decayRate = valByte AND 15
        CASE &H80
            opl.op(slot).sustainLevel = _SHR(valByte, 4)
            opl.op(slot).releaseRate = valByte AND 15
        CASE ELSE
            DIM mask AS _UNSIGNED _BYTE
            IF opl.newMode <> 0 THEN mask = __OPAL_WAVEFORM_MASK_NEW ELSE mask = __OPAL_WAVEFORM_MASK_OPL2
            opl.op(slot).waveform = valByte AND mask
    END SELECT
END SUB

''' @brief Updates OPL tremolo/vibrato depth, rhythm mode, and drum key-on bits (&HBD).
''' @param opl Opal emulator instance.
''' @param valByte 8-bit register value.
SUB __Opal_WriteRhythm (opl AS Opal, valByte AS _UNSIGNED _BYTE)
    SHARED __Opal_RhythmKeyBit() AS _UNSIGNED _BYTE
    opl.tremoloDepth = _SHR(valByte, 7)
    opl.vibratoDepth = _SHR(valByte, 6) AND 1
    opl.rhythmMode = _SHR(valByte, 5) AND 1

    DIM i AS _UNSIGNED LONG
    FOR i = 0 TO 5
        DIM slot AS _UNSIGNED LONG
        slot = __OPAL_RHYTHM_FIRST_SLOT + i
        DIM keyBit AS _UNSIGNED LONG
        IF opl.rhythmMode <> 0 THEN
            keyBit = _SHR(valByte, __Opal_RhythmKeyBit(i)) AND 1
        ELSE
            keyBit = 0
        END IF
        DIM prevKey AS _UNSIGNED _BYTE
        prevKey = opl.op(slot).key
        opl.op(slot).key = (prevKey AND 1) OR _SHL(keyBit, 1)
        IF (prevKey = 0) XOR (opl.op(slot).key = 0) THEN
            opl.op(slot).envelopeStage = OPAL_ENVELOPE_STAGE_RELEASE
        END IF
    NEXT i
    __Opal_RefreshRouting opl
END SUB

''' @brief Updates OPL timer control and IRQ reset/mask bits (&H04).
''' @param opl Opal emulator instance.
''' @param valByte 8-bit register value.
SUB __Opal_WriteTimerControl (opl AS Opal, valByte AS _UNSIGNED _BYTE)
    IF (valByte AND &H80~%%) <> 0 THEN
        opl.status = 0
        EXIT SUB
    END IF

    DIM started AS _UNSIGNED LONG
    started = valByte AND (NOT opl.timerControl)
    IF (started AND 1) <> 0 THEN
        opl.timerCount(0) = opl.timer(0)
    END IF
    IF (started AND 2) <> 0 THEN
        opl.timerCount(1) = opl.timer(1)
    END IF
    opl.timerControl = valByte
    opl.status = opl.status AND (NOT (valByte AND &H60~%%))
    IF (opl.status AND &H60~%%) = 0 THEN
        opl.status = 0
    END IF
END SUB

''' @brief Handles OPL control register writes in address range &H00-&H1F (and &H104/&H105).
''' @param opl Opal emulator instance.
''' @param reg 9-bit register address.
''' @param valByte 8-bit register value.
SUB __Opal_WriteControl (opl AS Opal, reg AS _UNSIGNED LONG, valByte AS _UNSIGNED _BYTE)
    SELECT CASE reg
        CASE &H001
            opl.waveSelectEnable = _SHR(valByte, 5) AND 1
        CASE &H002
            opl.timer(0) = valByte
        CASE &H003
            opl.timer(1) = valByte
        CASE &H004
            __Opal_WriteTimerControl opl, valByte
        CASE &H008
            opl.noteSelect = _SHR(valByte, 6) AND 1
            opl.compositeSine = _SHR(valByte, 7)
        CASE __OPAL_FOUR_OP_REGISTER
            IF opl.newMode <> 0 THEN
                __Opal_WritePairing opl, valByte
            END IF
        CASE __OPAL_NEW_REGISTER
            opl.newMode = valByte AND 1
            IF opl.newMode <> 0 THEN
                opl.chipType = OPAL_CHIP_TYPE_OPL3
            ELSE
                opl.chipType = OPAL_CHIP_TYPE_OPL2
                opl.pairEnable = 0
            END IF
            __Opal_RefreshRouting opl
    END SELECT
END SUB

''' @brief Writes directly to an OPL register.
''' @param opl Opal emulator instance.
''' @param regNum 9-bit register address (&H000-&H1FF).
''' @param valByte 8-bit data value to write.
SUB Opal_Write (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)
    DIM reg AS _UNSIGNED LONG
    reg = regNum AND &H1FF~%
    IF opl.newMode = 0 _ANDALSO reg <> __OPAL_NEW_REGISTER THEN
        IF reg >= &H100 THEN EXIT SUB
    END IF

    DIM bank AS _UNSIGNED LONG
    bank = _SHR(reg, 8)
    DIM addr AS _UNSIGNED LONG
    addr = reg AND &HFF~%

    IF addr < &H20 THEN
        __Opal_WriteControl opl, reg, valByte
    ELSEIF addr < &HA0 _ORELSE addr >= &HE0 THEN
        DIM row AS _UNSIGNED LONG
        row = _SHR(addr AND &H1F, 3)
        DIM column AS _UNSIGNED LONG
        column = addr AND 7
        IF row < 3 _ANDALSO column < 6 THEN
            DIM slot AS _UNSIGNED LONG
            slot = bank * __OPAL_OPERATORS_PER_BANK + row * 6 + column
            __Opal_OperatorWrite opl, slot, addr AND &HE0, valByte
        END IF
    ELSEIF reg = __OPAL_RHYTHM_REGISTER THEN
        __Opal_WriteRhythm opl, valByte
    ELSEIF addr < &HD0 _ANDALSO (addr AND &H0F) < __OPAL_CHANNELS_PER_BANK THEN
        DIM ch AS _UNSIGNED LONG
        ch = bank * __OPAL_CHANNELS_PER_BANK + (addr AND &H0F)
        DIM group AS _UNSIGNED LONG
        group = addr AND &HF0
        IF group = &HC0 THEN
            __Opal_ChannelWriteConnection opl, ch, valByte
        ELSE
            DIM high AS _BYTE
            high = (group = &HB0)
            __Opal_ChannelWriteFrequency opl, ch, high, valByte
        END IF
    END IF
END SUB

''' @brief Dequeues and applies the next pending write from the buffered write queue.
''' @param opl Opal emulator instance.
SUB __Opal_ApplyQueuedWrite (opl AS Opal)
    DIM regNum AS _UNSIGNED INTEGER
    DIM valByte AS _UNSIGNED _BYTE
    regNum = opl.queue(opl.queueHead).regNum
    valByte = opl.queue(opl.queueHead).value
    opl.queueHead = (opl.queueHead + 1) MOD OPAL_WRITEBUF_SIZE
    opl.queueCount = opl.queueCount - 1
    Opal_Write opl, regNum, valByte
END SUB

''' @brief Computes the combined hi-hat/cymbal phase noise bit for percussion synthesis.
''' @param opl Opal emulator instance.
''' @return 0 or 1 noise bit.
FUNCTION __Opal_CymbalBit (opl AS Opal) AS _UNSIGNED LONG
    DIM hat AS _UNSIGNED LONG
    hat = opl.hiHatPhase
    DIM cymbal AS _UNSIGNED LONG
    cymbal = opl.cymbalPhase
    DIM t1 AS _UNSIGNED LONG, t2 AS _UNSIGNED LONG, t3 AS _UNSIGNED LONG
    t1 = _SHR(hat, 2) XOR _SHR(hat, 7)
    t2 = _SHR(hat, 3) XOR _SHR(cymbal, 5)
    t3 = _SHR(cymbal, 3) XOR _SHR(cymbal, 5)
    __Opal_CymbalBit = (t1 OR t2 OR t3) AND 1
END FUNCTION

''' @brief Advances LFO, timers, and buffered register writes at the end of an OPL chip sample.
''' @param opl Opal emulator instance.
SUB __Opal_CloseSample (opl AS Opal)
    opl.sampleCounter = (opl.sampleCounter + 1) AND &HFFFF~%
    IF (opl.sampleCounter AND 63) = 0 THEN
        opl.tremoloPosition = (opl.tremoloPosition + 1) MOD __OPAL_TREMOLO_STEPS
    END IF
    DIM posIdx AS _UNSIGNED LONG
    posIdx = opl.tremoloPosition
    DIM triangle AS _UNSIGNED LONG
    IF posIdx < __OPAL_TREMOLO_PEAK THEN
        triangle = posIdx
    ELSE
        triangle = __OPAL_TREMOLO_STEPS - posIdx
    END IF
    DIM shiftAmount AS LONG
    IF opl.tremoloDepth <> 0 THEN shiftAmount = 2 ELSE shiftAmount = 4
    opl.tremoloLevel = _SHR(triangle, shiftAmount)

    IF (opl.sampleCounter AND 3) = 0 THEN
        __Opal_TickTimer opl, 0
    END IF
    IF (opl.sampleCounter AND 15) = 0 THEN
        __Opal_TickTimer opl, 1
    END IF

    DO WHILE opl.queueCount > 0 _ANDALSO opl.queue(opl.queueHead).due <= opl.chipSamples
        __Opal_ApplyQueuedWrite opl
    LOOP
    opl.chipSamples = opl.chipSamples + 1
END SUB

''' @brief Synthesizes one stereo OPL2/OPL3 output sample frame into left and right integers.
''' @param opl Opal emulator instance.
''' @param left Output left sample value.
''' @param right Output right sample value.
SUB __Opal_Output (opl AS Opal, left AS INTEGER, right AS INTEGER)
    SHARED __Opal_ExponentRom() AS _UNSIGNED INTEGER
    SHARED __Opal_KslRom() AS _UNSIGNED _BYTE
    SHARED __Opal_LogSinTable() AS _UNSIGNED INTEGER
    SHARED __Opal_MulTimes2() AS _UNSIGNED INTEGER
    SHARED __Opal_OperatorOwner() AS _UNSIGNED _BYTE
    SHARED __Opal_VibratoSteps() AS __OpalVibratoStep
    DIM time_odd AS _BYTE
    DIM time_count AS _UNSIGNED _INTEGER64
    DIM pairs AS _UNSIGNED _INTEGER64
    pairs = _SHR(opl.chipSamples, 1)
    time_odd = (opl.chipSamples AND 1) <> 0
    IF pairs < 2 THEN
        time_count = 0
    ELSE
        time_count = ((pairs - 2) MOD __OPAL_ENVELOPE_PERIOD) + 1
    END IF

    DIM leftSum AS LONG
    DIM rightSum AS LONG

    DIM slot AS LONG
    FOR slot = 0 TO OPAL_OPERATOR_COUNT - 1
        DIM keyActive AS _BYTE: keyActive = (opl.op(slot).key <> 0)
        DIM stage AS LONG: stage = opl.op(slot).envelopeStage
        DIM level AS _UNSIGNED LONG: level = opl.op(slot).envelope

        ' The noise generator runs for every slot, including silent slots.
        DIM noiseBit AS _UNSIGNED LONG: noiseBit = opl.noise AND 1
        DIM feedbackBit AS _UNSIGNED LONG: feedbackBit = (opl.noise XOR _SHR(opl.noise, 14)) AND 1
        opl.noise = _SHR(opl.noise, 1) OR _SHL(feedbackBit, 22)

        ' Snare, hi-hat and cymbal use these two phases even when their operators are silent.
        DIM silentOperator AS _BYTE
        silentOperator = (NOT keyActive) _ANDALSO (stage = OPAL_ENVELOPE_STAGE_RELEASE) _ANDALSO (level >= __OPAL_ENVELOPE_SILENT)
        IF silentOperator _ANDALSO slot <> __OPAL_HI_HAT_SLOT _ANDALSO slot <> __OPAL_CYMBAL_SLOT THEN
            opl.op(slot).out = 0
            opl.op(slot).prevOut = 0
            GOTO __Opal_SkipSlot
        END IF

        DIM chOwner AS LONG: chOwner = __Opal_OperatorOwner(slot)
        DIM pitchCh AS LONG
        IF __Opal_ChannelBorrowsPitch(opl, chOwner) THEN
            pitchCh = opl.chan(chOwner).pairIndex
        ELSE
            pitchCh = chOwner
        END IF

        ' Key scale level inlined
        DIM kslAtten AS LONG
        kslAtten = 4 * CLNG(__Opal_KslRom(_SHR(opl.chan(pitchCh).fNumber, 6))) - 32 * (8 - opl.chan(pitchCh).block)
        IF kslAtten < 0 THEN kslAtten = 0
        DIM kslLevel AS LONG
        SELECT CASE opl.op(slot).keyScaleLevel
            CASE 1: kslLevel = kslAtten \ 2
            CASE 2: kslLevel = kslAtten \ 4
            CASE 3: kslLevel = kslAtten
            CASE ELSE: kslLevel = 0
        END SELECT

        DIM attenuation AS _UNSIGNED LONG
        attenuation = level + 4 * CLNG(opl.op(slot).totalLevel) + kslLevel
        IF opl.op(slot).tremolo <> 0 THEN attenuation = attenuation + opl.tremoloLevel
        opl.op(slot).egOut = attenuation AND &HFFFF~%

        ' Operator envelope inlined
        DIM keyOn AS _BYTE: keyOn = (keyActive _ANDALSO (stage = OPAL_ENVELOPE_STAGE_RELEASE))
        DIM rate AS _UNSIGNED LONG: rate = opl.op(slot).releaseRate

        IF keyOn _ORELSE stage = OPAL_ENVELOPE_STAGE_ATTACK THEN
            rate = opl.op(slot).attackRate
        ELSEIF stage = OPAL_ENVELOPE_STAGE_DECAY THEN
            rate = opl.op(slot).decayRate
        ELSEIF stage = OPAL_ENVELOPE_STAGE_SUSTAIN _ANDALSO opl.op(slot).sustainHold <> 0 THEN
            rate = 0
        END IF

        DIM keyScale AS _UNSIGNED LONG: keyScale = opl.chan(pitchCh).latchedKeyScaleNumber
        DIM rateOffset AS _UNSIGNED LONG
        IF opl.op(slot).keyScaleRate <> 0 THEN rateOffset = keyScale ELSE rateOffset = _SHR(keyScale, 2)
        DIM actualRate AS _UNSIGNED LONG: actualRate = 4 * rate + rateOffset
        DIM instant AS _BYTE: instant = (actualRate >= __OPAL_RATE_INSTANT)

        ' Envelope speed inlined
        DIM speed AS _UNSIGNED LONG: speed = 0
        IF rate > 0 THEN
            IF actualRate >= __OPAL_RATE_INSTANT THEN
                speed = 4
            ELSEIF actualRate >= __OPAL_RATE_FAST THEN
                DIM pairPos AS _UNSIGNED LONG: pairPos = time_count AND 3
                DIM spread AS _UNSIGNED LONG: spread = _SHL(pairPos AND 1, 1) OR _SHR(pairPos, 1)
                DIM baseUnit AS _UNSIGNED LONG
                IF spread < (actualRate AND 3) THEN baseUnit = 2 ELSE baseUnit = 1
                DIM pairUnits AS _UNSIGNED LONG: pairUnits = _SHL(baseUnit, _SHR(actualRate - __OPAL_RATE_FAST, 2))
                DIM oddBit AS _UNSIGNED LONG
                IF time_odd <> 0 THEN oddBit = pairUnits AND 1 ELSE oddBit = 0
                speed = _SHR(pairUnits, 1) OR oddBit
            ELSEIF time_odd <> 0 THEN
                DIM grp AS LONG: grp = _SHR(actualRate, 2)
                DIM frac AS LONG: frac = actualRate AND 3
                DIM period AS _UNSIGNED _INTEGER64: period = _SHL(1~&&, 12 - grp)
                DIM due AS _BYTE: due = 0
                IF (time_count MOD period) = (period \ 2) THEN
                    due = -1
                ELSEIF (frac AND 2) <> 0 _ANDALSO (time_count MOD (2 * period)) = period THEN
                    due = -1
                ELSEIF (frac AND 1) <> 0 _ANDALSO (time_count MOD (4 * period)) = (2 * period) THEN
                    due = -1
                END IF
                IF due THEN speed = 1
            END IF
        END IF

        DIM sustainBand AS _UNSIGNED LONG
        IF opl.op(slot).sustainLevel = 15 THEN sustainBand = 31 ELSE sustainBand = opl.op(slot).sustainLevel
        DIM offZone AS _BYTE: offZone = (level >= __OPAL_ENVELOPE_OFF_ZONE)

        IF keyOn THEN
            IF instant THEN level = 0
            stage = OPAL_ENVELOPE_STAGE_ATTACK
        ELSEIF stage = OPAL_ENVELOPE_STAGE_ATTACK THEN
            IF level = 0 THEN
                stage = OPAL_ENVELOPE_STAGE_DECAY
            ELSEIF keyActive _ANDALSO (NOT instant) THEN
                DIM decr AS _UNSIGNED LONG: decr = _SHR(speed * (level + 1) + 7, 3)
                IF decr > level THEN level = 0 ELSE level = level - decr
            END IF
        ELSEIF stage = OPAL_ENVELOPE_STAGE_DECAY _ANDALSO (_SHR(level, 4) = sustainBand) THEN
            IF offZone THEN level = __OPAL_ENVELOPE_SILENT
            stage = OPAL_ENVELOPE_STAGE_SUSTAIN
        ELSEIF offZone THEN
            level = __OPAL_ENVELOPE_SILENT
        ELSE
            level = level + speed
            IF level > __OPAL_ENVELOPE_SILENT THEN level = __OPAL_ENVELOPE_SILENT
        END IF

        IF NOT keyActive THEN stage = OPAL_ENVELOPE_STAGE_RELEASE
        opl.op(slot).envelope = level
        opl.op(slot).envelopeStage = stage

        ' Operator increment inlined
        DIM fNum AS LONG: fNum = opl.chan(pitchCh).fNumber
        IF opl.op(slot).vibrato <> 0 THEN
            DIM fNumHigh AS LONG: fNumHigh = _SHR(fNum, 7)
            DIM depthShift AS LONG: IF opl.vibratoDepth <> 0 THEN depthShift = 0 ELSE depthShift = 1
            DIM vibPosIdx AS _UNSIGNED LONG: vibPosIdx = _SHR(opl.sampleCounter, 10) AND 7
            DIM magnitude AS LONG: magnitude = _SHR(_SHR(fNumHigh * CLNG(__Opal_VibratoSteps(vibPosIdx).halves), 1), depthShift)
            IF __Opal_VibratoSteps(vibPosIdx).negative <> 0 THEN fNum = fNum - magnitude ELSE fNum = fNum + magnitude
        END IF
        DIM baseVal AS _UNSIGNED LONG: baseVal = _SHR(_SHL(fNum, opl.chan(pitchCh).block), 1)
        DIM incr AS _UNSIGNED LONG: incr = _SHR(baseVal * __Opal_MulTimes2(opl.op(slot).multiple), 1)

        DIM phase AS _UNSIGNED LONG: phase = _SHR(opl.op(slot).phase, 9) AND &HFFFF~%
        IF keyOn THEN opl.op(slot).phase = incr ELSE opl.op(slot).phase = opl.op(slot).phase + incr

        IF slot = __OPAL_HI_HAT_SLOT THEN opl.hiHatPhase = phase AND &HFFFF~%

        IF opl.rhythmMode <> 0 THEN
            IF slot = __OPAL_HI_HAT_SLOT THEN
                DIM cymBit AS _UNSIGNED LONG: cymBit = __Opal_CymbalBit(opl)
                DIM hiHatConst AS _UNSIGNED LONG
                IF (cymBit XOR noiseBit) <> 0 THEN hiHatConst = __OPAL_HI_HAT_PHASE_NOISY ELSE hiHatConst = __OPAL_HI_HAT_PHASE_QUIET
                phase = _SHL(cymBit, 9) OR hiHatConst
            ELSEIF slot = __OPAL_SNARE_SLOT THEN
                DIM hatBit AS _UNSIGNED LONG: hatBit = _SHR(opl.hiHatPhase, 8) AND 1
                phase = _SHL(hatBit, 9) OR _SHL(hatBit XOR noiseBit, 8)
            ELSEIF slot = __OPAL_CYMBAL_SLOT THEN
                opl.cymbalPhase = phase AND &HFFFF~%
                phase = _SHL(__Opal_CymbalBit(opl), 9) OR __OPAL_CYMBAL_PHASE
            END IF
        END IF
        IF silentOperator THEN
            opl.op(slot).out = 0
            opl.op(slot).prevOut = 0
            GOTO __Opal_SkipSlot
        END IF

        ' Operator modulation inlined
        DIM modulation AS LONG: modulation = 0
        DIM modSrc AS _UNSIGNED _BYTE: modSrc = opl.op(slot).modSource
        IF modSrc = OPAL_MOD_OWN_FB THEN
            IF opl.chan(chOwner).feedback <> 0 THEN
                DIM sumOut AS LONG: sumOut = CLNG(opl.op(slot).out) + opl.op(slot).prevOut
                DIM fbShift AS LONG: fbShift = 9 - opl.chan(chOwner).feedback
                IF sumOut >= 0 THEN modulation = _SHR(sumOut, fbShift) ELSE modulation = NOT _SHR(NOT sumOut, fbShift)
            END IF
        ELSEIF modSrc <> OPAL_OP_NONE THEN
            modulation = opl.op(modSrc).out
        END IF

        DIM finalPhase AS _UNSIGNED LONG: finalPhase = (CLNG(phase) + modulation) AND &H3FF

        ' Operator wave and output inlined
        DIM secondHalf AS _BYTE: secondHalf = ((finalPhase AND &H200) <> 0)
        DIM secondQuarter AS _BYTE: secondQuarter = ((finalPhase AND &H100) <> 0)
        DIM halfPos AS _UNSIGNED LONG: halfPos = finalPhase AND &H1FF
        DIM quarterPos AS _UNSIGNED LONG: quarterPos = finalPhase AND &HFF
        DIM sineIndex AS _UNSIGNED LONG
        IF secondQuarter THEN sineIndex = &HFF - quarterPos ELSE sineIndex = quarterPos
        DIM sine AS _UNSIGNED INTEGER: sine = __Opal_LogSinTable(sineIndex)
        DIM eighthPos AS _UNSIGNED LONG: eighthPos = 2 * (finalPhase AND &H7F)
        DIM fastSineIndex AS _UNSIGNED LONG
        IF (finalPhase AND &H80) <> 0 THEN fastSineIndex = 254 - eighthPos ELSE fastSineIndex = eighthPos
        DIM fastSine AS _UNSIGNED INTEGER: fastSine = __Opal_LogSinTable(fastSineIndex)

        DIM waveAtten AS _UNSIGNED INTEGER: waveAtten = 0
        DIM waveNegative AS _BYTE: waveNegative = 0
        DIM waveSilent AS _BYTE: waveSilent = 0

        DIM effWaveform AS _UNSIGNED _BYTE
        IF opl.newMode <> 0 _ORELSE opl.waveSelectEnable <> 0 THEN
            effWaveform = opl.op(slot).waveform
        ELSE
            effWaveform = 0
        END IF

        SELECT CASE effWaveform
            CASE 0
                waveAtten = sine
                waveNegative = secondHalf
            CASE 1
                waveAtten = sine
                waveSilent = secondHalf
            CASE 2
                waveAtten = sine
            CASE 3
                waveAtten = __Opal_LogSinTable(quarterPos)
                waveSilent = secondQuarter
            CASE 4
                waveAtten = fastSine
                waveNegative = ((NOT secondHalf) _ANDALSO secondQuarter)
                waveSilent = secondHalf
            CASE 5
                waveAtten = fastSine
                waveSilent = secondHalf
            CASE 6
                waveNegative = secondHalf
            CASE ELSE
                IF secondHalf THEN waveAtten = 8 * (&H1FF - halfPos) ELSE waveAtten = 8 * halfPos
                waveNegative = secondHalf
        END SELECT

        opl.op(slot).prevOut = opl.op(slot).out
        IF waveSilent <> 0 THEN
            opl.op(slot).out = 0
        ELSE
            DIM outLevel AS _UNSIGNED LONG: outLevel = waveAtten + 8 * attenuation
            DIM mag AS LONG: mag = 0
            IF outLevel < __OPAL_AUDIBLE_LEVEL_LIMIT THEN
                DIM mantissa AS _UNSIGNED LONG
                mantissa = __OPAL_EXPONENT_IMPLICIT_ONE + __Opal_ExponentRom(&HFF - (outLevel AND &HFF))
                mag = _SHR(2 * mantissa, _SHR(outLevel, 8))
            END IF
            IF waveNegative <> 0 THEN opl.op(slot).out = -mag - 1 ELSE opl.op(slot).out = mag
        END IF

        __Opal_SkipSlot:
        ' The routing list already repeats outputs that have a gain of two.
        IF slot = __OPAL_LEFT_SUM_SLOT THEN
            DIM chL AS LONG
            FOR chL = 0 TO OPAL_CHANNEL_COUNT - 1
                IF (opl.chan(chL).outputEnable AND 1) <> 0 THEN
                    DIM vSumL AS LONG: vSumL = 0
                    DIM kL AS LONG
                    FOR kL = 0 TO 3
                        DIM srcL AS _UNSIGNED _BYTE: srcL = opl.chan(chL).outSource(kL)
                        IF srcL = OPAL_OP_NONE THEN EXIT FOR
                        vSumL = vSumL + opl.op(srcL).out
                    NEXT kL
                    DIM prodL AS LONG: prodL = vSumL * opl.chan(chL).leftPan
                    IF prodL >= 0 THEN leftSum = leftSum + _SHR(prodL, 8) ELSE leftSum = leftSum + (NOT _SHR(NOT prodL, 8))
                END IF
            NEXT chL
        ELSEIF slot = __OPAL_RIGHT_SUM_SLOT THEN
            DIM chR AS LONG
            FOR chR = 0 TO OPAL_CHANNEL_COUNT - 1
                IF (opl.chan(chR).outputEnable AND 2) <> 0 THEN
                    DIM vSumR AS LONG: vSumR = 0
                    DIM kR AS LONG
                    FOR kR = 0 TO 3
                        DIM srcR AS _UNSIGNED _BYTE: srcR = opl.chan(chR).outSource(kR)
                        IF srcR = OPAL_OP_NONE THEN EXIT FOR
                        vSumR = vSumR + opl.op(srcR).out
                    NEXT kR
                    DIM prodR AS LONG: prodR = vSumR * opl.chan(chR).rightPan
                    IF prodR >= 0 THEN rightSum = rightSum + _SHR(prodR, 8) ELSE rightSum = rightSum + (NOT _SHR(NOT prodR, 8))
                END IF
            NEXT chR
        END IF
    NEXT slot

    left = _CLAMP(leftSum, -32768, 32767)
    right = _CLAMP(opl.pendingRight, -32768, 32767)
    opl.pendingRight = rightSum

    __Opal_CloseSample opl
END SUB

''' @brief Renders and mixes synthesized OPL audio frames into a float buffer.
''' @param opl Opal emulator instance.
''' @param buffer Single-precision interleaved stereo output buffer.
''' @param frames Number of stereo frames to mix.
''' @param volume Master gain multiplier (0.0 to 1.0).
SUB Opal_MixSamples (opl AS Opal, buffer() AS SINGLE, frames AS _UNSIGNED LONG, volume AS SINGLE)
    CONST __OPAL_MULTIPLIER_16_TO_32! = 1! / 32768!

    DIM AS SINGLE l, r
    DIM samples AS _UNSIGNED LONG: samples = frames * 2
    DIM scale AS SINGLE: scale = __OPAL_MULTIPLIER_16_TO_32 * OPAL_DEFAULT_GAIN * volume

    DIM i AS _UNSIGNED LONG
    WHILE i < samples
        DO WHILE opl.sampleAccum >= opl.sampleRate
            opl.lastOutput(0) = opl.currOutput(0)
            opl.lastOutput(1) = opl.currOutput(1)
            __Opal_Output opl, opl.currOutput(0), opl.currOutput(1)
            opl.sampleAccum = opl.sampleAccum - opl.sampleRate
        LOOP

        DIM numer AS _INTEGER64: numer = opl.sampleAccum * 65536~&& + (opl.sampleRate \ 2)
        DIM fract AS LONG: fract = numer \ opl.sampleRate
        DIM diff0 AS _INTEGER64: diff0 = opl.currOutput(0) - opl.lastOutput(0)
        DIM diff1 AS _INTEGER64: diff1 = opl.currOutput(1) - opl.lastOutput(1)
        l = opl.lastOutput(0) + (diff0 * fract) \ 65536
        r = opl.lastOutput(1) + (diff1 * fract) \ 65536

        opl.sampleAccum = opl.sampleAccum + OPAL_OPL3_SAMPLE_RATE

        buffer(i) = buffer(i) + l * scale
        buffer(i + 1) = buffer(i + 1) + r * scale

        i = i + 2
    WEND
END SUB

''' @brief Sets the output sample rate and resets the resampler accumulator.
''' @param opl Opal emulator instance.
''' @param sampleRate Output audio sampling rate in Hz.
SUB Opal_SetSampleRate (opl AS Opal, sampleRate AS LONG)
    IF sampleRate <= 0 THEN
        sampleRate = OPAL_OPL3_SAMPLE_RATE
    ELSEIF sampleRate > 2147483647 - OPAL_OPL3_SAMPLE_RATE THEN
        sampleRate = 2147483647 - OPAL_OPL3_SAMPLE_RATE
    END IF

    opl.sampleRate = sampleRate
    opl.sampleAccum = 0
END SUB

''' @brief Reads the current OPL timer status register.
''' @param opl Opal emulator instance.
''' @return 8-bit status flags.
FUNCTION Opal_ReadStatus (opl AS Opal) AS _UNSIGNED _BYTE
    Opal_ReadStatus = opl.status
END FUNCTION

''' @brief Sets stereo balance for an OPL channel.
''' @param opl Opal emulator instance.
''' @param channel Channel index (0-17 or &H100+offset for secondary bank).
''' @param pan Panning value from 0 (full left) to 64 (center) to 127 (full right).
SUB Opal_SetPan (opl AS Opal, channel AS _UNSIGNED INTEGER, pan AS _UNSIGNED _BYTE)
    DIM chanNum AS _UNSIGNED LONG
    IF (channel AND &H100) <> 0 THEN
        chanNum = (channel AND &HFF) + 9
    ELSE
        chanNum = channel AND &HFF
    END IF
    IF chanNum >= OPAL_CHANNEL_COUNT THEN EXIT SUB

    IF pan > 127 THEN pan = 127

    IF pan <= 64 THEN
        opl.chan(chanNum).leftPan = 256
    ELSE
        opl.chan(chanNum).leftPan = (256 * CLNG(127 - pan)) \ 63
    END IF

    IF pan >= 64 THEN
        opl.chan(chanNum).rightPan = 256
    ELSE
        opl.chan(chanNum).rightPan = (256 * CLNG(pan)) \ 64
    END IF
END SUB

''' @brief Initializes an Opal OPL3 emulator instance and ensures lookup tables are populated.
''' @param opl Opal emulator instance.
''' @param sampleRate Output audio sampling rate in Hz.
SUB Opal_Initialize (opl AS Opal, sampleRate AS LONG)
    __Opal_InitTables

    DIM empty AS Opal
    opl = empty
    opl.newMode = 0
    opl.chipType = OPAL_CHIP_TYPE_OPL2

    DIM ch AS _UNSIGNED LONG
    FOR ch = 0 TO OPAL_CHANNEL_COUNT - 1
        DIM bank AS _UNSIGNED LONG
        bank = ch \ __OPAL_CHANNELS_PER_BANK
        DIM localCh AS _UNSIGNED LONG
        localCh = ch MOD __OPAL_CHANNELS_PER_BANK
        DIM first AS _UNSIGNED LONG
        first = bank * __OPAL_OPERATORS_PER_BANK + (localCh \ 3) * 6 + (localCh MOD 3)
        DIM leads AS _BYTE
        leads = (localCh < 3)

        opl.chan(ch).opSlot(0) = first
        opl.chan(ch).opSlot(1) = first + 3
        IF leads THEN
            opl.chan(ch).opSlot(2) = first + 6
            opl.chan(ch).opSlot(3) = first + 9
            opl.chan(ch).pairIndex = ch + 3
        ELSE
            opl.chan(ch).opSlot(2) = OPAL_OP_NONE
            opl.chan(ch).opSlot(3) = OPAL_OP_NONE
            IF localCh < 6 THEN
                opl.chan(ch).pairIndex = ch - 3
            ELSE
                opl.chan(ch).pairIndex = OPAL_CH_NONE
            END IF
        END IF
        opl.chan(ch).leftPan = __OPAL_FULL_GAIN
        opl.chan(ch).rightPan = __OPAL_FULL_GAIN
        opl.chan(ch).outputEnable = __OPAL_OUTPUT_BOTH_SIDES
    NEXT ch

    DIM slot AS _UNSIGNED LONG
    FOR slot = 0 TO OPAL_OPERATOR_COUNT - 1
        opl.op(slot).envelopeStage = OPAL_ENVELOPE_STAGE_RELEASE
        opl.op(slot).egOut = __OPAL_ENVELOPE_SILENT
        opl.op(slot).envelope = __OPAL_ENVELOPE_SILENT
    NEXT slot

    opl.noise = 1
    __Opal_RefreshRouting opl
    Opal_SetSampleRate opl, sampleRate
END SUB

''' @brief Gets the current chip mode (OPAL_CHIP_TYPE_OPL2 or OPAL_CHIP_TYPE_OPL3).
''' @param opl Opal emulator instance.
''' @return OPAL_CHIP_TYPE_OPL2 if in OPL2 mode, OPAL_CHIP_TYPE_OPL3 if in OPL3 mode.
FUNCTION Opal_GetChipType (opl AS Opal) AS LONG
    IF opl.newMode <> 0 THEN
        Opal_GetChipType = OPAL_CHIP_TYPE_OPL3
    ELSE
        Opal_GetChipType = OPAL_CHIP_TYPE_OPL2
    END IF
END FUNCTION

''' @brief Configures the emulator chip mode.
''' @param opl Opal emulator instance.
''' @param chipType OPAL_CHIP_TYPE_OPL2 or OPAL_CHIP_TYPE_OPL3.
SUB Opal_SetChipType (opl AS Opal, chipType AS LONG)
    IF chipType = OPAL_CHIP_TYPE_OPL3 THEN
        opl.newMode = 1
        opl.chipType = OPAL_CHIP_TYPE_OPL3
    ELSE
        opl.newMode = 0
        opl.chipType = OPAL_CHIP_TYPE_OPL2
        opl.pairEnable = 0
    END IF
    __Opal_RefreshRouting opl
END SUB

''' @brief Returns whether the emulator is actively running in OPL3 mode (newMode <> 0).
''' @param opl Opal emulator instance.
''' @return _TRUE if running in OPL3 mode, _FALSE if running in OPL2 compatibility mode.
FUNCTION Opal_IsOPL3 (opl AS Opal) AS _BYTE
    Opal_IsOPL3 = (opl.newMode <> 0)
END FUNCTION

''' @brief Applies all pending queued register writes immediately.
''' @param opl Opal emulator instance.
SUB Opal_FlushWriteBuffer (opl AS Opal)
    DO WHILE opl.queueCount > 0
        __Opal_ApplyQueuedWrite opl
    LOOP
    opl.lastDue = opl.chipSamples
END SUB

''' @brief Queues a register write with timing delay to simulate bus access delay.
''' @param opl Opal emulator instance.
''' @param regNum 9-bit register address (&H000-&H1FF).
''' @param valByte 8-bit data value to write.
SUB Opal_WriteBuffered (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)
    IF opl.queueCount >= OPAL_WRITEBUF_SIZE - 1 THEN
        Opal_FlushWriteBuffer opl
    END IF

    DIM due AS _UNSIGNED _INTEGER64
    due = opl.lastDue + OPAL_WRITEBUF_DELAY
    IF due < opl.chipSamples THEN
        due = opl.chipSamples
    END IF

    DIM idx AS _UNSIGNED LONG
    idx = (opl.queueHead + opl.queueCount) MOD OPAL_WRITEBUF_SIZE
    opl.queue(idx).due = due
    opl.queue(idx).regNum = regNum
    opl.queue(idx).value = valByte
    opl.queueCount = opl.queueCount + 1
    opl.lastDue = due
END SUB
