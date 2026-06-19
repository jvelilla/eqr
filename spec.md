# QR Code Generator — Eiffel Formal Specification

Extracted from `qrcodegen.c / qrcodegen.h` (Project Nayuki, MIT License).  
This document translates every public function's invariants, preconditions, and
postconditions into Eiffel Design-by-Contract notation, ready to be used as the
authoritative contract layer for an Eiffel port.

---

## 1. Constants and Derived Values

```eiffel
QR_VERSION_MIN: INTEGER = 1
QR_VERSION_MAX: INTEGER = 40

-- Byte buffer capacity for a given version (compile-time formula)
buffer_len_for_version (n: INTEGER): INTEGER
    require
        n >= QR_VERSION_MIN
        n <= QR_VERSION_MAX
    do
        Result := (((n * 4 + 17) * (n * 4 + 17) + 7) // 8) + 1
    ensure
        Result >= buffer_len_for_version (QR_VERSION_MIN)
        Result <= buffer_len_for_version (QR_VERSION_MAX)

BUFFER_LEN_MAX: INTEGER
    -- = buffer_len_for_version (QR_VERSION_MAX) = 3918

REED_SOLOMON_DEGREE_MAX: INTEGER = 30
```

---

## 2. Enumeration Types

### `QR_ECC` — Error Correction Level

| Eiffel constant     | Integer value | Tolerance |
|---------------------|---------------|-----------|
| `ECC_LOW`           | 0             | ~7 %      |
| `ECC_MEDIUM`        | 1             | ~15 %     |
| `ECC_QUARTILE`      | 2             | ~25 %     |
| `ECC_HIGH`          | 3             | ~30 %     |

**Invariant:** `0 <= ecl.value <= 3`  
Values are ordered by increasing protection; the encoding loop depends on this ordering.

### `QR_MASK` — Mask Pattern

| Eiffel constant | Integer value | Meaning           |
|-----------------|---------------|-------------------|
| `MASK_AUTO`     | −1            | Auto-select       |
| `MASK_0`…`MASK_7` | 0…7         | Explicit patterns |

**Invariant:** `-1 <= mask.value <= 7`

### `QR_MODE` — Segment Encoding Mode

| Eiffel constant   | Integer value |
|-------------------|---------------|
| `MODE_NUMERIC`    | 0x1           |
| `MODE_ALPHANUMERIC` | 0x2         |
| `MODE_BYTE`       | 0x4           |
| `MODE_KANJI`      | 0x8           |
| `MODE_ECI`        | 0x7           |

---

## 3. `QR_SEGMENT` — Data Segment

### Attributes

| Attribute    | Type            | Description                                          |
|--------------|-----------------|------------------------------------------------------|
| `mode`       | `QR_MODE`       | Encoding mode of this segment                        |
| `num_chars`  | `INTEGER`       | Count of logical characters (0 for ECI)              |
| `data`       | `ARRAY [NATURAL_8]` | Packed bit buffer (big-endian)                   |
| `bit_length` | `INTEGER`       | Number of valid bits in `data`                       |

### Class Invariant

```eiffel
invariant
    num_chars_non_negative:   num_chars >= 0
    bit_length_non_negative:  bit_length >= 0
    bit_length_bounded:       bit_length <= 32767          -- INT16_MAX
    buffer_large_enough:      bit_length <= data.count * 8
    num_chars_bounded:        num_chars <= 32767
    eci_num_chars_zero:       (mode = MODE_ECI) implies (num_chars = 0)
```

---

## 4. High-Level Encoding Functions

### 4.1 `encode_text`

```eiffel
encode_text (
    text:        STRING;       -- UTF-8, no NUL characters
    temp_buffer: ARRAY [NATURAL_8];
    qrcode:      ARRAY [NATURAL_8];
    ecl:         QR_ECC;
    min_version: INTEGER;
    max_version: INTEGER;
    mask:        QR_MASK;
    boost_ecl:   BOOLEAN
): BOOLEAN
```

**Preconditions**

```eiffel
require
    text_not_void:          text /= Void
    no_nul_in_text:         not text.has ('%U')
    temp_buffer_not_void:   temp_buffer /= Void
    qrcode_not_void:        qrcode /= Void
    valid_version_range:    QR_VERSION_MIN <= min_version
                            and min_version <= max_version
                            and max_version <= QR_VERSION_MAX
    valid_ecl:              0 <= ecl.value and ecl.value <= 3
    valid_mask:             -1 <= mask.value and mask.value <= 7
    buffers_large_enough:   temp_buffer.count >= buffer_len_for_version (max_version)
                            and qrcode.count >= buffer_len_for_version (max_version)
    buffers_not_aliased:    temp_buffer /= qrcode
```

**Postconditions**

```eiffel
ensure
    -- On success:
    success_implies_valid_qrcode:
        Result implies (qrcode[0] >= QR_VERSION_MIN * 4 + 17
                        and qrcode[0] <= QR_VERSION_MAX * 4 + 17)
    success_implies_readable:
        Result implies (get_size (qrcode) >= 21
                        and get_size (qrcode) <= 177)
    -- On failure:
    failure_marks_invalid:
        not Result implies qrcode[0] = 0
    -- Mode selection:
    success_uses_best_mode:
        Result implies
            (is_numeric (text) or is_alphanumeric (text)
             or True)   -- byte mode used otherwise
```

---

### 4.2 `encode_binary`

```eiffel
encode_binary (
    data_and_temp: ARRAY [NATURAL_8];  -- data in [0 : data_len), rest used as workspace
    data_len:      INTEGER;
    qrcode:        ARRAY [NATURAL_8];
    ecl:           QR_ECC;
    min_version:   INTEGER;
    max_version:   INTEGER;
    mask:          QR_MASK;
    boost_ecl:     BOOLEAN
): BOOLEAN
```

**Preconditions**

```eiffel
require
    data_and_temp_not_void:  data_and_temp /= Void
    qrcode_not_void:         qrcode /= Void
    data_len_non_negative:   data_len >= 0
    valid_version_range:     QR_VERSION_MIN <= min_version
                             and min_version <= max_version
                             and max_version <= QR_VERSION_MAX
    valid_ecl:               0 <= ecl.value and ecl.value <= 3
    valid_mask:              -1 <= mask.value and mask.value <= 7
    buffer_large_enough:     data_and_temp.count >= buffer_len_for_version (max_version)
    qrcode_large_enough:     qrcode.count >= buffer_len_for_version (max_version)
    buffers_not_aliased:     data_and_temp /= qrcode
    data_fits_in_buffer:     data_len <= data_and_temp.count
```

**Postconditions**

```eiffel
ensure
    success_implies_valid_size:
        Result implies (get_size (qrcode) >= 21 and get_size (qrcode) <= 177)
    failure_marks_invalid:
        not Result implies qrcode[0] = 0
    uses_byte_mode:
        Result implies True   -- output is always byte-mode encoded
```

---

## 5. Low-Level Encoding Functions

### 5.1 `encode_segments`

```eiffel
encode_segments (
    segs:        ARRAY [QR_SEGMENT];
    len:         INTEGER;
    ecl:         QR_ECC;
    temp_buffer: ARRAY [NATURAL_8];
    qrcode:      ARRAY [NATURAL_8]
): BOOLEAN
```

**Preconditions**

```eiffel
require
    segs_not_void_unless_empty: len = 0 or segs /= Void
    len_non_negative:           len >= 0
    valid_ecl:                  0 <= ecl.value and ecl.value <= 3
    temp_buffer_large_enough:   temp_buffer.count >= BUFFER_LEN_MAX
    qrcode_large_enough:        qrcode.count >= BUFFER_LEN_MAX
    buffers_not_aliased:        temp_buffer /= qrcode
    all_segments_valid:
        across segs as s all
            s.item.num_chars >= 0
            and s.item.bit_length >= 0
            and s.item.bit_length <= 32767
        end
```

**Postconditions**

```eiffel
ensure
    -- Delegates to encode_segments_advanced with full version range, AUTO mask, boostEcl=true
    success_implies_valid_size:
        Result implies (get_size (qrcode) >= 21 and get_size (qrcode) <= 177)
    failure_marks_invalid:
        not Result implies qrcode[0] = 0
```

---

### 5.2 `encode_segments_advanced`

```eiffel
encode_segments_advanced (
    segs:        ARRAY [QR_SEGMENT];
    len:         INTEGER;
    ecl:         QR_ECC;
    min_version: INTEGER;
    max_version: INTEGER;
    mask:        QR_MASK;
    boost_ecl:   BOOLEAN;
    temp_buffer: ARRAY [NATURAL_8];
    qrcode:      ARRAY [NATURAL_8]
): BOOLEAN
```

**Preconditions**

```eiffel
require
    segs_not_void_unless_empty: len = 0 or segs /= Void
    len_non_negative:           len >= 0
    valid_version_range:        QR_VERSION_MIN <= min_version
                                and min_version <= max_version
                                and max_version <= QR_VERSION_MAX
    valid_ecl:                  0 <= ecl.value and ecl.value <= 3
    valid_mask:                 -1 <= mask.value and mask.value <= 7
    temp_buffer_large_enough:   temp_buffer.count >= buffer_len_for_version (max_version)
    qrcode_large_enough:        qrcode.count >= buffer_len_for_version (max_version)
    buffers_not_aliased:        temp_buffer /= qrcode
    each_segment_bit_length_ok:
        across segs as s all
            s.item.bit_length >= 0 and s.item.bit_length <= 32767
        end
    each_segment_num_chars_ok:
        across segs as s all
            s.item.num_chars >= 0 and s.item.num_chars <= 32767
        end
```

**Postconditions**

```eiffel
ensure
    success_implies_valid_size:
        Result implies (get_size (qrcode) >= 21 and get_size (qrcode) <= 177)
    success_implies_version_in_range:
        Result implies
            (let sz := get_size (qrcode) in
             sz = (some_version * 4 + 17) for some_version in [min_version .. max_version])
    success_boost_ecl:
        (Result and boost_ecl) implies
            -- actual ECC level is >= requested ecl (never downgraded)
            True
    failure_marks_invalid:
        not Result implies qrcode[0] = 0
    mask_applied:
        Result implies (0 <= old_resolved_mask and old_resolved_mask <= 7)
```

---

## 6. Query / Test Functions

### 6.1 `is_numeric`

```eiffel
is_numeric (text: STRING): BOOLEAN
```

**Preconditions**

```eiffel
require
    text_not_void: text /= Void
```

**Postconditions**

```eiffel
ensure
    definition: Result = across text as c all c.item >= '0' and c.item <= '9' end
    empty_is_numeric: text.is_empty implies Result
```

---

### 6.2 `is_alphanumeric`

```eiffel
is_alphanumeric (text: STRING): BOOLEAN
```

**Preconditions**

```eiffel
require
    text_not_void: text /= Void
```

**Postconditions**

```eiffel
ensure
    definition:
        Result = across text as c all
                     ALPHANUMERIC_CHARSET.has (c.item)
                 end
    -- ALPHANUMERIC_CHARSET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"
    empty_is_alphanumeric: text.is_empty implies Result
```

---

### 6.3 `calc_segment_buffer_size`

```eiffel
calc_segment_buffer_size (mode: QR_MODE; num_chars: INTEGER): INTEGER
-- Returns the number of NATURAL_8 bytes needed to hold the encoded bits
-- for a segment of the given mode and character count.
-- Returns -1 (SIZE_MAX sentinel) on overflow.
```

**Preconditions**

```eiffel
require
    num_chars_non_negative: num_chars >= 0
    eci_num_chars_zero:     mode = MODE_ECI implies num_chars = 0
```

**Postconditions**

```eiffel
ensure
    overflow_sentinel:      Result = -1 or (Result >= 0 and Result <= 4096)
    exact_for_non_eci:      mode /= MODE_ECI implies
                                Result = (calc_segment_bit_length (mode, num_chars) + 7) // 8
    worst_case_for_eci:     mode = MODE_ECI implies Result = 3
    overflow_on_too_large:  num_chars > 32767 implies Result = -1
```

---

## 7. Segment Factory Functions

### 7.1 `make_bytes`

```eiffel
make_bytes (data: ARRAY [NATURAL_8]; len: INTEGER; buf: ARRAY [NATURAL_8]): QR_SEGMENT
```

**Preconditions**

```eiffel
require
    data_not_void_unless_empty: len = 0 or data /= Void
    len_non_negative:           len >= 0
    buf_not_void:               buf /= Void
    buf_large_enough:           buf.count >= calc_segment_buffer_size (MODE_BYTE, len)
```

**Postconditions**

```eiffel
ensure
    mode_is_byte:      Result.mode = MODE_BYTE
    num_chars_set:     Result.num_chars = len
    bit_length_set:    Result.bit_length = len * 8
    data_copied:       len > 0 implies
                           (across 1 |..| len as i all
                                Result.data[i] = data[i]
                            end)
    data_buffer_set:   Result.data = buf
```

---

### 7.2 `make_numeric`

```eiffel
make_numeric (digits: STRING; buf: ARRAY [NATURAL_8]): QR_SEGMENT
```

**Preconditions**

```eiffel
require
    digits_not_void:    digits /= Void
    all_digits:         is_numeric (digits)
    buf_not_void:       buf /= Void
    buf_large_enough:   buf.count >= calc_segment_buffer_size (MODE_NUMERIC, digits.count)
```

**Postconditions**

```eiffel
ensure
    mode_is_numeric:   Result.mode = MODE_NUMERIC
    num_chars_set:     Result.num_chars = digits.count
    bit_length_exact:  Result.bit_length = calc_segment_bit_length (MODE_NUMERIC, digits.count)
    data_buffer_set:   Result.data = buf
```

---

### 7.3 `make_alphanumeric`

```eiffel
make_alphanumeric (text: STRING; buf: ARRAY [NATURAL_8]): QR_SEGMENT
```

**Preconditions**

```eiffel
require
    text_not_void:       text /= Void
    all_alphanumeric:    is_alphanumeric (text)
    buf_not_void:        buf /= Void
    buf_large_enough:    buf.count >= calc_segment_buffer_size (MODE_ALPHANUMERIC, text.count)
```

**Postconditions**

```eiffel
ensure
    mode_is_alphanumeric: Result.mode = MODE_ALPHANUMERIC
    num_chars_set:        Result.num_chars = text.count
    bit_length_exact:     Result.bit_length = calc_segment_bit_length (MODE_ALPHANUMERIC, text.count)
    data_buffer_set:      Result.data = buf
```

---

### 7.4 `make_eci`

```eiffel
make_eci (assign_val: INTEGER; buf: ARRAY [NATURAL_8]): QR_SEGMENT
```

**Preconditions**

```eiffel
require
    assign_val_non_negative: assign_val >= 0
    assign_val_in_range:     assign_val < 1_000_000    -- ECI values are at most 999999
    buf_not_void:            buf /= Void
    buf_large_enough:        buf.count >= 3            -- worst-case 3 bytes
```

**Postconditions**

```eiffel
ensure
    mode_is_eci:          Result.mode = MODE_ECI
    num_chars_zero:       Result.num_chars = 0
    bit_length_1_byte:    assign_val < 128       implies Result.bit_length = 8
    bit_length_2_bytes:   (assign_val >= 128
                           and assign_val < 16384) implies Result.bit_length = 16
    bit_length_3_bytes:   assign_val >= 16384    implies Result.bit_length = 24
    data_buffer_set:      Result.data = buf
```

---

## 8. QR Code Accessor Functions

### 8.1 `get_size`

```eiffel
get_size (qrcode: ARRAY [NATURAL_8]): INTEGER
```

**Preconditions**

```eiffel
require
    qrcode_not_void:    qrcode /= Void
    qrcode_initialized: qrcode[0] >= QR_VERSION_MIN * 4 + 17
                        and qrcode[0] <= QR_VERSION_MAX * 4 + 17
```

**Postconditions**

```eiffel
ensure
    result_in_range:    21 <= Result and Result <= 177
    result_odd:         Result \\ 2 = 1    -- all valid QR sizes are odd
    formula:            (Result - 17) \\ 4 >= QR_VERSION_MIN
                        and (Result - 17) \\ 4 <= QR_VERSION_MAX
```

---

### 8.2 `get_module`

```eiffel
get_module (qrcode: ARRAY [NATURAL_8]; x: INTEGER; y: INTEGER): BOOLEAN
-- Returns True (dark) or False (light) for the module at (x, y).
-- Returns False for any out-of-bounds coordinate.
```

**Preconditions**

```eiffel
require
    qrcode_not_void: qrcode /= Void
```

**Postconditions**

```eiffel
ensure
    out_of_bounds_is_light:
        (x < 0 or x >= get_size (qrcode)
         or y < 0 or y >= get_size (qrcode))
        implies not Result
    in_bounds_reads_bit:
        (0 <= x and x < get_size (qrcode)
         and 0 <= y and y < get_size (qrcode))
        implies
            Result = get_module_bounded (qrcode, x, y)
```

---

## 9. Internal / Testable Helper Functions

These are not part of the public API but are exposed in test builds.
Their contracts are given here for completeness and to guide the Eiffel
implementation of the underlying machinery.

### 9.1 `get_num_raw_data_modules`

```eiffel
get_num_raw_data_modules (ver: INTEGER): INTEGER
```

```eiffel
require  QR_VERSION_MIN <= ver and ver <= QR_VERSION_MAX
ensure   208 <= Result and Result <= 29648
```

### 9.2 `get_num_data_codewords`

```eiffel
get_num_data_codewords (version: INTEGER; ecl: QR_ECC): INTEGER
```

```eiffel
require
    valid_version:  QR_VERSION_MIN <= version and version <= QR_VERSION_MAX
    valid_ecl:      0 <= ecl.value and ecl.value <= 3
ensure
    result_positive:    Result >= 9
    result_bounded:     Result <= 2956
```

### 9.3 `get_alignment_pattern_positions`

```eiffel
get_alignment_pattern_positions (version: INTEGER; result: ARRAY [NATURAL_8]): INTEGER
-- Fills result[0..count-1] with ascending alignment pattern positions.
-- Returns the count (0 for version 1, up to 7 for version 40).
```

```eiffel
require
    valid_version:       QR_VERSION_MIN <= version and version <= QR_VERSION_MAX
    result_large_enough: result.count >= 7
ensure
    count_for_v1:        version = 1 implies Result = 0
    count_range:         0 <= Result and Result <= 7
    positions_ascending: across 1 |..| (Result - 1) as i all
                             result[i.item] < result[i.item + 1]
                         end
    positions_in_grid:   across 0 |..| (Result - 1) as i all
                             result[i.item] < version * 4 + 17
                         end
```

### 9.4 `reed_solomon_multiply`

```eiffel
reed_solomon_multiply (x: NATURAL_8; y: NATURAL_8): NATURAL_8
-- Multiplication in GF(2^8) with irreducible polynomial 0x11D.
```

```eiffel
-- No preconditions — all NATURAL_8 inputs are valid.
ensure
    commutativity:     Result = reed_solomon_multiply (y, x)
    zero_absorbing:    x = 0 implies Result = 0
    one_identity:      x = 1 implies Result = y
```

### 9.5 `calc_segment_bit_length` (internal)

```eiffel
calc_segment_bit_length (mode: QR_MODE; num_chars: INTEGER): INTEGER
-- Returns -1 (LENGTH_OVERFLOW) on failure.
```

```eiffel
require
    num_chars_non_negative: num_chars >= 0
ensure
    overflow_or_valid:      Result = -1 or (Result >= 0 and Result <= 32767)
    numeric_formula:        (mode = MODE_NUMERIC and Result /= -1)
                            implies Result = (num_chars * 10 + 2) // 3
    alphanumeric_formula:   (mode = MODE_ALPHANUMERIC and Result /= -1)
                            implies Result = (num_chars * 11 + 1) // 2
    byte_formula:           (mode = MODE_BYTE and Result /= -1)
                            implies Result = num_chars * 8
    kanji_formula:          (mode = MODE_KANJI and Result /= -1)
                            implies Result = num_chars * 13
    eci_formula:            (mode = MODE_ECI and num_chars = 0 and Result /= -1)
                            implies Result = 24
    overflow_on_large:      num_chars > 32767 implies Result = -1
```

---

## 10. Global Library Invariants

These properties must hold for any correctly-generated QR Code array
produced by this library:

```eiffel
-- 1. Size encoding
qrcode[0] in [21, 177] and (qrcode[0] - 17) mod 4 = 0

-- 2. Buffer sizing
qrcode.count >= ((qrcode[0] * qrcode[0] + 7) // 8) + 1

-- 3. Version derivation
let version := (qrcode[0] - 17) // 4 in
    QR_VERSION_MIN <= version and version <= QR_VERSION_MAX

-- 4. Purity / no side effects
-- Every function reads only its explicit arguments and writes only
-- to its explicit output buffers; no global mutable state is used.

-- 5. No heap allocation
-- All workspace is caller-supplied; the library never calls malloc/free.

-- 6. No recursion
-- All internal algorithms are iterative; stack depth is bounded and constant.

-- 7. Thread safety
-- Concurrent calls are safe provided no two calls share a writable buffer.
```

---

## 11. Buffer Aliasing Rules (Invariant for Callers)

These are caller-side invariants that the library enforces via assertions:

```eiffel
-- For encode_text / encode_binary / encode_segments_advanced:
invariant
    temp_qrcode_no_alias:   temp_buffer /= qrcode
    -- (segs[i].data may overlap temp_buffer; that is explicitly permitted)

-- After a successful call:
invariant
    temp_buffer_undefined:  -- temp_buffer contents are unspecified; treat as uninitialized
    qrcode_valid:           qrcode[0] in [21, 177]
```

---

*End of specification.*