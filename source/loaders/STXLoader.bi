'-----------------------------------------------------------------------------------------------------------------------
' Scream Tracker Music Interface Kit (STX) Module Loader
' Supports STMIK 0.2 (STM2STX 1.0 / 1.1) and BMOD2STM STX modules
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a STMIK (.STX) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the STX file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION STXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads a STMIK (.STX) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the STX module.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION STXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
