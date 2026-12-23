'-----------------------------------------------------------------------------------------------------------------------
' Composer 669 / UNIS 669 Module (669) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Composer 669 / UNIS 669 module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the 669 file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION C669Loader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads a Composer 669 / UNIS 669 module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the 669 file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION C669Loader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
