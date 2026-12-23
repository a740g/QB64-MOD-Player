'-----------------------------------------------------------------------------------------------------------------------
' Surprise! AdLib Tracker (SA2 / SAT) Module Loader
' Supports SAdT versions 1 through 9 (9-ch OPL2 FM, special arpeggio tables, track orders, active channel mask)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Surprise! AdLib Tracker (.SA2 / .SAT) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the SA2/SAT file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION SA2Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Surprise! AdLib Tracker (.SA2 / .SAT) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION SA2Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
