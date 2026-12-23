'-----------------------------------------------------------------------------------------------------------------------
' Soundtracker v2.6 / Ice Tracker (ST26 / ICE) Module Loader
' Supports MTN\0 and IT10 4-channel modules with independent per-channel track orders and Ice Speed
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Soundtracker v2.6 ("MTN\0") or Ice Tracker ("IT10") module from memory.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the ST26/ICE file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION ST26Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Soundtracker v2.6 / Ice Tracker module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION ST26Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
