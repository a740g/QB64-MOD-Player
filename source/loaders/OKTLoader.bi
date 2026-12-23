'-----------------------------------------------------------------------------------------------------------------------
' Oktalyzer (OKT / OKTA) Module Loader
' Supports Amiga Oktalyzer IFF modules (4 to 8 channels, 7-bit/8-bit PCM, dynamic PBOD rows, full effects)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an Oktalyzer (.OKT / .OKTA) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the OKT file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION OKTLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads an Oktalyzer (.OKT / .OKTA) module from disk.
''' @param player The MOD player instance.
''' @param fileName File path of the OKT module.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION OKTLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
