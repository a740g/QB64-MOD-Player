'-----------------------------------------------------------------------------------------------------------------------
' Digital Sound Interface Kit (DSIK RIFF/DSMF) and Dynamic Studio (DSm) Module Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a DSIK (RIFF/DSMF) or Dynamic Studio (DSm) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the DSM file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION DSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads a DSM module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the DSM module.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION DSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
