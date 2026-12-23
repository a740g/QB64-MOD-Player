'-----------------------------------------------------------------------------------------------------------------------
' Audio spectrum analyzer FFT
' Copyright (c) 2026 Samuel Gomes
'
' This is a heavily modified port from Open Cubic Player:
' https://www.cubic.org/player/
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

' Public constants
CONST AUDIO_ANALYZER_MAX_BIT_DEPTH& = 11&
CONST AUDIO_ANALYZER_MAX_SAMPLES& = 2& ^ AUDIO_ANALYZER_MAX_BIT_DEPTH ' 2048
CONST AUDIO_ANALYZER_MAX_BINS& = AUDIO_ANALYZER_MAX_SAMPLES \ 2& ' 1024

' Main audio analyzer context - holds instance-specific FFT working buffer and analysis metrics
TYPE AudioAnalyzer
    fftBuffer(0 TO 2 * AUDIO_ANALYZER_MAX_SAMPLES - 1) AS LONG
    averageIntensity AS SINGLE
    peakAmplitude AS _UNSIGNED INTEGER
    peakBin AS LONG
    initialized AS _BYTE
END TYPE

''' @brief Computes FFT spectrum and signal metrics for 32-bit floating-point audio samples.
''' @param analyzer Audio analyzer context.
''' @param amplitudeArray() Output array of _UNSIGNED INTEGER amplitude values (must have at least (1 SHL bitDepth) / 2 elements).
''' @param sampleDataArray() Input array of SINGLE (fp32) audio samples (range -1.0 to 1.0).
''' @param sampleOffset Offset from LBOUND(sampleDataArray) to begin reading samples (e.g., 0 for left/mono, 1 for right).
''' @param sampleIncrement Stride between consecutive samples (1 for mono, 2 for stereo interleaved).
''' @param bitDepth Log2 of the number of samples to process (e.g., 10 = 1024 samples).
DECLARE SUB AudioAnalyzer_CalculateFFT (analyzer AS AudioAnalyzer, amplitudeArray() AS _UNSIGNED INTEGER, sampleDataArray() AS SINGLE, sampleOffset AS LONG, sampleIncrement AS LONG, bitDepth AS LONG)

''' @brief Checks whether the audio analyzer instance is initialized.
''' @param analyzer Audio analyzer context.
''' @return _TRUE if initialized, _FALSE otherwise.
DECLARE FUNCTION AudioAnalyzer_IsInitialized (analyzer AS AudioAnalyzer) AS _BYTE

''' @brief Initializes an audio analyzer instance and ensures shared lookup tables are ready.
''' @param analyzer Audio analyzer context.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION AudioAnalyzer_Initialize (analyzer AS AudioAnalyzer) AS _BYTE

''' @brief Finalizes an audio analyzer instance.
''' @param analyzer Audio analyzer context.
DECLARE SUB AudioAnalyzer_Finalize (analyzer AS AudioAnalyzer)

''' @brief Gets the average audio signal intensity (mean squared amplitude, 0.0 - 1.0).
''' @param analyzer Audio analyzer context.
''' @return Average signal intensity as SINGLE.
DECLARE FUNCTION AudioAnalyzer_GetAverageIntensity (analyzer AS AudioAnalyzer) AS SINGLE

''' @brief Gets the RMS (Root Mean Square) signal level (0.0 - 1.0).
''' @param analyzer Audio analyzer context.
''' @return RMS signal level as SINGLE.
DECLARE FUNCTION AudioAnalyzer_GetRMS (analyzer AS AudioAnalyzer) AS SINGLE

''' @brief Gets the peak amplitude across all frequency bins from the last FFT.
''' @param analyzer Audio analyzer context.
''' @return Peak amplitude as _UNSIGNED INTEGER.
DECLARE FUNCTION AudioAnalyzer_GetPeakAmplitude (analyzer AS AudioAnalyzer) AS _UNSIGNED INTEGER

''' @brief Gets the 0-based frequency bin index of the peak amplitude from the last FFT.
''' @param analyzer Audio analyzer context.
''' @return Frequency bin index as LONG.
DECLARE FUNCTION AudioAnalyzer_GetPeakBin (analyzer AS AudioAnalyzer) AS LONG
