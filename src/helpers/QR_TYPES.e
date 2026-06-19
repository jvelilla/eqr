note
    description: "Symbolic constants for ECC, masks, and modes. Follow eiffel-style naming."

class
    QR_TYPES

feature -- Error correction levels (ordered)
    ecc_low: INTEGER = 0
    ecc_medium: INTEGER = 1
    ecc_quartile: INTEGER = 2
    ecc_high: INTEGER = 3

feature -- Mask patterns
    mask_auto: INTEGER = -1
    mask_0: INTEGER = 0
    mask_1: INTEGER = 1
    mask_2: INTEGER = 2
    mask_3: INTEGER = 3
    mask_4: INTEGER = 4
    mask_5: INTEGER = 5
    mask_6: INTEGER = 6
    mask_7: INTEGER = 7

feature -- Segment encoding modes
    mode_numeric: INTEGER = 1
    mode_alphanumeric: INTEGER = 2
    mode_byte: INTEGER = 4
    mode_kanji: INTEGER = 8
    mode_eci: INTEGER = 7

end
