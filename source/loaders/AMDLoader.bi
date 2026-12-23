'-----------------------------------------------------------------------------------------------------------------------
' AMusic Adlib Tracker (AMD) Module Loader
' Supports unpacked (0x10) and packed (0x11) 9-channel OPL2 modules
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an AMusic Adlib Tracker (.AMD) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the AMD file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION AMDLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads an AMusic Adlib Tracker (.AMD) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION AMDLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
