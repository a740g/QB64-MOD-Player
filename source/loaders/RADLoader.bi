'-----------------------------------------------------------------------------------------------------------------------
' Reality Adlib Tracker (RAD) v1.0 Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Reality Adlib Tracker (RAD) v1.0 or v2.1 module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the RAD file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION RADLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Reality Adlib Tracker (RAD) v1.0 or v2.1 module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION RADLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
