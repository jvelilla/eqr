note
    description: "QR Code constant values and utility functions."

class
    QR_CONSTANTS

feature -- Constants
    qr_version_min: INTEGER = 1
    qr_version_max: INTEGER = 40

feature -- Computation
    buffer_len_for_version (n: INTEGER): INTEGER
            -- Number of bytes needed to store any QR Code up to version `n`.
        require
            valid_n: n >= qr_version_min
            valid_n2: n <= qr_version_max
        do
            Result := (((n * 4 + 17) * (n * 4 + 17) + 7) // 8) + 1
        ensure
            within_bounds: Result >= buffer_len_for_version (qr_version_min)
            within_max: Result <= buffer_len_for_version (qr_version_max)
        end

    buffer_len_max: INTEGER
        do
            Result := buffer_len_for_version (qr_version_max)
        ensure
            positive: Result > 0
        end

end
