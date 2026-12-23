'-----------------------------------------------------------------------------------------------------------------------
' UltraTracker (ULT) Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an UltraTracker (ULT) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the ULT file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION ULTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads an UltraTracker (ULT) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION ULTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
