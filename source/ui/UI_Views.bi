'-----------------------------------------------------------------------------------------------------------------------
' UI_Views - Modular Views for QB64-PE MOD Player
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/AudioAnalyzer.bi'
'$INCLUDE:'../audio/MODPlayer.bi'
'$INCLUDE:'Background.bi'
'$INCLUDE:'Playlist.bi'

' View identifier constants
CONST UI_VIEW_MODE_TRACKER% = 1%
CONST UI_VIEW_MODE_MIXER% = 2%
CONST UI_VIEW_MODE_INSTRUMENTS% = 3%
CONST UI_VIEW_MODE_PLAYLIST% = 4%
CONST UI_VIEW_MODE_SONGINFO% = 5%
CONST UI_VIEW_MODE_VISUALIZER% = 6%

' UI layout constants
CONST UI_SCREEN_WIDTH& = 144&
CONST UI_SCREEN_HEIGHT& = 90&
CONST UI_TRACKER_VISIBLE_CHANNELS& = 8&
CONST UI_TRACKER_GRID_X& = 3&
CONST UI_TRACKER_GRID_W& = 140&
CONST UI_TRACKER_PATCOL_W& = 11&
CONST UI_TRACKER_CHAN_STRIDE& = 16& ' Default base stride: 1 divider + 1 pad + 13 content + 1 pad
CONST UI_MIXER_VISIBLE_CHANNELS& = 16&
CONST UI_MIXER_STRIP_STRIDE& = 8& ' 1 divider + 1 pad + 5 content + 1 pad

' Application UI action events
CONST UI_ACTION_NONE%% = 0%%
CONST UI_ACTION_QUIT%% = 1%%
CONST UI_ACTION_OPEN_FILE%% = 2%%
CONST UI_ACTION_OPEN_FOLDER%% = 3%%
CONST UI_ACTION_ONLINE%% = 4%%
CONST UI_ACTION_PREV_TRACK%% = 5%%
CONST UI_ACTION_NEXT_TRACK%% = 6%%
CONST UI_ACTION_STOP%% = 7%%
CONST UI_ACTION_PLAY_INDEX%% = 8%%
CONST UI_ACTION_ADD_FILE%% = 9%%
CONST UI_ACTION_ADD_FOLDER%% = 10%%

' Tracker channel badge interaction actions
CONST UI_CHANNEL_ACTION_NONE%% = 0%%
CONST UI_CHANNEL_ACTION_MUTE%% = 1%%
CONST UI_CHANNEL_ACTION_SOLO%% = 2%%

' Dynamic tracker layout calculated from loaded module capabilities
TYPE UI_TrackerFormatLayout
    hasVol AS _BYTE
    hasFx2 AS _BYTE
    hasRiffs AS _BYTE
    instDigits AS LONG
    noteGap AS LONG
    patColW AS LONG
    volColX AS LONG
    instColX AS LONG
    fx1ColX AS LONG
    fx2ColX AS LONG
    contentW AS LONG
    chanStride AS LONG
    maxVisibleChans AS LONG
END TYPE

''' @brief Populates 0-based active flags for instruments currently sounding on any unmuted channel.
''' @param player The active MODPlayer instance.
''' @param outActive() Pre-allocated byte array indexed at least 0 TO player.song.instruments - 1.
DECLARE SUB UI_BuildActiveInstrumentMask (player AS MODPlayer, outActive() AS _BYTE)

''' @brief Splits song comment/message text into lines dynamically without a fixed row cap.
''' @param commentText Raw song comment string (LF or CRLF separated).
''' @param outLines Output 1-based dynamic array of line strings.
''' @param outNumLines Output count of parsed lines (0 if commentText is empty).
''' @param outMaxLineLen Output length of the longest parsed line.
DECLARE SUB UI_SplitCommentLines (commentText AS STRING, outLines() AS STRING, outNumLines AS LONG, outMaxLineLen AS LONG)

''' @brief Returns standard 3-character note name (e.g. "C-4", "F#5", "---", "^^^").
''' @param note Note period/semitone code from tracker pattern.
''' @return 3-character note string.
DECLARE FUNCTION UI_GetNoteName (note AS LONG) AS STRING

''' @brief Returns tracker module format display name.
''' @param fmt Tracker format constant.
''' @return Short format name string.
DECLARE FUNCTION UI_GetFormatName (fmt AS _UNSIGNED INTEGER) AS STRING

''' @brief Renders the fixed top header across rows 1 to 7.
''' @param player The active MODPlayer instance.
''' @param pl The Playlist instance.
''' @param currentView In/Out: Currently selected view.
''' @param showHelpModal In/Out: Flag indicating if help overlay is visible.
''' @return UI_ACTION code if transport button was triggered.
DECLARE FUNCTION UI_DrawHeader (player AS MODPlayer, pl AS Playlist, currentView AS INTEGER, showHelpModal AS _BYTE) AS _BYTE

''' @brief Records the active non-playlist view to restore when playback starts or resumes.
''' @param isPlaying _TRUE when a module is actively playing, _FALSE when idle.
''' @param currentView Current active view mode.
''' @param resumeView In/Out: Remembered non-playlist view mode for playback start/resume.
DECLARE SUB UI_RecordResumeView (isPlaying AS _BYTE, currentView AS INTEGER, resumeView AS INTEGER)

''' @brief Updates currentView when transitioning between playing and idle states without losing resumeView.
''' @param isPlaying _TRUE when playback started/resumed, _FALSE when playback stopped/ended.
''' @param currentView In/Out: Active view mode adjusted for current playback state.
''' @param resumeView Remembered non-playlist view mode to restore when playback starts/resumes.
DECLARE SUB UI_ApplyPlaybackView (isPlaying AS _BYTE, currentView AS INTEGER, resumeView AS INTEGER)

''' @brief Determines which F-key (1-10, 30, 31) softkey text hitbox covers a text column on the bottom row.
''' @param col The 1-based text column (1 to 144).
''' @return Key index (1-10, 30, 31) if clicked within text hitbox, 0 otherwise.
DECLARE FUNCTION UI_GetFooterSoftkeyAtColumn (col AS LONG) AS INTEGER

''' @brief Renders the footer with channel VU ribbons and detects softkey clicks on row 90.
''' @param player The active MODPlayer instance.
''' @return The key code clicked (1-10, 30, 31) or 0 if none.
DECLARE FUNCTION UI_DrawFooter (player AS MODPlayer) AS INTEGER

''' @brief Returns the VGA foreground color for a tracker effect code.
''' @param nFx Effect code (__MODPLAYER_FX_*).
''' @param onHighlight _TRUE when drawing over the blue active-row highlight (avoids low-contrast blue).
''' @return TUI_COLOR_* foreground color constant.
DECLARE FUNCTION UI_GetEffectColor (nFx AS LONG, onHighlight AS _BYTE) AS LONG

''' @brief Returns a unique 2-character display mnemonic for any tracker effect code.
''' @param nFx Effect code (__MODPLAYER_FX_*).
''' @return 2-character uppercase mnemonic string.
DECLARE FUNCTION UI_GetEffectCode (nFx AS LONG) AS STRING

''' @brief Formats a pattern cell's volume/volcmd byte into a lossless 3-character display string and color.
''' @param vol Volume column byte (0-64 numeric, 65-192 S3M volcmd, 255 empty).
''' @param outText Output 3-character string.
''' @param outColor Output VGA foreground color constant.
DECLARE SUB UI_FormatVolumeColumn (vol AS _UNSIGNED _BYTE, outText AS STRING, outColor AS _UNSIGNED LONG)

''' @brief Computes dynamic tracker column offsets and viewport capacity from loaded module capabilities.
''' @param player The active MODPlayer instance.
''' @param outLayout Output layout descriptor.
DECLARE SUB UI_ComputeTrackerLayout (player AS MODPlayer, outLayout AS UI_TrackerFormatLayout)

''' @brief Computes starting column and total width to center a tracker matrix with explicit column sizes.
''' @param visCount Number of visible channels.
''' @param patColW Width of the PAT:ROW column.
''' @param chanStride Total character width per channel column including divider and padding.
''' @param outStartX Output: 1-based starting column of the PAT:ROW column.
''' @param outMatrixW Output: total character width including PAT:ROW, visible channels, and closing border.
DECLARE SUB UI_GetTrackerLayoutEx (visCount AS LONG, patColW AS LONG, chanStride AS LONG, outStartX AS LONG, outMatrixW AS LONG)

''' @brief Computes starting column and total width to center the tracker matrix in cols 3..142.
''' @param visCount Number of visible channels (1 to UI_TRACKER_VISIBLE_CHANNELS).
''' @param outStartX Output: 1-based starting column of the PAT:ROW column.
''' @param outMatrixW Output: total character width including PAT:ROW, visible channels, and closing border.
DECLARE SUB UI_GetTrackerLayout (visCount AS LONG, outStartX AS LONG, outMatrixW AS LONG)

''' @brief Renders an interactive tracker channel badge with live Mute and Solo indicators.
''' @param x Character column.
''' @param y Character row.
''' @param ch Channel index (0-based).
''' @param badgeText Channel subtype badge text (e.g. "PCM", "AM ", "FMm", "FMd").
''' @param isMuted Whether the channel is currently muted.
''' @param isSoloed Whether the channel is currently soloed.
''' @param outAction Output action code: UI_CHANNEL_ACTION_NONE, UI_CHANNEL_ACTION_MUTE, or UI_CHANNEL_ACTION_SOLO.
''' @return _TRUE if an action occurred, _FALSE otherwise.
DECLARE FUNCTION UI_ChannelBadge (x AS LONG, y AS LONG, ch AS LONG, badgeText AS STRING, isMuted AS _BYTE, isSoloed AS _BYTE, outAction AS _BYTE) AS _BYTE

''' @brief Renders View 1: Dynamic format-aware multi-channel tracker pattern matrix.
''' @param player The active MODPlayer instance.
''' @param chanOffset In/Out: 0-based channel viewport offset.
DECLARE SUB UI_RenderTracker (player AS MODPlayer, chanOffset AS LONG)

''' @brief Computes starting column and total width to center the mixer console strips in cols 3..142.
''' @param visCount Number of visible channel strips (1 to UI_MIXER_VISIBLE_CHANNELS).
''' @param outStartX Output: 1-based starting column of the leftmost divider.
''' @param outMatrixW Output: total character width including all visible strips and closing border.
DECLARE SUB UI_GetMixerLayout (visCount AS LONG, outStartX AS LONG, outMatrixW AS LONG)

''' @brief Renders View 3: Console Mixer with scrollable channel banks, VU meters, pan pots, and mute/solo.
''' @param player The active MODPlayer instance.
''' @param chanOffset In/Out: 0-based channel viewport offset.
DECLARE SUB UI_RenderMixer (player AS MODPlayer, chanOffset AS LONG)

''' @brief Renders View 4: Instrument & Sample Bank with detailed synth inspector.
''' @param player The active MODPlayer instance.
''' @param selectedInst In/Out: 1-based index of selected instrument.
''' @param scrollOffset In/Out: 1-based top visible index in instrument list.
DECLARE SUB UI_RenderInstruments (player AS MODPlayer, selectedInst AS LONG, scrollOffset AS LONG)

''' @brief Renders View 5: Multi-song Playlist Queue Manager.
''' @param pl The Playlist instance.
''' @param selectedItem In/Out: 1-based index of selected playlist track.
''' @param scrollOffset In/Out: 1-based top visible index.
''' @return UI_ACTION code if an action was triggered.
DECLARE FUNCTION UI_RenderPlaylist (pl AS Playlist, selectedItem AS LONG, scrollOffset AS LONG) AS _BYTE

''' @brief Renders View 6: Song Metadata, Technical Specifications, and Lyrics / Comments.
''' @param player The active MODPlayer instance.
''' @param commentScroll In/Out: Scroll offset for song comment text lines.
DECLARE SUB UI_RenderSongInfo (player AS MODPlayer, commentScroll AS LONG)

''' @brief Renders View 7: Full-width stereo visualizer (Spectrum Analyzer & Oscilloscope) or demoscene background when idle.
''' @param player The active MODPlayer instance.
''' @param analyzerL Left channel AudioAnalyzer.
''' @param analyzerR Right channel AudioAnalyzer.
''' @param bg Background context for idle demoscene animation.
DECLARE SUB UI_RenderVisualizer (player AS MODPlayer, analyzerL AS AudioAnalyzer, analyzerR AS AudioAnalyzer, bg AS Background)

''' @brief Renders the pop-up Help & Controls Reference modal dialog.
''' @param showHelpModal In/Out: Flag indicating if modal is visible.
DECLARE SUB UI_RenderHelpModal (showHelpModal AS _BYTE)
