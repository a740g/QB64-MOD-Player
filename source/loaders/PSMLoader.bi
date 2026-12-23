'-----------------------------------------------------------------------------------------------------------------------
' Epic MegaGames MASI / Protracker Studio Module (PSM) Loader
' Supports both IFF "PSM " (Epic MASI & Sinaria) and classic "PSM\xFE" (MASI 16)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an Epic MegaGames MASI / Sinaria / MASI 16 (.PSM) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the PSM file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION PSMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads an Epic MegaGames MASI (.PSM) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION PSMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
