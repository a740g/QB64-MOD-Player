'-----------------------------------------------------------------------------------------------------------------------
' PolyTracker 2.03 (PTM) Module Loader
' Supports 1 to 32 channels, 8/16-bit delta-encoded PCM, bidirectional loops, volume column, and PTM note-slides/reversals
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a PolyTracker (.PTM) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the PTM file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION PTMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads a PolyTracker (.PTM) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the PTM module.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION PTMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
