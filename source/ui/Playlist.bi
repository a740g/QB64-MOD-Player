'-----------------------------------------------------------------------------------------------------------------------
' Playlist - Multi-song playlist queue and playback manager
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$UNSTABLE:TYPEFIELDS

CONST PLAYLIST_REPEAT_NONE%% = 0%%
CONST PLAYLIST_REPEAT_ALL%% = 1%%
CONST PLAYLIST_REPEAT_ONE%% = 2%%

TYPE PlaylistEntry
    filePath AS STRING
    fileName AS STRING
END TYPE

TYPE Playlist
    _DYNAMIC entries(0 TO 0) AS PlaylistEntry
    count AS LONG
    currentIndex AS LONG
    isShuffle AS _BYTE
    repeatMode AS _BYTE
    _DYNAMIC shuffleOrder(0 TO 0) AS LONG
    shufflePos AS LONG
END TYPE

''' @brief Initializes or resets a playlist structure to default empty state.
''' @param pl The Playlist instance to initialize.
DECLARE SUB Playlist_Initialize (pl AS Playlist)

''' @brief Clears all entries from the playlist.
''' @param pl The Playlist instance to clear.
DECLARE SUB Playlist_Clear (pl AS Playlist)

''' @brief Appends a song file to the playlist.
''' @param pl The Playlist instance.
''' @param filePath Absolute or relative path to the music file.
''' @return _TRUE if added successfully, _FALSE on error.
DECLARE FUNCTION Playlist_Add (pl AS Playlist, filePath AS STRING) AS _BYTE

''' @brief Removes a song entry from the playlist by 1-based index.
''' @param pl The Playlist instance.
''' @param index 1-based index of entry to remove.
''' @return _TRUE if removed, _FALSE if index was out of range.
DECLARE FUNCTION Playlist_Remove (pl AS Playlist, index AS LONG) AS _BYTE

''' @brief Generates a randomized permutation of playlist indices for shuffle playback.
''' @param pl The Playlist instance.
DECLARE SUB Playlist_Shuffle (pl AS Playlist)

''' @brief Enables or disables shuffle mode.
''' @param pl The Playlist instance.
''' @param enable _TRUE to enable shuffle, _FALSE to disable.
DECLARE SUB Playlist_SetShuffle (pl AS Playlist, enable AS _BYTE)

''' @brief Sets the playlist repeat mode.
''' @param pl The Playlist instance.
''' @param mode PLAYLIST_REPEAT_NONE, PLAYLIST_REPEAT_ALL, or PLAYLIST_REPEAT_ONE.
DECLARE SUB Playlist_SetRepeatMode (pl AS Playlist, mode AS _BYTE)

''' @brief Advances to the next track in the playlist based on repeat mode and shuffle.
''' @param pl The Playlist instance.
''' @return 1-based index of next track, or 0 if end of playlist is reached.
DECLARE FUNCTION Playlist_GetNext (pl AS Playlist) AS LONG

''' @brief Returns to the previous track in the playlist.
''' @param pl The Playlist instance.
''' @return 1-based index of previous track, or 1 if at start and not repeating.
DECLARE FUNCTION Playlist_GetPrevious (pl AS Playlist) AS LONG

''' @brief Loads tracks from an M3U or M3U8 playlist file.
''' @param pl The Playlist instance.
''' @param m3uFilePath Path to the .m3u / .m3u8 file.
''' @return _TRUE if at least one track was loaded, _FALSE otherwise.
DECLARE FUNCTION Playlist_LoadM3U (pl AS Playlist, m3uFilePath AS STRING) AS _BYTE

''' @brief Saves current playlist entries to an M3U file.
''' @param pl The Playlist instance.
''' @param m3uFilePath Target file path.
''' @return _TRUE if saved successfully, _FALSE otherwise.
DECLARE FUNCTION Playlist_SaveM3U (pl AS Playlist, m3uFilePath AS STRING) AS _BYTE
