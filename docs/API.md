# QB64 MOD Player Audio API Reference

This document provides the complete API reference for the QB64 MOD Player
audio libraries, including the Core Player, Dedicated Format Loaders, Software
Synthesizer / Sample Mixer, Audio Spectrum Analyzer, Opal OPL2/OPL3 FM
Synthesizer Emulator, and Audio Sample Conversion Utilities.

---

## Table of Contents

- [Core Player API (`MODPlayer.bi` & `MODPlayer.bm`)](#core-player-api-modplayerbi--modplayerbm)
  - [Constants](#modplayer-constants)
  - [Types](#modplayer-types)
  - [Lifecycle Management](#modplayer-lifecycle-management)
  - [Module Loading (Unified Dispatcher)](#module-loading-unified-dispatcher)
  - [Playback Controls](#playback-controls)
  - [Song Information and Navigation](#song-information-and-navigation)
  - [Channel Mute and Solo Controls](#channel-mute-and-solo-controls)
  - [Loader Support Helpers](#loader-support-helpers)
- [Dedicated Format Loaders API (`*Loader.bi`)](#dedicated-format-loaders-api-loaderbi)
  - [ProTracker Loader (`MODLoader.bi`)](#protracker-loader-modloaderbi)
  - [Scream Tracker 3 Loader (`S3MLoader.bi`)](#scream-tracker-3-loader-s3mloaderbi)
  - [MultiTracker Loader (`MTMLoader.bi`)](#multitracker-loader-mtmloaderbi)
  - [Scream Tracker 2 Loader (`STMLoader.bi`)](#scream-tracker-2-loader-stmloaderbi)
  - [Farandole Composer Loader (`FARLoader.bi`)](#farandole-composer-loader-farloaderbi)
  - [Composer 669 Loader (`C669Loader.bi`)](#composer-669-loader-c669loaderbi)
  - [Reality Adlib Tracker Loader (`RADLoader.bi`)](#reality-adlib-tracker-loader-radloaderbi)
  - [UltraTracker Loader (`ULTLoader.bi`)](#ultratracker-loader-ultloaderbi)
  - [Digitrakker Loader (`MDLLoader.bi`)](#digitrakker-loader-mdlloaderbi)
  - [Advanced Music Format Loader (`AMFLoader.bi`)](#advanced-music-format-loader-amfloaderbi)
  - [STMIK Loader (`STXLoader.bi`)](#stmik-loader-stxloaderbi)
  - [Oktalyzer Loader (`OKTLoader.bi`)](#oktalyzer-loader-oktloaderbi)
  - [DSM Loader (`DSMLoader.bi`)](#dsm-loader-dsmloaderbi)
  - [PolyTracker Loader (`PTMLoader.bi`)](#polytracker-loader-ptmloaderbi)
  - [HSC-Tracker Loader (`HSCLoader.bi`)](#hsc-tracker-loader-hscloaderbi)
  - [AMusic Adlib Tracker Loader (`AMDLoader.bi`)](#amusic-adlib-tracker-loader-amdloaderbi)
  - [General Digital Music Loader (`GDMLoader.bi`)](#general-digital-music-loader-gdmloaderbi)
  - [Epic MegaGames MASI Loader (`PSMLoader.bi`)](#epic-megagames-masi-loader-psmloaderbi)
  - [Soundtracker v2.6 / Ice Tracker Loader (`ST26Loader.bi`)](#soundtracker-v26--ice-tracker-loader-st26loaderbi)
  - [SoundFX Loader (`SFXLoader.bi`)](#soundfx-loader-sfxloaderbi)
  - [Surprise! AdLib Tracker Loader (`SA2Loader.bi`)](#surprise-adlib-tracker-loader-sa2loaderbi)
- [Software Synthesizer API (`SoftSynth.bi`)](#software-synthesizer-api-softsynthbi)
  - [Constants](#softsynth-constants)
  - [Types](#softsynth-types)
  - [Lifecycle Management](#softsynth-lifecycle-management)
  - [Audio Buffer and Playback Control](#softsynth-audio-buffer-and-playback-control)
  - [Voice Parameter Controls](#softsynth-voice-parameter-controls)
  - [Sound Frame Peeking and Poking](#softsynth-sound-frame-peeking-and-poking)
- [Audio Spectrum Analyzer API (`AudioAnalyzer.bi`)](#audio-spectrum-analyzer-api-audioanalyzerbi)
  - [Constants](#audioanalyzer-constants)
  - [Types](#audioanalyzer-types)
  - [Lifecycle and Calculation](#audioanalyzer-lifecycle-and-calculation)
  - [Metric Getters](#audioanalyzer-metric-getters)
- [Opal OPL2/OPL3 Emulator API (`Opal.bi`)](#opal-opl2opl3-emulator-api-opalbi)
  - [Constants](#opal-constants)
  - [Types](#opal-types)
  - [Lifecycle Management](#opal-lifecycle-management)
  - [Register Programming and I/O](#opal-register-programming-and-io)
  - [Audio Generation](#opal-audio-generation)
- [Audio Conversion API (`AudioConv.bi`)](#audio-conversion-api-audioconvbi)
  - [Sample Format In-Place Conversion](#sample-format-in-place-conversion)
  - [Dual Mono to Stereo Interleaving](#dual-mono-to-stereo-interleaving)
  - [ADPCM Sample Decompression](#adpcm-sample-decompression)

---

<a name="core-player-api-modplayerbi"></a>
## Core Player API (`MODPlayer.bi` & `MODPlayer.bm`)

Include headers:

```vb
'$INCLUDE:'source/audio/MODPlayer.bi'
'$INCLUDE:'source/audio/MODPlayer.bm'
```

### MODPlayer Constants

#### Format Constants

Format identifiers stored in `player.song.format` and returned by `MODPlayer_GetFormat`:

```vb
CONST MODPLAYER_FORMAT_NONE~% = 0~% ' Uninitialized / unknown format
CONST MODPLAYER_FORMAT_MOD~%  = 1~% ' ProTracker / NoiseTracker / SoundTracker / FastTracker 1 (.MOD, .STK, .M15)
CONST MODPLAYER_FORMAT_STM~%  = 2~% ' Scream Tracker 2 (.STM)
CONST MODPLAYER_FORMAT_S3M~%  = 3~% ' Scream Tracker 3 (.S3M)
CONST MODPLAYER_FORMAT_669~%  = 4~% ' Composer 669 / Extended 669 (.669)
CONST MODPLAYER_FORMAT_MTM~%  = 5~% ' MultiTracker Module (.MTM)
CONST MODPLAYER_FORMAT_FAR~%  = 6~% ' Farandole Composer (.FAR)
CONST MODPLAYER_FORMAT_RAD~%  = 7~% ' Reality Adlib Tracker v1.0 / v2.1 (.RAD)
CONST MODPLAYER_FORMAT_ULT~%  = 8~% ' UltraTracker (.ULT)
CONST MODPLAYER_FORMAT_MDL~%  = 9~% ' Digitrakker (.MDL)
CONST MODPLAYER_FORMAT_AMF~%  = 10~% ' Advanced Music Format (.AMF / DSMI / Asylum)
CONST MODPLAYER_FORMAT_STX~%  = 11~% ' STMIK (.STX)
CONST MODPLAYER_FORMAT_OKT~%  = 12~% ' Oktalyzer (.OKT / .OKTA)
CONST MODPLAYER_FORMAT_DSM~%  = 13~% ' DSIK RIFF/DSMF & Dynamic Studio (.DSM)
CONST MODPLAYER_FORMAT_PTM~%  = 14~% ' PolyTracker 2.03 (.PTM)
CONST MODPLAYER_FORMAT_HSC~%  = 15~% ' HSC-Tracker OPL2 (.HSC)
CONST MODPLAYER_FORMAT_AMD~%  = 16~% ' AMusic Adlib Tracker OPL2 (.AMD)
CONST MODPLAYER_FORMAT_GDM~%  = 17~% ' General Digital Music v1.0 (.GDM)
CONST MODPLAYER_FORMAT_PSM~%  = 18~% ' Epic MegaGames MASI / Sinaria / MASI 16 (.PSM)
CONST MODPLAYER_FORMAT_ST26~% = 19~% ' Soundtracker v2.6 / Ice Tracker (.ST26 / .ICE)
CONST MODPLAYER_FORMAT_SFX~%  = 20~% ' SoundFX v1.3 / v2.0 (.SFX)
CONST MODPLAYER_FORMAT_SA2~%  = 21~% ' Surprise! AdLib Tracker v1-v9 (.SA2 / .SAT)
```

### MODPlayer Types

```vb
TYPE __MODPlayerNote
    note AS _UNSIGNED _BYTE
    instrument AS _UNSIGNED INTEGER
    volume AS _UNSIGNED _BYTE
    effect(0 TO 1) AS _UNSIGNED _BYTE ' 0 = primary, 1 = secondary (dual-effect formats)
    operand(0 TO 1) AS _UNSIGNED _BYTE ' 0 = primary, 1 = secondary
END TYPE

TYPE __MODPlayerPattern
    rows AS _UNSIGNED INTEGER
    _DYNAMIC note(0 TO 0, 0 TO 0) AS __MODPlayerNote
END TYPE

TYPE MODPlayer
    song AS __MODPlayerSong
    synth AS SoftSynth
    opl AS Opal
    _DYNAMIC order(0 TO 0) AS _UNSIGNED INTEGER
    _DYNAMIC pattern(0 TO 0) AS __MODPlayerPattern
    _DYNAMIC instrument(0 TO 0) AS __MODPlayerInstrument
    _DYNAMIC channel(0 TO 0) AS __MODPlayerChannel
    initialized AS _BYTE
END TYPE
```

### MODPlayer Lifecycle Management

#### `MODPlayer_Initialize`

```vb
FUNCTION MODPlayer_Initialize (player AS MODPlayer) AS _BYTE
```

- **Description**: Initializes an instance of the MOD player, ensuring shared
  lookup tables are ready, resetting song properties, and initializing the
  underlying software synthesizer context.
- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` on success; `_FALSE` on failure.

#### `MODPlayer_Finalize`

```vb
SUB MODPlayer_Finalize (player AS MODPlayer)
```

- **Description**: Stops active playback, releases voices and mixer buffers in
  the software synthesizer, and resets the player context.
- **Parameters**:
  - `player`: Target MOD player instance.

#### `MODPlayer_IsInitialized`

```vb
FUNCTION MODPlayer_IsInitialized (player AS MODPlayer) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` if initialized; `_FALSE` otherwise.

---

### Module Loading (Unified Dispatcher)

#### `MODPlayer_LoadFromDisk`

```vb
FUNCTION MODPlayer_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
```

- **Description**: Loads and parses a tracker module file from disk.
  Automatically identifies the file format across all registered loaders
  (FAR, S3M, MTM, STX, STM, 669, RAD v1.0/v2.1, ULT, MDL, AMF, OKT, DSM, PTM,
  GDM, PSM, AMD, ST26, SFX, SA2, MOD including Mod's Grave `.WOW`, and HSC
  strictly last), auto-detects any
  StarTrekker companion instrument files (`.mod.nt`, `.nt`, `.as`), and
  delegates parsing to the appropriate format loader.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
- **Returns**: `_TRUE` (-1) if successfully loaded; `_FALSE` (0) otherwise.

#### `MODPlayer_LoadFromMemory`

```vb
FUNCTION MODPlayer_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Description**: Parses a tracker module from an in-memory binary string.
  Automatically tries registered loaders (FAR, S3M, MTM, STX, STM, 669,
  RAD v1.0/v2.1, ULT, MDL, AMF, OKT, DSM, PTM, GDM, PSM, AMD, ST26, SFX, SA2,
  MOD, HSC) in sequence.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` (-1) on success; `_FALSE` (0) on failure.

#### `MODPlayer_LoadWithCompanion`

```vb
FUNCTION MODPlayer_LoadWithCompanion (player AS MODPlayer, _
    buffer AS STRING, companionBuffer AS STRING) AS _BYTE
```

- **Description**: Parses a tracker module from an in-memory binary string with
  optional companion data (such as StarTrekker `.mod.nt` / `.as` AM synth files).
- **Parameters**:
  - `player`: Target MOD player instance.
  - `buffer`: In-memory binary representation of the module file.
  - `companionBuffer`: In-memory companion file data, or empty string.
- **Returns**: `_TRUE` (-1) on success; `_FALSE` (0) on failure.

---

### Playback Controls

#### `MODPlayer_Play`

```vb
SUB MODPlayer_Play (player AS MODPlayer)
```

- **Description**: Starts or resumes song playback from the current position.
- **Parameters**:
  - `player`: Target MOD player instance.

#### `MODPlayer_Stop`

```vb
SUB MODPlayer_Stop (player AS MODPlayer)
```

- **Description**: Stops song playback, resets voice outputs, and rewinds
  position to the beginning (order 0, row 0).
- **Parameters**:
  - `player`: Target MOD player instance.

#### `MODPlayer_Pause`

```vb
SUB MODPlayer_Pause (player AS MODPlayer, state AS _BYTE)
```

- **Description**: Sets the pause state of the player.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `state`: Pass `_TRUE` to pause playback, or `_FALSE` to unpause.

#### `MODPlayer_IsPlaying`

```vb
FUNCTION MODPlayer_IsPlaying (player AS MODPlayer) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` if playback is currently active; `_FALSE` otherwise.

#### `MODPlayer_IsPaused`

```vb
FUNCTION MODPlayer_IsPaused (player AS MODPlayer) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` if the player is currently paused; `_FALSE` otherwise.

#### `MODPlayer_Loop`

```vb
SUB MODPlayer_Loop (player AS MODPlayer, state AS _BYTE)
```

- **Description**: Enables or disables song-level looping when reaching the end
  of the order list.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `state`: `_TRUE` to enable looping; `_FALSE` to stop at end of song.

#### `MODPlayer_IsLooping`

```vb
FUNCTION MODPlayer_IsLooping (player AS MODPlayer) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` if song looping is active; `_FALSE` otherwise.

#### `MODPlayer_Update`

```vb
SUB MODPlayer_Update (player AS MODPlayer, bufferTimeSecs AS SINGLE)
```

- **Description**: Drives tracker tick sequencing and generates PCM audio
  frames to keep the hardware audio pipe filled. Call this periodically within
  your main application loop (e.g. 60 Hz).
- **Parameters**:
  - `player`: Target MOD player instance.
  - `bufferTimeSecs`: Desired buffered audio length in seconds (e.g. `0.05` for
    50 ms).

---

### Song Information and Navigation

#### `MODPlayer_GetName`

```vb
FUNCTION MODPlayer_GetName (player AS MODPlayer) AS STRING
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: The song title or caption string extracted from the module
  header.

#### `MODPlayer_GetType`

```vb
FUNCTION MODPlayer_GetType (player AS MODPlayer) AS STRING
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: The detected format identifier or subtype string (e.g.
  `"M.K."`, `"SCRM"`, `"MTM1"`, `"4CHN"`).

#### `MODPlayer_GetFormat`

```vb
FUNCTION MODPlayer_GetFormat (player AS MODPlayer) AS _UNSIGNED INTEGER
```

- **Description**: Returns the format constant of the currently loaded tune.
- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: Format constant (e.g. `MODPLAYER_FORMAT_MOD`, `MODPLAYER_FORMAT_S3M`,
  `MODPLAYER_FORMAT_MDL`, etc.), or `MODPLAYER_FORMAT_NONE` if uninitialized.

#### `MODPlayer_IsStereo`

```vb
FUNCTION MODPlayer_IsStereo (player AS MODPlayer) AS _BYTE
```

- **Description**: Checks whether the loaded song uses stereo channel panning.
- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` if stereo; `_FALSE` if mono.

#### `MODPlayer_GetChannelSubtypeCaption`

<!-- markdownlint-disable MD013 -->
```vb
FUNCTION MODPlayer_GetChannelSubtypeCaption (player AS MODPlayer, nChannel AS _UNSIGNED LONG) AS STRING
```
<!-- markdownlint-enable MD013 -->

- **Description**: Returns a short display badge for a channel's active synthesis mode.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `nChannel`: Channel index (0-based).
- **Returns**: Badge string (`"PCM"`, `"AM"`, `"FMm"`, or `"FMd"`), or empty string if `nChannel` is out of range.

#### `MODPlayer_GetPosition`

```vb
FUNCTION MODPlayer_GetPosition (player AS MODPlayer) AS LONG
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: Current 0-based order playback position index.

#### `MODPlayer_GetOrders`

```vb
FUNCTION MODPlayer_GetOrders (player AS MODPlayer) AS _UNSIGNED INTEGER
```

- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: Total number of orders in the song sequence table.

#### `MODPlayer_GetPatternRows`

```vb
FUNCTION MODPlayer_GetPatternRows (player AS MODPlayer, _
    patternIndex AS _UNSIGNED INTEGER) AS _UNSIGNED INTEGER
```

- **Parameters**:
  - `player`: Target MOD player instance.
  - `patternIndex`: 0-based pattern index.
- **Returns**: Total number of rows in the pattern, or 0 if `patternIndex` is
  invalid.

#### `MODPlayer_SetPosition`

```vb
SUB MODPlayer_SetPosition (player AS MODPlayer, position AS _UNSIGNED INTEGER)
```

- **Description**: Jumps playback directly to the specified 0-based order index.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `position`: Target order index (clamped to available orders).

#### `MODPlayer_GoToNextPosition`

```vb
SUB MODPlayer_GoToNextPosition (player AS MODPlayer)
```

- **Description**: Advances playback immediately to the next order in sequence.
- **Parameters**:
  - `player`: Target MOD player instance.

#### `MODPlayer_GoToPreviousPosition`

```vb
SUB MODPlayer_GoToPreviousPosition (player AS MODPlayer)
```

- **Description**: Rewinds playback immediately to the preceding order in
  sequence.
- **Parameters**:
  - `player`: Target MOD player instance.

---

### Channel Mute and Solo Controls

#### `MODPlayer_MuteChannel`

```vb
SUB MODPlayer_MuteChannel (player AS MODPlayer, nChannel AS LONG, isMuted AS _BYTE)
```

- **Description**: Sets the mute state of a channel. Immediately attenuates the
  channel's volume output to zero (for PCM, AM synth, and OPL2 FM channels) when
  muted, or restores channel playback volume when unmuted.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `nChannel`: Channel index (0-based).
  - `isMuted`: `_TRUE` to mute, `_FALSE` to unmute.

#### `MODPlayer_ToggleChannelMute`

```vb
SUB MODPlayer_ToggleChannelMute (player AS MODPlayer, nChannel AS LONG)
```

- **Description**: Inverts the current mute state of the specified channel.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `nChannel`: Channel index (0-based).

#### `MODPlayer_IsChannelMuted`

```vb
FUNCTION MODPlayer_IsChannelMuted (player AS MODPlayer, nChannel AS LONG) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
  - `nChannel`: Channel index (0-based).
- **Returns**: `_TRUE` if the channel is currently muted; `_FALSE` otherwise.

#### `MODPlayer_SoloChannel`

```vb
SUB MODPlayer_SoloChannel (player AS MODPlayer, soloChannel AS LONG)
```

- **Description**: Solos the specified channel by muting all other channels while
  unmuting the selected channel. If the target channel is already soloed, calling
  this again toggles solo off and unmutes all channels.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `soloChannel`: Channel index (0-based) to solo.

#### `MODPlayer_IsChannelSoloed`

```vb
FUNCTION MODPlayer_IsChannelSoloed (player AS MODPlayer, nChannel AS LONG) AS _BYTE
```

- **Parameters**:
  - `player`: Target MOD player instance.
  - `nChannel`: Channel index (0-based).
- **Returns**: `_TRUE` if the channel is unmuted and every other channel in the
  song is muted; `_FALSE` otherwise.

#### `MODPlayer_UnmuteAllChannels`

```vb
SUB MODPlayer_UnmuteAllChannels (player AS MODPlayer)
```

- **Description**: Unmutes all channels in the currently loaded tune.
- **Parameters**:
  - `player`: Target MOD player instance.

---

### Loader Support Helpers

Shared helper routines used by format loaders and audio integration code.

#### `MODPlayer_CalculateST2BPM`

<!-- markdownlint-disable MD013 -->
```vb
FUNCTION MODPlayer_CalculateST2BPM (speed AS _UNSIGNED _BYTE, tempoMod AS _UNSIGNED _BYTE) AS _UNSIGNED INTEGER
```
<!-- markdownlint-enable MD013 -->

- **Description**: Calculates BPM for a Scream Tracker 2 tempo byte (speed and
  tempo factor).
- **Parameters**:
  - `speed`: Ticks per row (high nibble of tempo byte, `1-15`).
  - `tempoMod`: Tempo modifier (low nibble of tempo byte, `0-15`).
- **Returns**: BPM value (clamped between `32` and `255`).

#### `MODPlayer_FindCompanionFile`

```vb
FUNCTION MODPlayer_FindCompanionFile (fileName AS STRING) AS STRING
```

- **Description**: Resolves a companion instrument file path (`.nt` / `.as`)
  for a module path if one exists.
- **Parameters**:
  - `fileName`: Path to the module file.
- **Returns**: Path to the companion file, or an empty string if none exists.

#### `MODPlayer_GetC2Spd`

```vb
FUNCTION MODPlayer_GetC2Spd (ft AS _UNSIGNED _BYTE) AS _UNSIGNED LONG
```

- **Description**: Calculates middle-C playback speed in Hertz for a ProTracker
  finetune nibble.
- **Parameters**:
  - `ft`: Signed finetune nibble (`0-15`).
- **Returns**: C2 playback speed in Hertz.

#### `MODPlayer_IsFMChannel`

```vb
FUNCTION MODPlayer_IsFMChannel (subtype AS _UNSIGNED _BYTE) AS _BYTE
```

- **Description**: Determines whether a channel or instrument subtype is an OPL
  FM synthesizer type.
- **Parameters**:
  - `subtype`: Subtype value to test.
- **Returns**: `_TRUE` if FM type (melody or drum); `_FALSE` otherwise.

#### `MODPlayer_SetChannelPanning`

<!-- markdownlint-disable MD013 -->
```vb
SUB MODPlayer_SetChannelPanning (player AS MODPlayer, nChannel AS _UNSIGNED LONG, panning AS LONG)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Sets an 8-bit channel panning position and updates SoftSynth
  and OPL stereo balances.
- **Parameters**:
  - `player`: MOD player instance.
  - `nChannel`: Channel index (0-based).
  - `panning`: Panning value (`0` = left, `128` = center, `255` = right).

#### `MODPlayer_InitializeSong`

```vb
SUB MODPlayer_InitializeSong (player AS MODPlayer)
```

- **Description**: Resets all song properties to default values for a clean
  load state.
- **Parameters**:
  - `player`: MOD player instance.

#### `MODPlayer_LoadTables`

```vb
SUB MODPlayer_LoadTables ()
```

- **Description**: Loads the period, sine, and invert loop speed tables into
  memory for use by the MOD player.

---

## Dedicated Format Loaders API (`*Loader.bi`)

Each loader can be called directly when the format is known ahead of time or
when building custom loader dispatch pipelines.

### ProTracker Loader (`MODLoader.bi`)

```vb
FUNCTION MODLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION MODLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
FUNCTION MODLoader_LoadWithCompanion (player AS MODPlayer, _
    buffer AS STRING, companionBuffer AS STRING) AS _BYTE
```

- **Supported Formats**: ProTracker, SoundTracker, NoiseTracker, StarTrekker,
  FastTracker MOD variants (.MOD, .STK, .M15; 1 to 99 channels, 15 or 31 samples,
  FLT8, EXO4, EXO8, etc.) with StarTrekker 1.2/1.3 and AudioSculpture synthesized AM
  instrument companion files.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file (companion files automatically detected).
  - `buffer`: In-memory binary representation of the module file.
  - `companionBuffer`: In-memory companion file data, or empty string.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Scream Tracker 3 Loader (`S3MLoader.bi`)

```vb
FUNCTION S3MLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION S3MLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Scream Tracker 3 (`SCRM` signature) modules with
  mono/stereo panning, variable sample rates, uncompressed 8-bit PCM or
  ADPCM-4 samples, and AdLib OPL2/OPL3 FM melody and percussion instruments.
- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### MultiTracker Loader (`MTMLoader.bi`)

```vb
FUNCTION MTMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION MTMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: MultiTracker Module (`MTM` signature) files with track
  sequencing matrices and 8-bit PCM samples.
- **Parameters**:
  - `player`: Target MOD player instance.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Scream Tracker 2 Loader (`STMLoader.bi`)

```vb
FUNCTION STMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION STMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Scream Tracker 2 (`!Scream!` and compatible) modules
  with 4 channels, 31 instruments, signed 8-bit PCM samples, ST2 tempo timing,
  and ST2 effect commands.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Farandole Composer Loader (`FARLoader.bi`)

```vb
FUNCTION FARLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION FARLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Farandole Composer (`FAR\xFE` signature) modules with up
  to 16 channels, variable rows per pattern, custom tempo, channel panning, and
  8-bit signed PCM samples.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Composer 669 Loader (`C669Loader.bi`)

```vb
FUNCTION C669Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION C669Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Composer 669 (`if` signature) and Extended UNIS 669 (`JN` signature)
  modules with 8 channels, 64 rows per pattern, up to 64 samples (8-bit unsigned PCM),
  per-pattern tempo lists, break lengths, and standard/extended 669 effect commands.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Reality Adlib Tracker Loader (`RADLoader.bi`)

```vb
FUNCTION RADLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION RADLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Reality Adlib Tracker v1.0 (`RAD by REALiTY!!`, version `0x10`, subtype `"RAD1"`) and
  v2.1 (version `0x21`, subtype `"RAD2"`) modules:
  - **v1.0**: 9 OPL2 melody channels, 64 rows per pattern, up to 31 HSC 2-operator instruments, order lists up to 128
    entries, slow-timer (~18.2 Hz) and standard (50 Hz) timing, and standard effects.
  - **v2.1**: OPL3 18-channel/36-operator synthesis with true 4-op (`alg` 2/3) and dual 2-op (`alg` 4-6) modes,
    per-half panning, detune, up to 127 named instruments (skipping MIDI `alg` 7), custom BPM (46-300) or slow-timer
    (18 Hz), sparse tracks (0-99) unpacked for UI display, instrument riffs (`I`/`M`/`V`/`U`), and channel riffs
    (`R`/`T`). Runs via buffered OPL3 register writes (`Opal_WriteBuffered`) matching Shayde/Reality's `player20.hpp`.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### UltraTracker Loader (`ULTLoader.bi`)

```vb
FUNCTION ULTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION ULTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: UltraTracker (`MAS_UTrack_V001` through `MAS_UTrack_V004`) modules with
  song subtype `"ULT1"` through `"ULT4"`, 1 to 32 channels, 64 rows per pattern, up to 64 samples
  (8-bit and 16-bit signed PCM), per-channel panning tables, RLE track unpacking, and dual-effect
  command translation.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Digitrakker Loader (`MDLLoader.bi`)

```vb
FUNCTION MDLLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION MDLLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Digitrakker (`DMDL` signature) modules across versions `0x00` (v0.0 / v2.0),
  `0x10` (v1.0 / v2.9 / v3.0 early), and `0x11` (v1.1 / v3.0+) with song subtypes `"MDL0"`, `"MDL1"`, and `"MDL2"`.
  Supports 4 to 32 channels, variable pattern lengths (1 to 256 rows), 8-bit and 16-bit signed PCM samples,
  entropy-coded Huffman delta sample decompression (packing methods 1 and 2), multi-sample instruments with note split maps,
  forward and bidirectional (ping-pong) looping, and dual-effect command translation.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### Advanced Music Format Loader (`AMFLoader.bi`)

```vb
FUNCTION AMFLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION AMFLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Otto Chrons' Advanced Music Format (DSMI / DMP `.AMF` across revisions `v1.0` through `v1.4`, signatures `AMF\x01` and `AMF\x08` through `AMF\x0E`) and Asylum Music Format (`ASYLUM Music Format V1.0\0`). Supports 1 to 32 channels, track matrix mapping, per-channel panning, variable pattern rows (up to 256 rows in v1.4), 8-bit unsigned and signed PCM audio samples, and tracker effect translation.
- **Parameters**:
  - `player`: Target MOD player instance.
  - `fileName`: Path to the module file.
  - `buffer`: In-memory binary representation of the module file.
- **Returns**: `_TRUE` on successful parse; `_FALSE` if incompatible or invalid.

### STMIK Loader (`STXLoader.bi`)

```vb
FUNCTION STXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION STXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Scream Tracker Music Interface Kit (STMIK 0.2 / STM2STX 1.0 & 1.1 / `BMOD2STM`) `.STX` modules with `"!Scream!"` or `"BMOD2STM"` header signature and `"SCRM"` marker. Uses S3M semantics with ST3.00 volume slides and broken-1.0 pattern length detection.

### Oktalyzer Loader (`OKTLoader.bi`)

```vb
FUNCTION OKTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION OKTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Amiga Oktalyzer (`OKTASONG`) `.OKT` / `.OKTA` IFF modules supporting 4 to 8 channels, 7-bit and 8-bit signed PCM samples, dynamic `PBOD` row counts, OKT arpeggios (`10`/`11`/`12`), note slides (`13`/`17`/`21`/`30`), and volume/fine-volume commands (`31`).

### DSM Loader (`DSMLoader.bi`)

```vb
FUNCTION DSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION DSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Both Digital Sound Interface Kit (`RIFF`/`DSMF` and alternate `DSMF` header) and Dynamic Studio (`DSm\x1A` v0x20) `.DSM` modules with 8/16-bit PCM, delta/unsigned/signed decoding, surround panning, and format-specific effects.

### PolyTracker Loader (`PTMLoader.bi`)

```vb
FUNCTION PTMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION PTMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: PolyTracker 2.03 (`PTMF`) `.PTM` modules with 1 to 32 channels, 8/16-bit byte-delta PCM samples, bidirectional loops, non-linear PTM volume curve, note slides with optional retrigger (`0x13`-`0x16`), and sample reversal (`0x17`).

### HSC-Tracker Loader (`HSCLoader.bi`)

```vb
FUNCTION HSCLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION HSCLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: HSC-Tracker `.HSC` 9-channel OPL2 FM modules (up to 50 patterns, 128 instruments with KSL correction and signed finetune, fixed 18.2 Hz timer, 6-voice rhythm mode, fade-in `0x03`, carrier/modulator/instrument volume, feedback, and manual slides). Because HSC has no magic header, strict size/order/cell validation is applied and the unified dispatcher probes it strictly last.

### AMusic Adlib Tracker Loader (`AMDLoader.bi`)

```vb
FUNCTION AMDLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION AMDLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: AMusic Adlib Tracker `.AMD` 9-channel OPL2 FM modules in both unpacked (`0x10`) and packed-track (`0x11`) forms (`<o\xEFQU\xEERoR` / `MaDoKaN96`), 26 instruments, decimal effect translation, `convvol[64]` scaling, rhythm/tremolo/vibrato depth toggles, and tempo/speed control.

### General Digital Music Loader (`GDMLoader.bi`)

```vb
FUNCTION GDMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION GDMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: General Digital Music v1.0 (`GDM\xFE` / `GMFS`) `.GDM` modules with 2-pass channel detection, dual effects per cell, unsigned 8/16-bit PCM samples, and `2GDM` extended/fine effect translation using S3M semantics.

### Epic MegaGames MASI Loader (`PSMLoader.bi`)

```vb
FUNCTION PSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION PSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Both IFF `"PSM "` (Epic MegaGames MASI & Sinaria, with 4x Epic effect scaling and `fxp >> 4` fix for `0x10`) and classic `"PSM\xFE"` (MASI 16 with sample deduplication, bidirectional loops, and dual-effect commands `16`/`17`/`22`/`23`) `.PSM` modules using 8-bit delta PCM.

### Soundtracker v2.6 / Ice Tracker Loader (`ST26Loader.bi`)

```vb
FUNCTION ST26Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION ST26Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Soundtracker v2.6 (`MTN\0`) and Ice Tracker (`IT10`) 4-channel modules with independent per-channel 64-row track orders and alternating even/odd row Ice Speed (`Fxy` with both nibbles non-zero; `Fx0` treated as speed `x`).

### SoundFX Loader (`SFXLoader.bi`)

```vb
FUNCTION SFXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION SFXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Amiga SoundFX v1.3 (15 samples) and v2.0 (31 samples) 4-channel `.SFX` modules with `delay`-derived BPM, byte loop starts / word loop lengths, and native `5xx`/`6xx` instrument-relative volume offset and `7xx`/`8xx` 2-unit/tick period slides.

### Surprise! AdLib Tracker Loader (`SA2Loader.bi`)

```vb
FUNCTION SA2Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
FUNCTION SA2Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE
```

- **Supported Formats**: Surprise! AdLib Tracker (`SAdT`) versions 1 through 9 (`.SA2`, `.SAT`) 9-channel OPL2 FM modules, supporting v1-v6 5-byte patterns with CPS-to-BPM conversion, v7 3-byte interleaved patterns, v8/v9 track-major patterns with `trackord` table, v9 active channel mask, quoted title extraction, special arpeggio list/commands, and carrier/modulator volume control (`Cxx`).

---

## Software Synthesizer API (`SoftSynth.bi`)

Include header:

```vb
'$INCLUDE:'source/audio/SoftSynth.bi'
```

### SoftSynth Constants

```vb
CONST SOFTSYNTH_VOICE_NO_SOUND = -1
CONST SOFTSYNTH_VOICE_PLAY_FORWARD = 0
CONST SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP = 1
CONST SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP = 2
CONST SOFTSYNTH_VOICE_VOLUME_MAX! = 1!
CONST SOFTSYNTH_VOICE_VOLUME_MIN! = 0!
CONST SOFTSYNTH_VOICE_PAN_LEFT! = -1!
CONST SOFTSYNTH_VOICE_PAN_RIGHT! = 1!
CONST SOFTSYNTH_VOICE_PAN_CENTER! = 0!
CONST SOFTSYNTH_GLOBAL_VOLUME_MAX! = 1!
CONST SOFTSYNTH_MASTER_VOLUME_MAX! = 1!
CONST SOFTSYNTH_SOUND_BUFFER_CHANNELS = 2 ' Stereo output
CONST SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE = _SIZE_OF_SINGLE ' 4 bytes (SINGLE)
CONST SOFTSYNTH_SOUND_BUFFER_FRAME_SIZE = SOFTSYNTH_SOUND_BUFFER_SAMPLE_SIZE * SOFTSYNTH_SOUND_BUFFER_CHANNELS
CONST SOFTSYNTH_SOUND_BUFFER_TIME_DEFAULT! = 0.05! ' 50 ms default refill
```

### SoftSynth Types

```vb
TYPE SoftSynth
    _DYNAMIC sounds(0 TO 0) AS __SoftSynthSound
    _DYNAMIC voices(0 TO 0) AS __SoftSynthVoice
    sampleRate AS _UNSIGNED LONG
    activeVoices AS _UNSIGNED LONG
    globalVolume AS SINGLE
    totalSounds AS LONG
    totalVoices AS LONG
    initialized AS _BYTE
    soundBufferFrames AS _UNSIGNED LONG
    soundBufferSamples AS _UNSIGNED LONG
    soundBufferBytes AS _UNSIGNED LONG
    soundMasterVolume AS SINGLE
    soundHandle AS LONG
    _DYNAMIC soundBuffer(0 TO 0) AS SINGLE
END TYPE
```

### SoftSynth Lifecycle Management

#### `SoftSynth_Initialize`

```vb
FUNCTION SoftSynth_Initialize (ctx AS SoftSynth) AS _BYTE
```

- **Description**: Initializes an instance of the software synthesizer, opens
  the hardware sound pipe (`_SNDOPENRAW`), and allocates mix buffers.
- **Returns**: `_TRUE` on success; `_FALSE` on failure.

#### `SoftSynth_Finalize`

```vb
SUB SoftSynth_Finalize (ctx AS SoftSynth)
```

- **Description**: Closes sound handles, unbinds voices, frees sample memory,
  and resets the context.

#### `SoftSynth_IsInitialized`

```vb
FUNCTION SoftSynth_IsInitialized (ctx AS SoftSynth) AS _BYTE
```

- **Returns**: `_TRUE` if the context has been initialized; `_FALSE` otherwise.

#### `SoftSynth_ClosePipe`

```vb
SUB SoftSynth_ClosePipe (ctx AS SoftSynth)
```

- **Description**: Finishes queued audio and closes the current output pipe.
- **Parameters**:
  - `ctx`: Synthesizer context.

#### `SoftSynth_ReleaseSounds`

```vb
SUB SoftSynth_ReleaseSounds (ctx AS SoftSynth)
```

- **Description**: Releases the sample data belonging to the previous song.
- **Parameters**:
  - `ctx`: Synthesizer context.

---

### SoftSynth Audio Buffer and Playback Control

#### `SoftSynth_ConvertBytesToFrames`

<!-- markdownlint-disable MD013 -->
```vb
FUNCTION SoftSynth_ConvertBytesToFrames (bytes AS _UNSIGNED LONG, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE) AS _UNSIGNED LONG
```
<!-- markdownlint-enable MD013 -->

- **Description**: Converts a raw PCM byte count into an audio frame count.
- **Parameters**:
  - `bytes`: Total byte length of the sample buffer.
  - `bytesPerSample`: Bytes per sample (e.g. 1 for 8-bit, 2 for 16-bit).
  - `channels`: Channel count per frame (e.g. 1 for mono, 2 for stereo).
- **Returns**: Frame count, or `0` if `bytesPerSample` or `channels` is `0`.

#### `SoftSynth_LoadSound`

<!-- markdownlint-disable MD013 -->
```vb
SUB SoftSynth_LoadSound (ctx AS SoftSynth, snd AS LONG, buffer AS STRING, bytesPerSample AS _UNSIGNED _BYTE, channels AS _UNSIGNED _BYTE)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Loads raw PCM sample data into a sound slot. Automatically
  converts 8-bit/16-bit signed PCM data into mono single-precision float frames.
- **Parameters**:
  - `ctx`: Synthesizer context.
  - `snd`: Sound slot index (0-based).
  - `buffer`: Raw PCM sample byte string.
  - `bytesPerSample`: Frame byte depth (1 for S8, 2 for S16).
  - `channels`: Channels in input data (1 for mono, 2 for stereo interleaved).

#### `SoftSynth_PlayVoice`

<!-- markdownlint-disable MD013 -->
```vb
SUB SoftSynth_PlayVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, position AS _UNSIGNED LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Binds a sound to a voice and begins playback.
- **Parameters**:
  - `voice`: Target voice index (0-based).
  - `snd`: Sound slot index to play.
  - `position`: Initial frame position to start playing from.
  - `mode`: `SOFTSYNTH_VOICE_PLAY_FORWARD`,
    `SOFTSYNTH_VOICE_PLAY_FORWARD_LOOP`, or
    `SOFTSYNTH_VOICE_PLAY_BIDIRECTIONAL_LOOP`.
  - `startPosition`: Loop restart frame boundary (or playback start).
  - `endPosition`: Loop ending frame boundary.

#### `SoftSynth_StopVoice`

```vb
SUB SoftSynth_StopVoice (ctx AS SoftSynth, voice AS _UNSIGNED LONG)
```

- **Description**: Immediately stops and silences the specified voice.

#### `SoftSynth_QueueVoiceLoop`

<!-- markdownlint-disable MD013 -->
```vb
SUB SoftSynth_QueueVoiceLoop (ctx AS SoftSynth, voice AS _UNSIGNED LONG, snd AS LONG, mode AS LONG, startPosition AS _UNSIGNED LONG, endPosition AS _UNSIGNED LONG)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Queues a sound and loop range to take effect on the next
  loop or sample end (Amiga Paula sample swap).
- **Parameters**:
  - `ctx`: Synthesizer context.
  - `voice`: Voice index (0-based).
  - `snd`: Next sound slot index, or `SOFTSYNTH_VOICE_NO_SOUND` to stop when
    the current cycle finishes.
  - `mode`: Next loop mode.
  - `startPosition`: Next loop start position in sample frames.
  - `endPosition`: Next loop end position in sample frames.

#### `SoftSynth_ResizeBuffer`

```vb
SUB SoftSynth_ResizeBuffer (ctx AS SoftSynth, frames AS _UNSIGNED LONG)
```

- **Description**: Ensures the stereo mix buffer fits the requested frame count
  and refreshes its cached `_MEM` view on resize.
- **Parameters**:
  - `ctx`: Synthesizer context.
  - `frames`: Number of stereo frames required in the buffer.

#### `SoftSynth_Render`

```vb
SUB SoftSynth_Render (ctx AS SoftSynth, frames AS _UNSIGNED LONG)
```

- **Description**: Renders PCM audio frames from all active voices into the
  internal mix buffer without pushing to the QB64 hardware sound pipe.

#### `SoftSynth_PushAudio`

```vb
SUB SoftSynth_PushAudio (ctx AS SoftSynth)
```

- **Description**: Streams the rendered audio samples currently in the internal
  mix buffer to the QB64 raw sound pipe (`_SNDRAWBATCH`).

#### `SoftSynth_GetBufferedSoundTime`

```vb
FUNCTION SoftSynth_GetBufferedSoundTime (ctx AS SoftSynth) AS DOUBLE
```

- **Returns**: Estimated duration in seconds of unprocessed audio currently
  queued in the output sound pipe (`_SNDRAWLEN`).

---

### SoftSynth Voice Parameter Controls

<!-- markdownlint-disable MD013 -->
```vb
FUNCTION SoftSynth_GetActiveVoices (ctx AS SoftSynth) AS _UNSIGNED LONG
FUNCTION SoftSynth_GetTotalVoices (ctx AS SoftSynth) AS _UNSIGNED LONG
SUB SoftSynth_SetTotalVoices (ctx AS SoftSynth, voices AS _UNSIGNED LONG)
FUNCTION SoftSynth_GetTotalSounds (ctx AS SoftSynth) AS _UNSIGNED LONG
FUNCTION SoftSynth_GetSampleRate (ctx AS SoftSynth) AS _UNSIGNED LONG
FUNCTION SoftSynth_GetMasterVolume (ctx AS SoftSynth) AS SINGLE
SUB SoftSynth_SetMasterVolume (ctx AS SoftSynth, volume AS SINGLE)
FUNCTION SoftSynth_GetGlobalVolume (ctx AS SoftSynth) AS SINGLE
SUB SoftSynth_SetGlobalVolume (ctx AS SoftSynth, volume AS SINGLE)
FUNCTION SoftSynth_GetVoiceVolume (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS SINGLE
SUB SoftSynth_SetVoiceVolume (ctx AS SoftSynth, voice AS _UNSIGNED LONG, volume AS SINGLE)
FUNCTION SoftSynth_GetVoiceBalance (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS SINGLE
SUB SoftSynth_SetVoiceBalance (ctx AS SoftSynth, voice AS _UNSIGNED LONG, balance AS SINGLE)
SUB SoftSynth_SetVoiceSurround (ctx AS SoftSynth, voice AS _UNSIGNED LONG, enabled AS _BYTE)
FUNCTION SoftSynth_GetVoiceFrequency (ctx AS SoftSynth, voice AS _UNSIGNED LONG) AS _UNSIGNED LONG
SUB SoftSynth_SetVoiceFrequency (ctx AS SoftSynth, voice AS _UNSIGNED LONG, frequency AS _UNSIGNED LONG)
```
<!-- markdownlint-enable MD013 -->

- **Panning**: Voice balance ranges from `-1.0` (hard left) to `+1.0` (hard
  right), using a linear (-6 dB center) pan law.
- **Volume**: Volumes range from `0.0` (silent) to `1.0` (maximum amplitude).

---

### SoftSynth Sound Frame Peeking and Poking

Direct frame access functions allow inspecting and dynamically synthesizing
sound samples:

<!-- markdownlint-disable MD013 -->
```vb
FUNCTION SoftSynth_PeekSoundFrameByte (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS _BYTE
FUNCTION SoftSynth_PeekSoundFrameInteger (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS INTEGER
FUNCTION SoftSynth_PeekSoundFrameSingle (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG) AS SINGLE
SUB SoftSynth_PokeSoundFrameByte (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS _BYTE)
SUB SoftSynth_PokeSoundFrameInteger (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS INTEGER)
SUB SoftSynth_PokeSoundFrameSingle (ctx AS SoftSynth, snd AS LONG, position AS _UNSIGNED LONG, frame AS SINGLE)
```
<!-- markdownlint-enable MD013 -->

---

## Audio Spectrum Analyzer API (`AudioAnalyzer.bi`)

Include header:

```vb
'$INCLUDE:'source/audio/AudioAnalyzer.bi'
```

### AudioAnalyzer Constants

```vb
CONST AUDIO_ANALYZER_MAX_BIT_DEPTH = 11
CONST AUDIO_ANALYZER_MAX_SAMPLES = 2 ^ AUDIO_ANALYZER_MAX_BIT_DEPTH ' 2048
CONST AUDIO_ANALYZER_MAX_BINS = AUDIO_ANALYZER_MAX_SAMPLES \ 2      ' 1024
```

### AudioAnalyzer Types

```vb
TYPE AudioAnalyzer
    fftBuffer(0 TO 2 * AUDIO_ANALYZER_MAX_SAMPLES - 1) AS LONG
    averageIntensity AS SINGLE
    peakAmplitude AS _UNSIGNED INTEGER
    peakBin AS LONG
    initialized AS _BYTE
END TYPE
```

### AudioAnalyzer Lifecycle and Calculation

#### `AudioAnalyzer_Initialize`

```vb
FUNCTION AudioAnalyzer_Initialize (analyzer AS AudioAnalyzer) AS _BYTE
```

- **Description**: Initializes an `AudioAnalyzer` instance and populates
  shared trigonometric and bit-reversal lookup tables if not already loaded.
- **Returns**: `_TRUE` on success; `_FALSE` on failure.

#### `AudioAnalyzer_Finalize`

```vb
SUB AudioAnalyzer_Finalize (analyzer AS AudioAnalyzer)
```

- **Description**: Clears internal FFT buffers and resets metrics.

#### `AudioAnalyzer_IsInitialized`

```vb
FUNCTION AudioAnalyzer_IsInitialized (analyzer AS AudioAnalyzer) AS _BYTE
```

- **Returns**: `_TRUE` if initialized; `_FALSE` otherwise.

#### `AudioAnalyzer_CalculateFFT`

<!-- markdownlint-disable MD013 -->
```vb
SUB AudioAnalyzer_CalculateFFT (analyzer AS AudioAnalyzer, amplitudeArray() AS _UNSIGNED INTEGER, sampleDataArray() AS SINGLE, sampleOffset AS LONG, sampleIncrement AS LONG, bitDepth AS LONG)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Computes radix-2 Fast Fourier Transform frequency bins from
  input audio sample data using an in-place decimation-in-time algorithm. Also
  computes average signal intensity, peak amplitude, and peak frequency bin.
- **Parameters**:
  - `analyzer`: Audio analyzer instance context.
  - `amplitudeArray()`: Output array sized to at least `2 ^ (bitDepth - 1)`
    bins to receive magnitude values.
  - `sampleDataArray()`: Input array of floating-point audio frames (e.g. from
    SoftSynth).
  - `sampleOffset`: Starting index in `sampleDataArray()`.
  - `sampleIncrement`: Stride between samples (e.g. 2 for stereo interleaved
    left/right).
  - `bitDepth`: Transform power-of-two exponent (typically 7 to 11 for 128 to
    2048 samples).

---

### AudioAnalyzer Metric Getters

#### `AudioAnalyzer_GetAverageIntensity`

```vb
FUNCTION AudioAnalyzer_GetAverageIntensity (analyzer AS AudioAnalyzer) AS SINGLE
```

- **Returns**: Average spectrum bin intensity scaled to `[0.0, 1.0]`. Useful
  for driving VU meters, bass pulses, and visual effects.

#### `AudioAnalyzer_GetRMS`

```vb
FUNCTION AudioAnalyzer_GetRMS (analyzer AS AudioAnalyzer) AS SINGLE
```

- **Returns**: Root-Mean-Square energy of the spectrum magnitude scaled to
  `[0.0, 1.0]`.

#### `AudioAnalyzer_GetPeakAmplitude`

```vb
FUNCTION AudioAnalyzer_GetPeakAmplitude (analyzer AS AudioAnalyzer) AS _UNSIGNED INTEGER
```

- **Returns**: Maximum magnitude among all computed frequency bins.

#### `AudioAnalyzer_GetPeakBin`

```vb
FUNCTION AudioAnalyzer_GetPeakBin (analyzer AS AudioAnalyzer) AS LONG
```

- **Returns**: Zero-based bin index containing the peak amplitude.

---

## Opal OPL2/OPL3 Emulator API (`Opal.bi`)

Include headers:

```vb
'$INCLUDE:'source/audio/Opal.bi'
```

### Opal Constants

```vb
CONST OPAL_OPL3_SAMPLE_RATE = 49716 ' Native OPL3 clock sample rate
CONST OPAL_CHANNEL_COUNT = 18       ' 18 channels (OPL3) or 9 channels (OPL2)
CONST OPAL_OPERATOR_COUNT = 36      ' 36 operators (OPL3) or 18 operators (OPL2)
CONST OPAL_DEFAULT_GAIN! = 1.15!    ' OPL mixer gain factor to align FM and PCM volume

' Chip types
CONST OPAL_CHIP_TYPE_OPL2 = 0
CONST OPAL_CHIP_TYPE_OPL3 = 1

CONST OPAL_WRITEBUF_SIZE = 4096     ' Internal register write queue capacity
CONST OPAL_WRITEBUF_DELAY = 2       ' Write queue delay in sample clocks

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
```

### Opal Types

```vb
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
```

---

### Opal Lifecycle Management

#### `Opal_Initialize`

```vb
SUB Opal_Initialize (opl AS Opal, sampleRate AS LONG)
```

- **Description**: Initializes an Opal emulator instance, resets all channel
  and operator states, zeroes registers, and configures the target output sample
  rate with internal linear resampling.
- **Parameters**:
  - `opl`: Opal instance context.
  - `sampleRate`: Target playback sample rate (e.g. 44100 or 48000 Hz).

#### `Opal_SetSampleRate`

```vb
SUB Opal_SetSampleRate (opl AS Opal, sampleRate AS LONG)
```

- **Description**: Updates the output sample rate and resets internal
  resampling accumulators.
- **Parameters**:
  - `opl`: Opal instance context.
  - `sampleRate`: New output sample rate.

---

### Opal Register Programming and I/O

#### `Opal_Write`

<!-- markdownlint-disable MD013 -->
```vb
SUB Opal_Write (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Writes directly to an OPL2/OPL3 register. Primary registers
  use `&H00..&HFF`; secondary OPL3 bank registers use `&H100..&H1FF`.
- **Parameters**:
  - `opl`: Opal instance context.
  - `regNum`: 9-bit register index (`0x000` - `0x1FF`).
  - `valByte`: 8-bit register data byte.

#### `Opal_WriteBuffered`

<!-- markdownlint-disable MD013 -->
```vb
SUB Opal_WriteBuffered (opl AS Opal, regNum AS _UNSIGNED INTEGER, valByte AS _UNSIGNED _BYTE)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Enqueues a register write into the internal write buffer
  with a slight sample clock delay, emulating ISA bus timing.
- **Parameters**:
  - `opl`: Opal instance context.
  - `regNum`: Register index.
  - `valByte`: Register data byte.

#### `Opal_FlushWriteBuffer`

```vb
SUB Opal_FlushWriteBuffer (opl AS Opal)
```

- **Description**: Immediately executes all queued register writes without
  waiting for clock delays.

#### `Opal_ReadStatus`

```vb
FUNCTION Opal_ReadStatus (opl AS Opal) AS _UNSIGNED _BYTE
```

- **Returns**: Current 8-bit chip status byte (including timer flag bits 7, 6,
  5).

#### `Opal_SetPan`

<!-- markdownlint-disable MD013 -->
```vb
SUB Opal_SetPan (opl AS Opal, channel AS _UNSIGNED INTEGER, pan AS _UNSIGNED _BYTE)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Configures stereo panning attenuation for an OPL channel
  (`0` = hard left, `64` = center, `127` = hard right).
- **Parameters**:
  - `opl`: Opal instance context.
  - `channel`: Zero-based channel index (`0` - `17`, or `&H100 + offset` for the secondary bank).
  - `pan`: Pan position byte (`0` - `127`).

#### `Opal_GetChipType`

```vb
FUNCTION Opal_GetChipType (opl AS Opal) AS LONG
```

- **Description**: Returns the active chip mode constant (`OPAL_CHIP_TYPE_OPL2` = 0, `OPAL_CHIP_TYPE_OPL3` = 1). Following real Yamaha YMF262 (OPL3) hardware behavior, the chip powers up in backwards-compatible OPL2 mode by default, and enters OPL3 mode when register `0x105` bit 0 is written as 1.
- **Parameters**:
  - `opl`: Opal instance context.
- **Returns**: Chip mode constant (`OPAL_CHIP_TYPE_OPL2` or `OPAL_CHIP_TYPE_OPL3`).

#### `Opal_SetChipType`

```vb
SUB Opal_SetChipType (opl AS Opal, chipType AS LONG)
```

- **Description**: Configures OPL2 mode (`OPAL_CHIP_TYPE_OPL2`) or OPL3 mode (`OPAL_CHIP_TYPE_OPL3`). In OPL2 mode, writes to Bank 1 registers (>= 0x100) are ignored except register 0x105, 4-op register 0x104 is inactive, and waveforms are gated by register 0x01 bit 5 (`waveSelectEnable`).
- **Parameters**:
  - `opl`: Opal instance context.
  - `chipType`: `OPAL_CHIP_TYPE_OPL2` or `OPAL_CHIP_TYPE_OPL3`.

#### `Opal_IsOPL3`

```vb
FUNCTION Opal_IsOPL3 (opl AS Opal) AS _BYTE
```

- **Description**: Checks whether the emulator is currently operating in OPL3 mode (newMode <> 0).
- **Parameters**:
  - `opl`: Opal instance context.
- **Returns**: `_TRUE` if active in OPL3 mode; `_FALSE` if in OPL2 mode.

---

### Opal Audio Generation

#### `Opal_RenderSamples`

<!-- markdownlint-disable MD013 -->
```vb
SUB Opal_RenderSamples (opl AS Opal, buffer() AS SINGLE, frames AS _UNSIGNED LONG, volume AS SINGLE, overwrite AS _BYTE)
```
<!-- markdownlint-enable MD013 -->

- **Description**: Resamples stereo OPL2/OPL3 chip output into an interleaved
  floating-point buffer, scaled by `OPAL_DEFAULT_GAIN` and `volume`. Writes
  directly for FM-only playback or accumulates when mixing with PCM.
- **Parameters**:
  - `opl`: Opal emulator instance.
  - `buffer()`: Single-precision interleaved stereo output buffer (`L, R, L, R...`).
  - `frames`: Number of stereo frames to render.
  - `volume`: Master gain multiplier (`0.0` to `1.0`).
  - `overwrite`: `_TRUE` to overwrite buffer entries directly; `_FALSE` to
    accumulate into `buffer()`.

---

## Audio Conversion API (`AudioConv.bi`)

Include header:

```vb
'$INCLUDE:'source/audio/AudioConv.bi'
```

The Audio Conversion library provides high-performance audio buffer and sample format conversion utilities, stereo interleaving, and ADPCM decompression for tracker module loaders and audio playback routines.

### Sample Format In-Place Conversion

#### `AudioConv_ConvertU8ToS8`

```vb
SUB AudioConv_ConvertU8ToS8 (buffer AS STRING)
```

- **Description**: Converts unsigned 8-bit PCM audio samples (`0..255`) to signed 8-bit PCM samples (`-128..127`) in-place by toggling the sign bit (`XOR &H80~%%`).
- **Parameters**:
  - `buffer`: Unsigned 8-bit audio sample buffer (modified in-place).

#### `AudioConv_ConvertU16ToS16`

```vb
SUB AudioConv_ConvertU16ToS16 (buffer AS STRING)
```

- **Description**: Converts unsigned 16-bit little-endian PCM audio samples (`0..65535`) to signed 16-bit PCM samples (`-32768..32767`) in-place by toggling the high-byte sign bit (`XOR &H80~%%`).
- **Parameters**:
  - `buffer`: Unsigned 16-bit little-endian audio sample buffer (modified in-place).

#### `AudioConv_DecodeDeltaS8`

```vb
SUB AudioConv_DecodeDeltaS8 (buffer AS STRING)
```

- **Description**: Decodes 8-bit signed delta-encoded PCM samples in-place by accumulating wrapping signed byte deltas.
- **Parameters**:
  - `buffer`: Delta-encoded 8-bit sample buffer (modified in-place).

#### `AudioConv_DecodeDeltaS16`

```vb
SUB AudioConv_DecodeDeltaS16 (buffer AS STRING)
```

- **Description**: Decodes 16-bit little-endian signed delta-encoded PCM samples in-place by accumulating wrapping signed 16-bit deltas.
- **Parameters**:
  - `buffer`: Delta-encoded 16-bit little-endian sample buffer (modified in-place).

#### `AudioConv_Convert7BitToS8`

```vb
SUB AudioConv_Convert7BitToS8 (buffer AS STRING)
```

- **Description**: Scales 7-bit signed PCM samples (`-64..63`, e.g., Oktalyzer) to 8-bit signed PCM (`-128..127`) in-place with clamping.
- **Parameters**:
  - `buffer`: 7-bit signed sample buffer (modified in-place).

---

### Dual Mono to Stereo Interleaving

#### `AudioConv_ConvertDualMonoToStereoS8`

```vb
FUNCTION AudioConv_ConvertDualMonoToStereoS8 (buffer AS STRING) AS STRING
```

- **Description**: De-interleaves/converts a dual-mono 8-bit audio buffer (where the first half contains left channel samples and the second half contains right channel samples) into standard interleaved stereo format (`L0, R0, L1, R1, ...`).
- **Parameters**:
  - `buffer`: Dual-mono 8-bit audio sample buffer.
- **Returns**: Interleaved stereo 8-bit audio buffer of identical total byte length.

#### `AudioConv_ConvertDualMonoToStereoS16`

```vb
FUNCTION AudioConv_ConvertDualMonoToStereoS16 (buffer AS STRING) AS STRING
```

- **Description**: Converts a dual-mono 16-bit little-endian audio buffer (where the first half of bytes represents left channel 16-bit samples and the second half represents right channel 16-bit samples) into standard interleaved stereo format (`L0_lo, L0_hi, R0_lo, R0_hi, ...`).
- **Parameters**:
  - `buffer`: Dual-mono 16-bit audio sample buffer.
- **Returns**: Interleaved stereo 16-bit audio buffer of identical total byte length.

---

### ADPCM Sample Decompression

#### `AudioConv_ConvertADPCM4ToS8`

```vb
FUNCTION AudioConv_ConvertADPCM4ToS8 (buffer AS STRING, compTab AS STRING) AS STRING
```

- **Description**: Decompresses 4-bit ADPCM compressed audio samples into full 8-bit signed PCM samples using a 16-byte delta decompression table (used by Digitrakker `.MDL` and similar module formats). Each source byte yields two 8-bit signed samples (low nibble first, then high nibble).
- **Parameters**:
  - `buffer`: 4-bit ADPCM packed sample byte stream.
  - `compTab`: 16-byte string containing the signed delta lookup table.
- **Returns**: Decompressed signed 8-bit PCM sample buffer (length is exactly `LEN(buffer) * 2`).

