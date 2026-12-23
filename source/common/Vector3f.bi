'-----------------------------------------------------------------------------------------------------------------------
' 3D single-precision floating point vector routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

TYPE Vector3f
    x AS SINGLE
    y AS SINGLE
    z AS SINGLE
END TYPE

''' @brief Initializes a 3D vector with x, y, and z coordinates.
''' @param x The x-coordinate.
''' @param y The y-coordinate.
''' @param z The z-coordinate.
''' @param dst The destination Vector3f object.
DECLARE SUB Vector3f_Initialize (x AS SINGLE, y AS SINGLE, z AS SINGLE, dst AS Vector3f)

''' @brief Sets the components of a 3D vector (alias of Vector3f_Initialize).
''' @param x The x-coordinate.
''' @param y The y-coordinate.
''' @param z The z-coordinate.
''' @param dst The destination Vector3f object.
DECLARE SUB Vector3f_Set (x AS SINGLE, y AS SINGLE, z AS SINGLE, dst AS Vector3f)

''' @brief Adds an (x, y, z) offset to a vector.
''' @param src The source vector.
''' @param x The x offset to add.
''' @param y The y offset to add.
''' @param z The z offset to add.
''' @param dst The destination vector.
DECLARE SUB Vector3f_AddXYZ (src AS Vector3f, x AS SINGLE, y AS SINGLE, z AS SINGLE, dst AS Vector3f)

''' @brief Adds two vectors: dst = a + b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Add (a AS Vector3f, b AS Vector3f, dst AS Vector3f)

''' @brief Subtracts vector b from vector a: dst = a - b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Subtract (a AS Vector3f, b AS Vector3f, dst AS Vector3f)

''' @brief Multiplies two vectors component-wise: dst = a * b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Multiply (a AS Vector3f, b AS Vector3f, dst AS Vector3f)

''' @brief Scales a vector by a scalar factor: dst = src * scalar.
''' @param src Source vector.
''' @param scalar Scaling multiplier.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Scale (src AS Vector3f, scalar AS SINGLE, dst AS Vector3f)

''' @brief Divides a vector by a scalar factor: dst = src / scalar.
''' @param src Source vector.
''' @param scalar Scaling divisor.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Divide (src AS Vector3f, scalar AS SINGLE, dst AS Vector3f)

''' @brief Negates a vector: dst = -src.
''' @param src Source vector.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Negate (src AS Vector3f, dst AS Vector3f)

''' @brief Computes the squared Euclidean length of a vector.
''' @param src The vector.
''' @return The squared length (x*x + y*y + z*z).
DECLARE FUNCTION Vector3f_LengthSquared (src AS Vector3f) AS SINGLE

''' @brief Computes the Euclidean length (magnitude) of a vector.
''' @param src The vector.
''' @return The length of the vector.
DECLARE FUNCTION Vector3f_Length (src AS Vector3f) AS SINGLE

''' @brief Computes the squared distance between two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Squared distance between a and b.
DECLARE FUNCTION Vector3f_DistanceSquared (a AS Vector3f, b AS Vector3f) AS SINGLE

''' @brief Computes the Euclidean distance between two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Distance between a and b.
DECLARE FUNCTION Vector3f_Distance (a AS Vector3f, b AS Vector3f) AS SINGLE

''' @brief Computes the dot product of two vectors.
''' @param a First vector.
''' @param b Second vector.
''' @return Dot product (a.x * b.x + a.y * b.y + a.z * b.z).
DECLARE FUNCTION Vector3f_DotProduct (a AS Vector3f, b AS Vector3f) AS SINGLE

''' @brief Computes the cross product of two 3D vectors: dst = a x b.
''' @param a First vector.
''' @param b Second vector.
''' @param dst Destination vector.
DECLARE SUB Vector3f_CrossProduct (a AS Vector3f, b AS Vector3f, dst AS Vector3f)

''' @brief Normalizes a vector to unit length.
''' @param src Source vector.
''' @param dst Destination vector (unit length, or zero if src length is 0).
DECLARE SUB Vector3f_Normalize (src AS Vector3f, dst AS Vector3f)

''' @brief Linearly interpolates between vector a and vector b: dst = a + (b - a) * t.
''' @param a Starting vector (t = 0).
''' @param b Ending vector (t = 1).
''' @param t Interpolation parameter.
''' @param dst Destination vector.
DECLARE SUB Vector3f_Lerp (a AS Vector3f, b AS Vector3f, t AS SINGLE, dst AS Vector3f)

''' @brief Reflects a vector off a surface with the given unit normal: dst = src - 2 * dot(src, normal) * normal.
''' @param src Incident vector.
''' @param normal Surface unit normal vector.
''' @param dst Destination reflected vector.
DECLARE SUB Vector3f_Reflect (src AS Vector3f, normal AS Vector3f, dst AS Vector3f)

''' @brief Clamps the magnitude of a vector to a maximum length.
''' @param src Source vector.
''' @param maxLength Maximum allowed length.
''' @param dst Destination vector.
DECLARE SUB Vector3f_ClampLength (src AS Vector3f, maxLength AS SINGLE, dst AS Vector3f)

''' @brief Checks if a vector is null (0, 0, 0).
''' @param src The vector to check.
''' @return _TRUE if all components are 0, _FALSE otherwise.
DECLARE FUNCTION Vector3f_IsNull (src AS Vector3f) AS _BYTE

''' @brief Checks if two vectors are equal.
''' @param a First vector.
''' @param b Second vector.
''' @return _TRUE if all components match, _FALSE otherwise.
DECLARE FUNCTION Vector3f_IsEqual (a AS Vector3f, b AS Vector3f) AS _BYTE
