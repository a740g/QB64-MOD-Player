'-----------------------------------------------------------------------------------------------------------------------
' Audio conversion routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Converts unsigned 8-bit audio samples to signed 8-bit in-place.
''' @param buffer The unsigned 8-bit sample buffer.
DECLARE SUB AudioConv_ConvertU8ToS8 (buffer AS STRING)

''' @brief Converts unsigned 16-bit audio samples to signed 16-bit in-place.
''' @param buffer The unsigned 16-bit sample buffer.
DECLARE SUB AudioConv_ConvertU16ToS16 (buffer AS STRING)

''' @brief Converts dual mono 8-bit audio buffer to interleaved stereo.
''' @param buffer The dual mono audio buffer.
''' @return The interleaved stereo audio buffer.
DECLARE FUNCTION AudioConv_ConvertDualMonoToStereoS8 (buffer AS STRING) AS STRING

''' @brief Converts dual mono 16-bit audio buffer to interleaved stereo.
''' @param buffer The dual mono audio buffer.
''' @return The interleaved stereo audio buffer.
DECLARE FUNCTION AudioConv_ConvertDualMonoToStereoS16 (buffer AS STRING) AS STRING

''' @brief Converts 4-bit ADPCM compressed audio samples to 8-bit signed samples.
''' @param buffer The ADPCM compressed audio buffer.
''' @param compTab 16-byte compression table.
''' @return The decompressed 8-bit signed sample buffer.
DECLARE FUNCTION AudioConv_ConvertADPCM4ToS8 (buffer AS STRING, compTab AS STRING) AS STRING

''' @brief Decodes 8-bit signed delta-encoded PCM samples in-place.
''' @param buffer The delta-encoded 8-bit sample buffer.
DECLARE SUB AudioConv_DecodeDeltaS8 (buffer AS STRING)

''' @brief Decodes 16-bit little-endian signed delta-encoded PCM samples in-place.
''' @param buffer The delta-encoded 16-bit sample buffer.
DECLARE SUB AudioConv_DecodeDeltaS16 (buffer AS STRING)

''' @brief Converts 7-bit signed PCM samples (-64..63, e.g. Oktalyzer) to 8-bit signed PCM in-place.
''' @param buffer The 7-bit signed sample buffer.
DECLARE SUB AudioConv_Convert7BitToS8 (buffer AS STRING)
