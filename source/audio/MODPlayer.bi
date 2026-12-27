'-----------------------------------------------------------------------------------------------------------------------
' MOD Player Library
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'SoftSynth.bi'
'$INCLUDE:'Opal.bi'

$UNSTABLE:TYPEFIELDS

' Tracker format identifiers
CONST MODPLAYER_FORMAT_NONE~% = 0~%
CONST MODPLAYER_FORMAT_MOD~% = 1~% ' ProTracker / NoiseTracker / SoundTracker / FastTracker 1 (.MOD, .STK, .M15)
CONST MODPLAYER_FORMAT_STM~% = 2~%
CONST MODPLAYER_FORMAT_S3M~% = 3~%
CONST MODPLAYER_FORMAT_669~% = 4~%
CONST MODPLAYER_FORMAT_MTM~% = 5~%
CONST MODPLAYER_FORMAT_FAR~% = 6~%
CONST MODPLAYER_FORMAT_RAD~% = 7~%
CONST MODPLAYER_FORMAT_ULT~% = 8~%
CONST MODPLAYER_FORMAT_MDL~% = 9~%
CONST MODPLAYER_FORMAT_AMF~% = 10~%
CONST MODPLAYER_FORMAT_STX~% = 11~%
CONST MODPLAYER_FORMAT_OKT~% = 12~%
CONST MODPLAYER_FORMAT_DSM~% = 13~%
CONST MODPLAYER_FORMAT_PTM~% = 14~%
CONST MODPLAYER_FORMAT_HSC~% = 15~%
CONST MODPLAYER_FORMAT_AMD~% = 16~%
CONST MODPLAYER_FORMAT_GDM~% = 17~%
CONST MODPLAYER_FORMAT_PSM~% = 18~%
CONST MODPLAYER_FORMAT_ST26~% = 19~%
CONST MODPLAYER_FORMAT_SFX~% = 20~%
CONST MODPLAYER_FORMAT_SA2~% = 21~%

CONST __MODPLAYER_NOTE_NONE~%% = 132~%% ' Note will be set to this when there is nothing
CONST __MODPLAYER_NOTE_KEY_OFF~%% = 133~%% ' We'll use this in a future version
CONST __MODPLAYER_NOTE_NO_VOLUME~%% = 255~%% ' When a note has no volume, then it will be set to this
CONST __MODPLAYER_MOD_S3M_ROWS~%% = 64~%% ' number of rows in a MOD / S3M pattern
CONST __MODPLAYER_MOD_MTM_ORDER_MAX~%% = 127~%% ' maximum position in a MOD / MTM order table
CONST __MODPLAYER_INSTRUMENT_VOLUME_MAX~%% = 64~%% ' this is the maximum volume of any MOD instrument
CONST __MODPLAYER_INSTRUMENT_NONE~%% = 0~%% ' no instrument
CONST __MODPLAYER_INSTRUMENT_PCM~%% = 1~%% ' good old digital PCM instrument
CONST __MODPLAYER_INSTRUMENT_FM_MELODY~%% = 2~%% ' FM melody instrument
CONST __MODPLAYER_INSTRUMENT_FM_BASSDRUM~%% = 3~%% ' FM bass drum instrument
CONST __MODPLAYER_INSTRUMENT_FM_SNAREDRUM~%% = 4~%% ' FM snare instrument
CONST __MODPLAYER_INSTRUMENT_FM_TOMTOM~%% = 5~%% ' FM tom-tom instrument
CONST __MODPLAYER_INSTRUMENT_FM_CYMBAL~%% = 6~%% ' FM cymbal instrument
CONST __MODPLAYER_INSTRUMENT_FM_HIHAT~%% = 7~%% ' FM hi-hat instrument
CONST __MODPLAYER_INSTRUMENT_AM_SYNTH~%% = 8~%% ' StarTrekker synthesized AM instrument
CONST __MODPLAYER_AM_STAGE_IDLE~%% = 0~%% ' AM envelope idle
CONST __MODPLAYER_AM_STAGE_ATTACK1~%% = 1~%% ' AM envelope attack stage 1
CONST __MODPLAYER_AM_STAGE_ATTACK2~%% = 2~%% ' AM envelope attack stage 2
CONST __MODPLAYER_AM_STAGE_DECAY~%% = 3~%% ' AM envelope decay stage
CONST __MODPLAYER_AM_STAGE_SUSTAIN~%% = 4~%% ' AM envelope sustain hold stage
CONST __MODPLAYER_AM_STAGE_RELEASE~%% = 5~%% ' AM envelope release stage
CONST __MODPLAYER_PATTERN_MARKER~%% = 254~%% ' S3M marker pattern
CONST __MODPLAYER_PATTERN_END~%% = 255~%% ' S3M end-of-song
CONST __MODPLAYER_STEREO_SEPARATION! = 0.5! ' 100% stereo separation sounds bad on headphones
CONST __MODPLAYER_MTM_S3M_CHANNEL_MAX~%% = 31~%% ' maximum channel number supported by MTM / S3M
CONST __MODPLAYER_S3M_GLOBAL_VOLUME_MAX~%% = 64~%% ' S3M global volume maximum value
CONST __MODPLAYER_SONG_SPEED_DEFAULT~%% = 6~%% ' This is the default speed for song where it is not specified
CONST __MODPLAYER_SONG_BPM_DEFAULT~%% = 125~%% ' Default song BPM when it is not specified

' These are the effects support by the player (basically these are Protracker effects + extras)
CONST __MODPLAYER_FX_ARPEGGIO~%% = 0~%%
CONST __MODPLAYER_FX_PORTAMENTO_UP~%% = 1~%%
CONST __MODPLAYER_FX_PORTAMENTO_DOWN~%% = 2~%%
CONST __MODPLAYER_FX_PORTAMENTO~%% = 3~%%
CONST __MODPLAYER_FX_VIBRATO~%% = 4~%%
CONST __MODPLAYER_FX_PORTAMENTO_VOLUME_SLIDE~%% = 5~%%
CONST __MODPLAYER_FX_VIBRATO_VOLUME_SLIDE~%% = 6~%%
CONST __MODPLAYER_FX_TREMOLO~%% = 7~%%
CONST __MODPLAYER_FX_PANNING_8~%% = 8~%%
CONST __MODPLAYER_FX_SAMPLE_OFFSET~%% = 9~%%
CONST __MODPLAYER_FX_VOLUME_SLIDE~%% = 10~%%
CONST __MODPLAYER_FX_POSITION_JUMP~%% = 11~%%
CONST __MODPLAYER_FX_VOLUME~%% = 12~%%
CONST __MODPLAYER_FX_PATTERN_BREAK~%% = 13~%%
CONST __MODPLAYER_FX_EXT~%% = 14~%%
CONST __MODPLAYER_FX_EXT_FILTER~%% = 0~%%
CONST __MODPLAYER_FX_EXT_PORTAMENTO_FINE_UP~%% = 1~%%
CONST __MODPLAYER_FX_EXT_PORTAMENTO_FINE_DOWN~%% = 2~%%
CONST __MODPLAYER_FX_EXT_GLISSANDO_CONTROL~%% = 3~%%
CONST __MODPLAYER_FX_EXT_VIBRATO_WAVEFORM~%% = 4~%%
CONST __MODPLAYER_FX_EXT_FINETUNE~%% = 5~%%
CONST __MODPLAYER_FX_EXT_PATTERN_LOOP~%% = 6~%%
CONST __MODPLAYER_FX_EXT_TREMOLO_WAVEFORM~%% = 7~%%
CONST __MODPLAYER_FX_EXT_PANNING_4~%% = 8~%%
CONST __MODPLAYER_FX_EXT_NOTE_RETRIGGER~%% = 9~%%
CONST __MODPLAYER_FX_EXT_VOL_FINE_SLIDE_UP~%% = 10~%%
CONST __MODPLAYER_FX_EXT_VOL_FINE_SLIDE_DOWN~%% = 11~%%
CONST __MODPLAYER_FX_EXT_NOTE_CUT~%% = 12~%%
CONST __MODPLAYER_FX_EXT_NOTE_DELAY~%% = 13~%%
CONST __MODPLAYER_FX_EXT_PATTERN_DELAY~%% = 14~%%
CONST __MODPLAYER_FX_EXT_INVERT_LOOP~%% = 15~%%
CONST __MODPLAYER_FX_SPEED_TEMPO~%% = 15~%%
CONST __MODPLAYER_FX_SPEED~%% = 16~%%
CONST __MODPLAYER_FX_VOLUME_FINE_SLIDE~%% = 17~%%
CONST __MODPLAYER_FX_PORTA_EXTRA_FINE_DOWN~%% = 18~%%
CONST __MODPLAYER_FX_PORTA_EXTRA_FINE_UP~%% = 19~%%
CONST __MODPLAYER_FX_TREMOR~%% = 20~%%
CONST __MODPLAYER_FX_VIBRATO_VOL_FINE_SLIDE~%% = 21~%%
CONST __MODPLAYER_FX_PORTA_VOL_FINE_SLIDE~%% = 22~%%
CONST __MODPLAYER_FX_CHANNEL_VOLUME~%% = 23~%%
CONST __MODPLAYER_FX_CHANNEL_VOLUME_SLIDE~%% = 24~%%
CONST __MODPLAYER_FX_PANNING_FINE_SLIDE~%% = 25~%%
CONST __MODPLAYER_FX_NOTE_RETRIGGER_VOL_SLIDE~%% = 26~%%
CONST __MODPLAYER_FX_PANBRELLO_WAVEFORM~%% = 27~%%
CONST __MODPLAYER_FX_PATTERN_FINE_DELAY~%% = 28~%%
CONST __MODPLAYER_FX_SOUND_CONTROL~%% = 29~%%
CONST __MODPLAYER_FX_HIGH_OFFSET~%% = 30~%%
CONST __MODPLAYER_FX_TEMPO~%% = 31~%%
CONST __MODPLAYER_FX_VIBRATO_FINE~%% = 32~%%
CONST __MODPLAYER_FX_GLOBAL_VOLUME~%% = 33~%%
CONST __MODPLAYER_FX_GLOBAL_VOLUME_SLIDE~%% = 34~%%
CONST __MODPLAYER_FX_PANBRELLO~%% = 35~%%
CONST __MODPLAYER_FX_MIDI_MACRO~%% = 36~%%
CONST __MODPLAYER_FX_STEREO_CONTROL~%% = 37~%% ' Legacy S3M SAx channel panning
CONST __MODPLAYER_FX_ARPEGGIO_MEMORY~%% = 38~%% ' Explicit S3M J00, distinct from an empty cell
CONST __MODPLAYER_FX_MDL_SET_ENVELOPE~%% = 39~%% ' Digitrakker 9xx envelope switching
CONST __MODPLAYER_FX_MDL_SAMPLE_STATUS~%% = 40~%% ' Digitrakker E8x sample loop mode override
CONST __MODPLAYER_FX_669_PORTA_UP~%% = 41~%% ' Composer 669 linear freq slide up (+80 Hz * param/tick, persistent)
CONST __MODPLAYER_FX_669_PORTA_DOWN~%% = 42~%% ' Composer 669 linear freq slide down (-80 Hz * param/tick, persistent)
CONST __MODPLAYER_FX_669_TONE_PORTA~%% = 43~%% ' Composer 669 linear tone portamento (40 Hz * param/tick, persistent)
CONST __MODPLAYER_FX_669_FREQ_ADJUST~%% = 44~%% ' Composer 669 linear freq adjust (+80 Hz * param, persists in channel freq)
CONST __MODPLAYER_FX_669_VIBRATO~%% = 45~%% ' Composer 669 linear vibrato (+668 Hz * param on odd ticks, single row)
CONST __MODPLAYER_FX_669_PAN_SLIDE~%% = 46~%% ' Composer/UNIS 669 pan slide (-16 for 0, +16 for 1 per row, persistent)
CONST __MODPLAYER_FX_NOTE_SLIDE_DOWN~%% = 47~%% ' PTM 13 / OKT 21: every x ticks slide note down y semitones
CONST __MODPLAYER_FX_NOTE_SLIDE_UP~%% = 48~%% ' PTM 14 / OKT 30: every x ticks slide note up y semitones
CONST __MODPLAYER_FX_NOTE_SLIDE_DOWN_RETRIG~%% = 49~%% ' PTM 15: note slide down + retrigger
CONST __MODPLAYER_FX_NOTE_SLIDE_UP_RETRIG~%% = 50~%% ' PTM 16: note slide up + retrigger
CONST __MODPLAYER_FX_ROW_NOTE_SLIDE_DOWN~%% = 51~%% ' OKT 13: slide note down param semitones on row tick
CONST __MODPLAYER_FX_ROW_NOTE_SLIDE_UP~%% = 52~%% ' OKT 17: slide note up param semitones on row tick
CONST __MODPLAYER_FX_OKT_ARP3~%% = 53~%% ' OKT 10: arpeggio [-x, 0, +y]
CONST __MODPLAYER_FX_OKT_ARP4~%% = 54~%% ' OKT 11: arpeggio [0, +y, 0, -x]
CONST __MODPLAYER_FX_OKT_ARP5~%% = 55~%% ' OKT 12: arpeggio [+y, +y, 0]
CONST __MODPLAYER_FX_FM_CAR_VOL~%% = 56~%% ' HSC Ax / AMD: set carrier volume (0..63)
CONST __MODPLAYER_FX_FM_MOD_VOL~%% = 57~%% ' HSC Bx / AMD: set modulator volume (0..63)
CONST __MODPLAYER_FX_FM_INST_VOL~%% = 58~%% ' HSC Cx / AMD: set carrier (+mod if additive) volume (0..63)
CONST __MODPLAYER_FX_FM_FEEDBACK~%% = 59~%% ' HSC 6x: set channel feedback (0..7)
CONST __MODPLAYER_FX_FM_RHYTHM_MODE~%% = 60~%% ' HSC 05/06: OPL2 rhythm mode on/off
CONST __MODPLAYER_FX_FM_RHYTHM_KEY~%% = 61~%% ' HSC 5x: write rhythm key mask to OPL reg 0xBD
CONST __MODPLAYER_FX_FM_CELL_TREMOLO~%% = 62~%% ' AMD E0x: toggle OPL tremolo depth bit
CONST __MODPLAYER_FX_FM_CELL_VIBRATO~%% = 63~%% ' AMD E1x: toggle OPL vibrato depth bit
CONST __MODPLAYER_FX_FM_FINE_VOL_UP~%% = 64~%% ' AMD E4x: fine volume up
CONST __MODPLAYER_FX_FM_FINE_VOL_DOWN~%% = 65~%% ' AMD E5x: fine volume down
CONST __MODPLAYER_FX_FM_FINE_SLIDE_UP~%% = 66~%% ' AMD E6x: row-tick pitch slide up
CONST __MODPLAYER_FX_FM_FINE_SLIDE_DOWN~%% = 67~%% ' AMD E7x: row-tick pitch slide down
CONST __MODPLAYER_FX_HSC_FADE_IN~%% = 68~%% ' HSC 03: fade main volume in over 32 rows
CONST __MODPLAYER_FX_ICE_SPEED~%% = 69~%% ' ST26/Ice Tracker Fxy: alternating even/odd row speed
CONST __MODPLAYER_FX_SFX_VOL_ADD~%% = 70~%% ' SoundFX 5xx: inst volume + xx
CONST __MODPLAYER_FX_SFX_VOL_SUB~%% = 71~%% ' SoundFX 6xx: inst volume - xx
CONST __MODPLAYER_FX_SFX_PITCH_ADD~%% = 72~%% ' SoundFX 7xx: slide period to base + xx
CONST __MODPLAYER_FX_SFX_PITCH_SUB~%% = 73~%% ' SoundFX 8xx: slide period to base - xx
CONST __MODPLAYER_FX_SA2_VOL_SET~%% = 74~%% ' SA2 Cxx: set both carrier & modulator volume (0..63)
CONST __MODPLAYER_FX_RAD_IGNORE_TRANS~%% = 75~%% ' RAD v2.1 I: ignore instrument-riff transpose
CONST __MODPLAYER_FX_RAD_MULT~%% = 76~%% ' RAD v2.1 M: set operator multiplier in instrument riff
CONST __MODPLAYER_FX_RAD_RIFF~%% = 77~%% ' RAD v2.1 Rxy: trigger channel riff xy
CONST __MODPLAYER_FX_RAD_TRANS_RIFF~%% = 78~%% ' RAD v2.1 Txy: trigger transposed channel riff xy
CONST __MODPLAYER_FX_RAD_FEEDBACK~%% = 79~%% ' RAD v2.1 Uxy: set feedback in instrument riff
CONST __MODPLAYER_FX_RAD_OP_VOL~%% = 80~%% ' RAD v2.1 Vxx: set operator volume in instrument riff
CONST __MODPLAYER_MAX_ENV_POINTS~%% = 15~%% ' Maximum envelope nodes per Digitrakker envelope
CONST __MODPLAYER_MAX_ENVELOPES~%% = 64~%% ' Maximum envelopes per type (VE/PE/FE)

TYPE __MODPlayerEnvelopePoint
    tick AS _UNSIGNED INTEGER
    value AS _UNSIGNED _BYTE ' 0 - 63
END TYPE

TYPE __MODPlayerEnvelope
    valid AS _BYTE
    pointCount AS _UNSIGNED _BYTE
    points(0 TO __MODPLAYER_MAX_ENV_POINTS - 1) AS __MODPlayerEnvelopePoint
    sustainEnabled AS _BYTE
    sustainPoint AS _UNSIGNED _BYTE
    loopEnabled AS _BYTE
    loopStart AS _UNSIGNED _BYTE
    loopEnd AS _UNSIGNED _BYTE
END TYPE

TYPE __MODPlayerNote
    note AS _UNSIGNED _BYTE ' contains info on 1 note
    instrument AS _UNSIGNED INTEGER ' instrument number to play
    volume AS _UNSIGNED _BYTE ' volume value. Not used for formats without volume column. 255 = no volume
    effect(0 TO 1) AS _UNSIGNED _BYTE ' effect codes: 0 = primary, 1 = secondary (dual-effect formats)
    operand(0 TO 1) AS _UNSIGNED _BYTE ' effect parameters: 0 = primary, 1 = secondary
END TYPE

TYPE __MODPlayerPattern
    rows AS _UNSIGNED INTEGER ' number of rows in this pattern (typically 64, but can be 1 to 256 for XM, etc.)
    _DYNAMIC note(0 TO 0, 0 TO 0) AS __MODPlayerNote ' note matrix: (0 TO rows - 1, 0 TO channels - 1)
END TYPE

TYPE __MODPlayerAMInfo
    isAM AS _BYTE ' whether this instrument has synthesized AM parameters
    startLevel AS _UNSIGNED INTEGER ' start envelope level (0-256)
    attack1Level AS _UNSIGNED INTEGER ' attack 1 level (0-256)
    attack1Speed AS _UNSIGNED INTEGER ' attack 1 transition speed
    attack2Level AS _UNSIGNED INTEGER ' attack 2 level (0-256)
    attack2Speed AS _UNSIGNED INTEGER ' attack 2 transition speed
    sustainLevel AS _UNSIGNED INTEGER ' sustain level (0-256)
    decaySpeed AS _UNSIGNED INTEGER ' decay transition speed
    sustainTime AS _UNSIGNED INTEGER ' sustain hold time in ticks
    releaseSpeed AS _UNSIGNED INTEGER ' release transition speed
    waveform AS _UNSIGNED _BYTE ' 0=sine, 1=saw, 2=square, 3=noise
    pitchFall AS INTEGER ' signed pitch fall rate per tick
    vibAmp AS _UNSIGNED _BYTE ' vibrato depth
    vibSpeed AS _UNSIGNED _BYTE ' vibrato rate
    octave AS _UNSIGNED _BYTE ' octave transpose (0=high, 5=low)
END TYPE

TYPE __MODPlayerInstrument
    caption AS STRING ' instrument name or message
    subtype AS _UNSIGNED _BYTE ' what kind of instrument is this? (PCM, FM melody, FM drum, etc.)
    length AS _UNSIGNED LONG ' sample length in bytes
    c2Spd AS _UNSIGNED LONG ' sample finetune is converted to c2spd
    volume AS _UNSIGNED _BYTE ' volume: 0 - 64
    loopStart AS _UNSIGNED LONG ' loop start (or just start; usually 0) in bytes
    loopEnd AS _UNSIGNED LONG ' loop end (or just end; usually length) in bytes
    playMode AS LONG ' the playack mode (supported by SoftSynth)
    bytesPerSample AS _UNSIGNED _BYTE ' 1 for 8-bit, 2 for 16-bit, 4 for 32-bit etc. (SoftSynth will convert sounds to 32-bit floating point)
    channels AS _UNSIGNED _BYTE ' number of channels per frame (SoftSynth will flatten sounds to mono)
    adlib(0 TO 11) AS _UNSIGNED _BYTE ' 12 AdLib instrument parameter bytes (D00..D0B)
    am AS __MODPlayerAMInfo ' StarTrekker AM synthesizer parameters
    mdlVolEnv AS _BYTE ' Digitrakker volume envelope index (0-63), or -1 if none
    mdlPanEnv AS _BYTE ' Digitrakker panning envelope index (0-63), or -1 if none
    mdlFrqEnv AS _BYTE ' Digitrakker frequency envelope index (0-63), or -1 if none
    mdlFadeout AS _UNSIGNED INTEGER ' Digitrakker fadeout speed (0-65535)
    mdlVibSpeed AS _UNSIGNED _BYTE ' Digitrakker auto-vibrato speed (0-255)
    mdlVibDepth AS _UNSIGNED _BYTE ' Digitrakker auto-vibrato depth (0-255)
    mdlVibSweep AS _UNSIGNED _BYTE ' Digitrakker auto-vibrato sweep (0-255)
    mdlVibForm AS _UNSIGNED _BYTE ' Digitrakker auto-vibrato waveform (0=sine, 1=ramp, 2=square)
    sa2ArpStart AS _UNSIGNED _BYTE ' SA2 special arpeggio list start index (0 = disabled)
    sa2ArpSpeed AS _UNSIGNED _BYTE ' SA2 special arpeggio tick speed
END TYPE

TYPE __MODPlayerChannel
    instrument AS _UNSIGNED INTEGER ' instrument number to be mixed
    subtype AS _UNSIGNED _BYTE ' channel synthesis mode: PCM, AM synth, FM melody, FM drum (see __MODPLAYER_INSTRUMENT_*)
    volume AS INTEGER ' channel volume. This is a signed int because we need -ve values & to clip properly
    restart AS _BYTE ' set this to true to retrigger the sample
    note AS _UNSIGNED _BYTE ' last note set in channel
    period AS LONG ' this is the period of the playing sample used by various effects
    lastPeriod AS LONG ' last period set in channel
    startPosition AS _UNSIGNED LONG ' this is starting position of the sample. Usually zero else value from sample offset effect
    channelVolume AS _UNSIGNED _BYTE ' S3M channel volume (Mxx), independent of sample volume
    defaultPanning AS _UNSIGNED _BYTE ' initial 8-bit S3M pan used when playback restarts
    panning AS _UNSIGNED _BYTE ' current 8-bit S3M pan position
    c2Spd AS _UNSIGNED LONG ' per-channel C2SPD, including S2x finetune
    lastSampleOffset AS _UNSIGNED _BYTE ' S3M Oxx effect memory
    lastPanningSlide AS _UNSIGNED _BYTE ' S3M Pxy effect memory
    lastChannelVolumeSlide AS _UNSIGNED _BYTE ' S3M Nxy effect memory
    lastGlobalVolumeSlide AS _UNSIGNED _BYTE ' S3M Wxy effect memory
    lastTempo AS _UNSIGNED _BYTE ' S3M Txx effect memory
    lastArpeggio AS _UNSIGNED _BYTE ' S3M Jxy effect memory
    tremorOnTicks AS _UNSIGNED _BYTE ' S3M Ixy on-time, including the encoded +1
    tremorOffTicks AS _UNSIGNED _BYTE ' S3M Ixy off-time, including the encoded +1
    panbrelloPosition AS _UNSIGNED _BYTE ' S3M Yxy phase
    panbrelloSpeed AS _UNSIGNED _BYTE ' S3M Yxy speed
    panbrelloDepth AS _UNSIGNED _BYTE ' S3M Yxy depth
    panbrelloWaveform AS _UNSIGNED _BYTE ' S3M S5x waveform
    panbrelloBasePanning AS _UNSIGNED _BYTE ' fixed pan center while Yxy oscillates
    panbrelloActive AS _BYTE ' current S3M panbrello row
    noteDelayPending AS _BYTE ' a delayed note is waiting for its tick
    noteDelayTick AS _UNSIGNED _BYTE ' S3M SDx tick to trigger the pending note
    delayedNote AS _UNSIGNED _BYTE ' pending note number
    delayedInstrument AS _UNSIGNED INTEGER ' pending instrument index
    delayedHasInstrument AS _BYTE ' whether the delayed row changes instrument
    delayedVolume AS _UNSIGNED _BYTE ' pending S3M volume-column value
    delayedPeriod AS LONG ' pending note period
    delayedStartPosition AS _UNSIGNED LONG ' pending sample start in bytes
    tremorMuted AS _BYTE ' current S3M tremor gate
    isMuted AS _BYTE ' whether channel is user-muted
    patternLoopRow AS INTEGER ' this (signed) is the beginning of the loop in the pattern for effect E6x
    patternLoopRowCounter AS _UNSIGNED _BYTE ' this is a loop counter for effect E6x
    portamentoTo AS LONG ' target period, or packed OPL block and F-number for RAD
    portamentoSpeed AS _UNSIGNED _BYTE ' porta speed for E3x
    vibratoPosition AS _BYTE ' vibrato position in the sine table for E4x (signed)
    vibratoSpeed AS _UNSIGNED _BYTE ' vibrato speed
    vibratoDepth AS _UNSIGNED _BYTE ' vibrato depth
    tremoloPosition AS _BYTE ' tremolo position in the sine table (signed)
    tremoloSpeed AS _UNSIGNED _BYTE ' tremolo speed
    tremoloDepth AS _UNSIGNED _BYTE ' tremolo depth
    waveControl AS _UNSIGNED _BYTE ' waveform type for vibrato and tremolo (4 bits each)
    useGlissando AS _BYTE ' flag to enable glissando (E3x) for subsequent porta-to-note effect
    invertLoopSpeed AS _UNSIGNED _BYTE ' invert loop speed for EFx
    invertLoopDelay AS _UNSIGNED INTEGER ' invert loop delay for EFx
    invertLoopPosition AS _UNSIGNED LONG ' position in the sample where we are for the invert loop effect
    lastVolumeSlide AS _UNSIGNED _BYTE ' last S3M volume slide value
    lastPortamento AS _UNSIGNED _BYTE ' last S3M portamento up or down value
    tremorPosition AS _UNSIGNED _BYTE ' tremor position
    tremorParameters AS _UNSIGNED _BYTE ' tremor parameters
    retriggerVolumeSlide AS _UNSIGNED _BYTE ' last retrigger volume slide
    retriggerTickCount AS _UNSIGNED _BYTE ' last retrigger tick count
    oplChannel AS _UNSIGNED _BYTE ' mapped OPL2 channel (0-8 for melody, or drum channel index)
    oplFNum AS _UNSIGNED INTEGER ' current F-Number sent to OPL
    oplBlock AS _UNSIGNED _BYTE ' current octave block sent to OPL
    oplKeyOn AS _BYTE ' whether key is active on OPL
    oplCarrierTotalLevel AS _UNSIGNED _BYTE ' current carrier total level
    fmArpeggioPeriod AS LONG ' last arpeggio step, available to a slide on the next row
    deferFMTonePortamento AS _BYTE ' an FM tone portamento target takes effect on the next row
    amStage AS _UNSIGNED _BYTE ' current AM envelope stage (0-5)
    amLevel AS LONG ' current AM envelope level (0-256)
    amSustainCounter AS LONG ' remaining ticks in sustain stage
    amVibratoPos AS LONG ' AM vibrato phase position
    amPitchDelta AS LONG ' cumulative pitch fall offset
    amBasePeriod AS LONG ' base note period including octave transpose
    sampleOffsetHigh AS _UNSIGNED _BYTE ' Digitrakker EFx high offset nibble (0-15)
    playModeOverride AS _BYTE ' Digitrakker E8x loop mode override (-1 = instrument default)
    mdlVolEnv AS _BYTE ' Active Digitrakker volume envelope index (0-63), or -1 if none
    mdlPanEnv AS _BYTE ' Active Digitrakker panning envelope index (0-63), or -1 if none
    mdlFrqEnv AS _BYTE ' Active Digitrakker frequency envelope index (0-63), or -1 if none
    mdlVolEnvPos AS LONG ' Volume envelope tick position
    mdlPanEnvPos AS LONG ' Panning envelope tick position
    mdlFrqEnvPos AS LONG ' Frequency envelope tick position
    mdlEnvFreshNote AS _BYTE ' True on tick 0 of a freshly triggered note (skip envelope advance)
    mdlEnvReleased AS _BYTE ' True after key-off releases envelope sustain
    mdlFadeActive AS _BYTE ' True while key-off fadeout is running
    mdlFadeout AS LONG ' Current fadeout level (0-65536)
    mdlVolGain AS SINGLE ' Cached volume envelope * fadeout multiplier (0.0 - 1.0)
    mdlAutoVibPos AS _UNSIGNED _BYTE ' Auto-vibrato phase (0-255)
    mdlAutoVibSweep AS LONG ' Auto-vibrato sweep ramp counter
    c669Freq AS LONG ' Current Composer 669 linear playback frequency in Hz
    c669BaseFreq AS LONG ' Base note frequency in Hz (before 3x offset)
    c669TargetFreq AS LONG ' Target note frequency in Hz for 2x tone portamento
    c669Effect AS _UNSIGNED _BYTE ' Active persistent 669 effect (0=none, 1=up, 2=down, 3=tonePorta, 4=panSlide)
    c669Param AS _UNSIGNED _BYTE ' Parameter for active persistent 669 effect
    noteSlideSpeed AS _UNSIGNED _BYTE ' Ticks between semitone steps for PTM/OKT note slides
    noteSlideStep AS INTEGER ' Signed semitone step per trigger for PTM/OKT note slides
    noteSlideCount AS _UNSIGNED _BYTE ' Remaining ticks until next note slide step
    noteSlideRetrig AS _BYTE ' True when PTM 15/16 retriggers note on slide step
    oktArpX AS _UNSIGNED _BYTE ' OKT arpeggio high nibble
    oktArpY AS _UNSIGNED _BYTE ' OKT arpeggio low nibble
    fmVolMod AS _BYTE ' Explicit HSC/AMD modulator attenuation override (0..63), or -1 if default
    fmVolCar AS _BYTE ' Explicit HSC/AMD carrier attenuation override (0..63), or -1 if default
    fmFeedback AS _BYTE ' Explicit HSC feedback override (0..7), or -1 if instrument default
    sa2ArpPos AS _UNSIGNED _BYTE ' SA2 active arpeggio list position
    sa2ArpSpdCnt AS _UNSIGNED _BYTE ' SA2 active arpeggio tick countdown
END TYPE

TYPE __MODPlayerRADv2Effects
    portSlide AS _BYTE
    volSlide AS _BYTE
    toneSlideFreq AS _UNSIGNED INTEGER
    toneSlideOct AS _UNSIGNED _BYTE
    toneSlideSpeed AS _UNSIGNED _BYTE
    toneSlideDir AS _BYTE
END TYPE

TYPE __MODPlayerRADv2Riff
    fx AS __MODPlayerRADv2Effects
    trackStart AS _UNSIGNED LONG
    trackPos AS _UNSIGNED LONG
    trackEnd AS _UNSIGNED LONG
    lineNum AS _UNSIGNED _BYTE
    speed AS _UNSIGNED _BYTE
    speedCnt AS _UNSIGNED _BYTE
    transposeOct AS _BYTE
    transposeNote AS _BYTE
    lastInst AS _UNSIGNED _BYTE
    updated AS _BYTE
END TYPE

TYPE __MODPlayerRADv2Inst
    feedback0 AS _UNSIGNED _BYTE
    feedback1 AS _UNSIGNED _BYTE
    panning0 AS _UNSIGNED _BYTE
    panning1 AS _UNSIGNED _BYTE
    algorithm AS _UNSIGNED _BYTE
    detune AS _UNSIGNED _BYTE
    volume AS _UNSIGNED _BYTE
    riffSpeed AS _UNSIGNED _BYTE
    riffOff AS _UNSIGNED LONG
    riffLen AS _UNSIGNED LONG
    ops(0 TO 3, 0 TO 4) AS _UNSIGNED _BYTE
END TYPE

TYPE __MODPlayerRADv2Chan
    lastInst AS _UNSIGNED _BYTE
    instIdx AS INTEGER ' 0-based into inst(), or -1 if none
    volume AS _UNSIGNED _BYTE
    detuneA AS _UNSIGNED _BYTE
    detuneB AS _UNSIGNED _BYTE
    keyFlags AS _UNSIGNED _BYTE
    currFreq AS _UNSIGNED INTEGER
    currOct AS _BYTE
    fx AS __MODPlayerRADv2Effects
    riff AS __MODPlayerRADv2Riff
    iRiff AS __MODPlayerRADv2Riff
END TYPE

TYPE __MODPlayerRADv2State
    active AS _BYTE
    rawData AS STRING
    inst(0 TO 126) AS __MODPlayerRADv2Inst
    chan(0 TO 8) AS __MODPlayerRADv2Chan
    orderOff AS _UNSIGNED LONG
    orderSize AS _UNSIGNED _BYTE
    trackOff(0 TO 99) AS _UNSIGNED LONG
    trackLen(0 TO 99) AS _UNSIGNED LONG
    riffOff(0 TO 9, 0 TO 9) AS _UNSIGNED LONG
    riffLen(0 TO 9, 0 TO 9) AS _UNSIGNED LONG
    oplRegs(0 TO 511) AS _UNSIGNED _BYTE
    orderMap(0 TO 3) AS _UNSIGNED LONG
    repeating AS _BYTE
    hertz AS INTEGER
    speed AS _UNSIGNED _BYTE
    speedCnt AS _UNSIGNED _BYTE
    order AS _UNSIGNED _BYTE
    lineNum AS _UNSIGNED _BYTE
    entrances AS _BYTE
    masterVol AS _UNSIGNED _BYTE
    lineJump AS INTEGER
    trackPos AS _UNSIGNED LONG
    trackEnd AS _UNSIGNED LONG
    noteNum AS _BYTE
    octNum AS _BYTE
    instNum AS _UNSIGNED _BYTE
    fxNum AS _UNSIGNED _BYTE
    param AS _UNSIGNED _BYTE
END TYPE

TYPE __MODPlayerSong
    caption AS STRING ' song name
    subtype AS STRING * 4 ' 4 char MOD type - use this to find out what tracker was used
    format AS _UNSIGNED INTEGER ' tracker module format (MODPLAYER_FORMAT_*)
    comment AS STRING ' song comment / message (if any)
    channels AS _UNSIGNED LONG ' number of channels in the song
    instruments AS _UNSIGNED LONG ' number of instruments in the song
    orders AS _UNSIGNED INTEGER ' song length in orders
    endJumpOrder AS _UNSIGNED INTEGER ' this is used for jumping to an order if global looping is on
    patterns AS _UNSIGNED INTEGER ' number of patterns in the song
    orderPosition AS LONG ' the position in the order list. Signed so that we can properly wrap
    patternRow AS INTEGER ' points to the pattern row to be played. This is signed because sometimes we need to set it to -1
    tickPattern AS _UNSIGNED INTEGER ' pattern number for UpdateMODRow() & UpdateMODTick()
    tickPatternRow AS INTEGER ' pattern row number for UpdateMODRow() & UpdateMODTick() (signed)
    isLooping AS _BYTE ' set this to true to loop the song once we reach the max order specified in the song
    isPlaying AS _BYTE ' this is set to true as long as the song is playing
    isPaused AS _BYTE ' set this to true to pause playback
    patternDelay AS _UNSIGNED _BYTE ' number of times to delay pattern for effect EE
    speed AS _UNSIGNED _BYTE ' current song speed
    BPM AS _UNSIGNED INTEGER ' current song BPM
    defaultSpeed AS _UNSIGNED _BYTE ' default song speed
    defaultBPM AS _UNSIGNED INTEGER ' default song BPM
    tick AS _UNSIGNED INTEGER ' current song tick (may exceed 255 with S6x fine pattern delay)
    rowTickDelay AS _UNSIGNED INTEGER ' accumulated S3M S6x extra ticks on the current row
    globalVolume AS _UNSIGNED _BYTE ' current S3M Vxx global volume (0-64)
    defaultGlobalVolume AS _UNSIGNED _BYTE ' S3M header global volume (0-64)
    tempoTimerValue AS _UNSIGNED LONG ' (mixer_sample_rate * default_bpm) / 50
    framesPerTick AS _UNSIGNED LONG ' this is the amount of sample frames we have to mix per tick based on mixerRate & bpm
    activeChannels AS _UNSIGNED LONG ' just a count of channels that are "active"
    useAmigaLPF AS _BYTE ' use Amiga 12 dB/oct Butterworth low-pass filter
    useST2Vibrato AS _BYTE ' use Scream Tracker 2 vibrato
    useST2Tempo AS _BYTE ' use Scream Tracker 2 tempo behavior
    useMTMTempoMode AS _BYTE ' MultiTracker Fxx tempo/speed reset behavior (reset tempo to 125 on speed, reset speed to 6 on tempo)
    useAmigaSlides AS _BYTE ' use volume slides similar to Amiga hardware
    useVolumeOptimization AS _BYTE ' turn off looping notes which have a zero volume for more than 2 rows
    useAmigaLimits AS _BYTE ' use Amiga limits (limit periods to confine to 113 <= x <= 856)
    useFilterSFX AS _BYTE ' enable filter / sfx with SB
    useST300VolumeSlides AS _BYTE ' ST3.00 volume slides (automatically enabled if tracker version is <= 0x1300) - if enabled, all volume slides occur every tick
    hasSpecialCustomData AS _BYTE ' special custom data in file (uses "Special" field)
    hasFMChannels AS _BYTE ' true if song contains AdLib FM channels
    usesOPL3Waveforms AS _BYTE ' S3M uses an operator waveform from the OPL3 set
    useST3PortamentoAfterArpeggio AS _BYTE ' E/F slides start from the last arpeggio step
    useST3FMTonePortamento AS _BYTE ' G/L with an FM note applies the target on the following row
    usePTMVolTable AS _BYTE ' Apply PolyTracker non-linear output volume table
    oplRegBD AS _UNSIGNED _BYTE ' Cached OPL2 register 0xBD state (tremolo/vibrato depth + rhythm bits)
    hscFadeRow AS _UNSIGNED _BYTE ' HSC 03 fade-in row counter (0 = inactive, 1..32 = ramping)
    iceSpeed1 AS _UNSIGNED _BYTE ' ST26/Ice Tracker alternating even-row speed (0 = disabled)
    iceSpeed2 AS _UNSIGNED _BYTE ' ST26/Ice Tracker alternating odd-row speed (0 = disabled)
    iceSpeedToggle AS _BYTE ' ST26/Ice Tracker current parity flag
    sa2HasSpecialArp AS _BYTE ' True when SA2 module includes special arpeggio tables
    isRADv2 AS _BYTE ' True when loaded RAD module is v2.1 (OPL3 4-op + riffs)
    hasVolumeColumn AS _BYTE ' True when the loaded format supports per-cell volume/volcmd data
    hasSecondaryEffect AS _BYTE ' True when the loaded format supports a secondary effect slot (index 1)
    hasRiffs AS _BYTE ' True when the loaded format supports channel/instrument sub-sequencer riffs
    isStereo AS _BYTE ' true if song uses stereo panning, false for mono
    pcmMasterGain AS SINGLE ' S3M master volume and channel attenuation multiplier for PCM channels
    fmMasterGain AS SINGLE ' OPL FM mixer gain multiplier (attenuated for mono)
END TYPE

TYPE MODPlayer
    song AS __MODPlayerSong
    synth AS SoftSynth
    opl AS Opal
    _DYNAMIC order(0 TO 0) AS _UNSIGNED INTEGER
    _DYNAMIC pattern(0 TO 0) AS __MODPlayerPattern
    _DYNAMIC instrument(0 TO 0) AS __MODPlayerInstrument
    _DYNAMIC channel(0 TO 0) AS __MODPlayerChannel
    _DYNAMIC mdlVolEnv(0 TO 0) AS __MODPlayerEnvelope
    _DYNAMIC mdlPanEnv(0 TO 0) AS __MODPlayerEnvelope
    _DYNAMIC mdlFrqEnv(0 TO 0) AS __MODPlayerEnvelope
    mdlHasEnvelopes AS _BYTE
    sa2ArpList(0 TO 255) AS _UNSIGNED _BYTE
    sa2ArpCmd(0 TO 255) AS _UNSIGNED _BYTE
    radv2 AS __MODPlayerRADv2State
    initialized AS _BYTE
END TYPE

REDIM __MODPlayer_PeriodTable(0 TO 0) AS _UNSIGNED INTEGER ' Amiga period table
REDIM __MODPlayer_SineTable(0 TO 0) AS _UNSIGNED _BYTE ' sine table used for effects
REDIM __MODPlayer_InvertLoopSpeedTable(0 TO 0) AS _UNSIGNED _BYTE ' invert loop speed table for EFx
DIM __MODPlayer_TablesInitialized AS _BYTE

''' @brief Loads a tracker module with optional companion data (e.g. StarTrekker .mod.nt).
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the module file.
''' @param companionBuffer In-memory binary representation of companion data, or empty string.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MODPlayer_LoadWithCompanion (player AS MODPlayer, buffer AS STRING, companionBuffer AS STRING) AS _BYTE

''' @brief Loads a tracker module from a memory buffer, auto-detecting the format across registered loaders.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MODPlayer_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a tracker module from a disk file, auto-detecting format and companion files.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MODPlayer_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE

''' @brief Checks whether a player instance is initialized.
''' @param player The MOD player instance.
''' @return _TRUE if initialized, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsInitialized (player AS MODPlayer) AS _BYTE

''' @brief Initializes a MOD player instance and its software synthesizer.
''' @param player The MOD player instance.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MODPlayer_Initialize (player AS MODPlayer) AS _BYTE

''' @brief Finalizes a MOD player instance, stopping playback and freeing resources.
''' @param player The MOD player instance.
DECLARE SUB MODPlayer_Finalize (player AS MODPlayer)

''' @brief Prepares channels, initializes the audio mixer, and begins song playback.
''' @param player MOD player instance.
DECLARE SUB MODPlayer_Play (player AS MODPlayer)

''' @brief Stops playback and rewinds the loaded song for replay.
''' @param player MOD player instance.
DECLARE SUB MODPlayer_Stop (player AS MODPlayer)

''' @brief Ticks the tracker sequencer and renders audio frames to keep the buffer filled.
''' @param player MOD player instance.
''' @param bufferTimeSecs Target duration of audio buffer in seconds (e.g. 0.05).
DECLARE SUB MODPlayer_Update (player AS MODPlayer, bufferTimeSecs AS SINGLE)

''' @brief Gets the title name of the currently loaded tune.
''' @param player MOD player instance.
''' @return Tune name string.
DECLARE FUNCTION MODPlayer_GetName (player AS MODPlayer) AS STRING

''' @brief Gets the format descriptor or magic tag of the currently loaded tune.
''' @param player The MOD player instance.
''' @return Format string (e.g. "M.K.", "SCRM", "MTM1").
DECLARE FUNCTION MODPlayer_GetType (player AS MODPlayer) AS STRING

''' @brief Gets the format constant of the currently loaded tune.
''' @param player The MOD player instance.
''' @return Format constant (e.g. MODPLAYER_FORMAT_MOD, MODPLAYER_FORMAT_S3M, etc.).
DECLARE FUNCTION MODPlayer_GetFormat (player AS MODPlayer) AS _UNSIGNED INTEGER

''' @brief Checks whether the loaded song uses stereo channel panning.
''' @param player The MOD player instance.
''' @return _TRUE if stereo, _FALSE if mono.
DECLARE FUNCTION MODPlayer_IsStereo (player AS MODPlayer) AS _BYTE

''' @brief Checks whether a song is actively playing.
''' @param player The MOD player instance.
''' @return _TRUE if playing, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsPlaying (player AS MODPlayer) AS _BYTE

''' @brief Pauses or unpauses song playback.
''' @param player The MOD player instance.
''' @param state _TRUE to pause playback, _FALSE to resume.
DECLARE SUB MODPlayer_Pause (player AS MODPlayer, state AS _BYTE)

''' @brief Checks whether song playback is currently paused.
''' @param player The MOD player instance.
''' @return _TRUE if paused, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsPaused (player AS MODPlayer) AS _BYTE

''' @brief Sets continuous song looping mode.
''' @param player The MOD player instance.
''' @param state _TRUE to loop continuously, _FALSE to stop at song end.
DECLARE SUB MODPlayer_Loop (player AS MODPlayer, state AS _BYTE)

''' @brief Checks whether continuous song looping is enabled.
''' @param player The MOD player instance.
''' @return _TRUE if looping is enabled, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsLooping (player AS MODPlayer) AS _BYTE

''' @brief Advances playback position to the next pattern order, wrapping at song end if looping.
''' @param player The MOD player instance.
DECLARE SUB MODPlayer_GoToNextPosition (player AS MODPlayer)

''' @brief Rewinds playback position to the previous pattern order, wrapping if looping.
''' @param player The MOD player instance.
DECLARE SUB MODPlayer_GoToPreviousPosition (player AS MODPlayer)

''' @brief Sets the current pattern order playback position.
''' @param player The MOD player instance.
''' @param position Target order position index (0-based).
DECLARE SUB MODPlayer_SetPosition (player AS MODPlayer, position AS _UNSIGNED INTEGER)

''' @brief Gets the current pattern order playback position index.
''' @param player The MOD player instance.
''' @return Current order position index (0-based).
DECLARE FUNCTION MODPlayer_GetPosition (player AS MODPlayer) AS LONG

''' @brief Gets the total number of pattern orders in the loaded tune.
''' @param player The MOD player instance.
''' @return Total order count.
DECLARE FUNCTION MODPlayer_GetOrders (player AS MODPlayer) AS _UNSIGNED INTEGER

''' @brief Gets the number of rows in a specific pattern.
''' @param player The MOD player instance.
''' @param patternIndex Pattern index (0-based).
''' @return Number of rows in the pattern (0 if invalid pattern index).
DECLARE FUNCTION MODPlayer_GetPatternRows (player AS MODPlayer, patternIndex AS _UNSIGNED INTEGER) AS _UNSIGNED INTEGER

''' @brief Gets the synthesis mode badge caption for a channel.
''' @param player The MOD player instance.
''' @param nChannel Channel index (0-based).
''' @return Badge string: "PCM", "AM ", "FMm", or "FMd".
DECLARE FUNCTION MODPlayer_GetChannelSubtypeCaption (player AS MODPlayer, nChannel AS _UNSIGNED LONG) AS STRING

''' @brief Mutes or unmutes a specific playback channel.
''' @param player The MOD player instance.
''' @param nChannel Channel index (0-based).
''' @param isMuted _TRUE to mute, _FALSE to unmute.
DECLARE SUB MODPlayer_MuteChannel (player AS MODPlayer, nChannel AS LONG, isMuted AS _BYTE)

''' @brief Toggles the mute state of a channel.
''' @param player The MOD player instance.
''' @param nChannel Channel index (0-based).
DECLARE SUB MODPlayer_ToggleChannelMute (player AS MODPlayer, nChannel AS LONG)

''' @brief Checks if a channel is currently muted.
''' @param player The MOD player instance.
''' @param nChannel Channel index (0-based).
''' @return _TRUE if muted, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsChannelMuted (player AS MODPlayer, nChannel AS LONG) AS _BYTE

''' @brief Checks if a channel is currently soloed (unmuted while all other channels are muted).
''' @param player The MOD player instance.
''' @param nChannel Channel index (0-based).
''' @return _TRUE if soloed, _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsChannelSoloed (player AS MODPlayer, nChannel AS LONG) AS _BYTE

''' @brief Solos a channel (mutes all others), or toggles solo off if already soloed.
''' @param player The MOD player instance.
''' @param soloChannel Channel index (0-based).
DECLARE SUB MODPlayer_SoloChannel (player AS MODPlayer, soloChannel AS LONG)

''' @brief Unmutes all channels in the song.
''' @param player The MOD player instance.
DECLARE SUB MODPlayer_UnmuteAllChannels (player AS MODPlayer)

''' @brief Calculates BPM for a Scream Tracker 2 tempo byte (speed and tempo factor).
''' @param speed Ticks per row (high nibble of tempo byte, 1-15).
''' @param tempoMod Tempo modifier (low nibble of tempo byte, 0-15).
''' @return BPM value (clamped between 32 and 255).
DECLARE FUNCTION MODPlayer_CalculateST2BPM (speed AS _UNSIGNED _BYTE, tempoMod AS _UNSIGNED _BYTE) AS _UNSIGNED INTEGER

''' @brief Resolves a companion instrument file path (.nt / .as) for a module path if one exists.
''' @param fileName Path to the module file.
''' @return Path to the companion file, or empty string if none exists.
DECLARE FUNCTION MODPlayer_FindCompanionFile (fileName AS STRING) AS STRING

''' @brief Calculates middle-C playback speed in Hertz for a ProTracker finetune nibble.
''' @param ft Signed finetune nibble (0-15).
''' @return C2 playback speed in Hertz.
DECLARE FUNCTION MODPlayer_GetC2Spd (ft AS _UNSIGNED _BYTE) AS _UNSIGNED LONG

''' @brief Determines if a channel or instrument subtype is an OPL FM synthesizer type.
''' @param subtype Subtype value to test.
''' @return _TRUE if FM type (melody or drum), _FALSE otherwise.
DECLARE FUNCTION MODPlayer_IsFMChannel (subtype AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Sets an 8-bit channel panning position and updates SoftSynth and OPL stereo balances.
''' @param player MOD player instance.
''' @param nChannel Channel index (0-based).
''' @param panning Panning value (0 = left, 128 = center, 255 = right).
DECLARE SUB MODPlayer_SetChannelPanning (player AS MODPlayer, nChannel AS _UNSIGNED LONG, panning AS LONG)

''' @brief Resets all song properties to default values for a clean load state.
''' @param player MOD player instance.
DECLARE SUB MODPlayer_InitializeSong (player AS MODPlayer)

''' @brief Loads the period, sine, and invert loop speed tables into memory for use by the MOD player.
DECLARE SUB MODPlayer_LoadTables ()
