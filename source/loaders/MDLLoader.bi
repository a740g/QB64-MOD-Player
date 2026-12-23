'-----------------------------------------------------------------------------------------------------------------------
' Digitrakker (MDL) Module Loader
' Supports Digitrakker v0.0 (v2.0), v1.0 (v2.9/3.0 early), and v1.1 (v3.0+)
' Handles 4 to 32 channels, 8-bit and 16-bit signed PCM samples, 8-bit/16-bit Huffman delta decompression,
' multi-sample instruments, bidirectional looping, and dual-effects.
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Digitrakker (MDL) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the MDL file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MDLLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Parses and loads a Digitrakker (MDL) module directly from a disk file.
''' @param player The MOD player instance.
''' @param fileName File path of the MDL module.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION MDLLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
