'-----------------------------------------------------------------------------------------------------------------------
' Scream Tracker 3 (S3M) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Scream Tracker 3 (S3M) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer Binary string containing the S3M module data.
''' @return _TRUE if the module was successfully parsed, _FALSE otherwise.
DECLARE FUNCTION S3MLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Scream Tracker 3 (S3M) module from a file on disk or URL.
''' @param player The MOD player instance.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
DECLARE FUNCTION S3MLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
