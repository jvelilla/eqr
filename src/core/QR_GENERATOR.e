note
    description: "High-level QR generator API (deferred). Implementations must satisfy contracts."

deferred class
    QR_GENERATOR

inherit
    QR_CONSTANTS

feature -- High-level encoding
    encode_text (text: READABLE_STRING_GENERAL; temp_buffer, qrcode: ARRAY [NATURAL_8]; ecl, min_version, max_version, mask: INTEGER; boost_ecl: BOOLEAN): BOOLEAN
            -- Encode UTF-8 `text` into `qrcode` using workspace `temp_buffer`.
        require
            valid_version_range: qr_version_min <= min_version and min_version <= max_version and max_version <= qr_version_max
            valid_ecl: ecl >= 0 and ecl <= 3
            valid_mask: mask >= -1 and mask <= 7
            buffers_large_enough: temp_buffer.count >= buffer_len_for_version (max_version) and qrcode.count >= buffer_len_for_version (max_version)
            buffers_not_aliased: temp_buffer /= qrcode
        deferred
        end

    encode_binary (data_and_temp: ARRAY [NATURAL_8]; data_len: INTEGER; qrcode: ARRAY [NATURAL_8]; ecl, min_version, max_version, mask: INTEGER; boost_ecl: BOOLEAN): BOOLEAN
        require
            data_len_non_negative: data_len >= 0
            valid_version_range: qr_version_min <= min_version and min_version <= max_version and max_version <= qr_version_max
            valid_ecl: ecl >= 0 and ecl <= 3
            valid_mask: mask >= -1 and mask <= 7
            buffer_large_enough: data_and_temp.count >= buffer_len_for_version (max_version)
            qrcode_large_enough: qrcode.count >= buffer_len_for_version (max_version)
            buffers_not_aliased: data_and_temp /= qrcode
            data_fits_in_buffer: data_len <= data_and_temp.count
        deferred
        end

feature -- Low-level encoding (segments)
    encode_segments (segs: ARRAY [QR_SEGMENT]; len: INTEGER; ecl: INTEGER; temp_buffer, qrcode: ARRAY [NATURAL_8]): BOOLEAN
        require
            len_non_negative: len >= 0
            valid_ecl: ecl >= 0 and ecl <= 3
            temp_buffer_large_enough: temp_buffer.count >= buffer_len_max
            qrcode_large_enough: qrcode.count >= buffer_len_max
            buffers_not_aliased: temp_buffer /= qrcode
        deferred
        end

	encode_segments_advanced (segs: ARRAY [QR_SEGMENT]; len: INTEGER; ecl: INTEGER; min_version, max_version: INTEGER; mask: INTEGER; boost_ecl: BOOLEAN; temp_buffer, qrcode: ARRAY [NATURAL_8]): BOOLEAN
		require
			len_non_negative: len >= 0
			valid_version_range: qr_version_min <= min_version and min_version <= max_version and max_version <= qr_version_max
			valid_ecl: ecl >= 0 and ecl <= 3
			valid_mask: mask >= -1 and mask <= 7
			temp_buffer_large_enough: temp_buffer.count >= buffer_len_for_version (max_version)
			qrcode_large_enough: qrcode.count >= buffer_len_for_version (max_version)
			buffers_not_aliased: temp_buffer /= qrcode
		deferred
		end

feature -- Accessors

	get_size (qrcode: ARRAY [NATURAL_8]): INTEGER
			-- Side length of the given QR Code.
		require
			qrcode_initialized: qrcode.item (1) >= qr_version_min * 4 + 17 and qrcode.item (1) <= qr_version_max * 4 + 17
		deferred
		ensure
			result_in_range: Result >= 21 and Result <= 177
			result_odd: Result \\ 2 = 1
		end

	get_module (qrcode: ARRAY [NATURAL_8]; x, y: INTEGER): BOOLEAN
			-- Color of module at coordinates (x, y) (True for dark, False for light).
		deferred
		ensure
			out_of_bounds_is_light: (x < 0 or x >= get_size (qrcode) or y < 0 or y >= get_size (qrcode)) implies not Result
		end

end
