'-----------------------------------------------------------------------------------------------------------------------
' General Digital Music (GDM) Module Loader
' Supports GDM v1.0 (GDM\xFE / GMFS) with dual effects and unsigned 8/16-bit PCM samples
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a General Digital Music (.GDM) v1.0 module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the GDM file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION GDMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a General Digital Music (.GDM) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION GDMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
