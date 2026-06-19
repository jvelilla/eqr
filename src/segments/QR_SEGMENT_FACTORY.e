note
	description: "Segment factory features to encode bytes, numeric, alphanumeric, and ECI data."

class
	QR_SEGMENT_FACTORY

feature -- Factory features

	make_bytes (a_data: detachable ARRAY [NATURAL_8]; a_len: INTEGER; a_buf: ARRAY [NATURAL_8]): QR_SEGMENT
			-- Create a segment representing the given binary data encoded in byte mode.
		require
			data_not_void_unless_empty: a_len = 0 or a_data /= Void
			len_non_negative: a_len >= 0
			buf_large_enough: a_buf.count >= calc_segment_buffer_size ({QR_TYPES}.mode_byte, a_len)
		local
			i: INTEGER
		do
			if a_len > 0 and attached a_data as l_data then
				from
					i := 1
				until
					i > a_len
				loop
					a_buf.put (l_data.item (i), i)
					i := i + 1
				end
			end
			create Result.make ({QR_TYPES}.mode_byte, a_len, a_buf.area, a_len * 8)
		ensure
			mode_is_byte: Result.mode = {QR_TYPES}.mode_byte
			num_chars_set: Result.num_chars = a_len
			bit_length_set: Result.bit_length = a_len * 8
			data_buffer_set: Result.data = a_buf.area
		end

	make_numeric (a_digits: READABLE_STRING_GENERAL; a_buf: ARRAY [NATURAL_8]): QR_SEGMENT
			-- Create a segment representing the given string of decimal digits encoded in numeric mode.
		require
			all_digits: is_numeric (a_digits)
			buf_large_enough: a_buf.count >= calc_segment_buffer_size ({QR_TYPES}.mode_numeric, a_digits.count)
		local
			l_bit_len_cell: CELL [INTEGER]
			l_accum_data: NATURAL_32
			l_accum_count: INTEGER
			i: INTEGER
			l_code: INTEGER
			l_digits_len: INTEGER
			l_bit_len: INTEGER
		do
			l_digits_len := a_digits.count
			l_bit_len := calc_segment_bit_length ({QR_TYPES}.mode_numeric, l_digits_len)
			if l_bit_len > 0 then
				a_buf.fill_with (0)
			end
			create l_bit_len_cell.put (0)
			l_accum_data := 0
			l_accum_count := 0
			from
				i := 1
			until
				i > l_digits_len
			loop
				l_code := a_digits.item (i).code
				l_accum_data := l_accum_data * 10 + (l_code - 48).to_natural_32
				l_accum_count := l_accum_count + 1
				if l_accum_count = 3 then
					append_bits_to_buffer (l_accum_data, 10, a_buf.area, l_bit_len_cell)
					l_accum_data := 0
					l_accum_count := 0
				end
				i := i + 1
			end
			if l_accum_count > 0 then
				append_bits_to_buffer (l_accum_data, l_accum_count * 3 + 1, a_buf.area, l_bit_len_cell)
			end
			create Result.make ({QR_TYPES}.mode_numeric, l_digits_len, a_buf.area, l_bit_len_cell.item)
		ensure
			mode_is_numeric: Result.mode = {QR_TYPES}.mode_numeric
			num_chars_set: Result.num_chars = a_digits.count
			bit_length_exact: Result.bit_length = calc_segment_bit_length ({QR_TYPES}.mode_numeric, a_digits.count)
			data_buffer_set: Result.data = a_buf.area
		end

	make_alphanumeric (a_text: READABLE_STRING_GENERAL; a_buf: ARRAY [NATURAL_8]): QR_SEGMENT
			-- Create a segment representing the given text string encoded in alphanumeric mode.
		require
			all_alphanumeric: is_alphanumeric (a_text)
			buf_large_enough: a_buf.count >= calc_segment_buffer_size ({QR_TYPES}.mode_alphanumeric, a_text.count)
		local
			l_bit_len_cell: CELL [INTEGER]
			l_accum_data: NATURAL_32
			l_accum_count: INTEGER
			i: INTEGER
			l_char: CHARACTER_32
			l_text_len: INTEGER
			l_bit_len: INTEGER
			l_charset: STRING_32
			l_val: INTEGER
		do
			l_charset := {STRING_32} "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%%*+-./:"
			l_text_len := a_text.count
			l_bit_len := calc_segment_bit_length ({QR_TYPES}.mode_alphanumeric, l_text_len)
			if l_bit_len > 0 then
				a_buf.fill_with (0)
			end
			create l_bit_len_cell.put (0)
			l_accum_data := 0
			l_accum_count := 0
			from
				i := 1
			until
				i > l_text_len
			loop
				l_char := a_text.item (i)
				l_val := l_charset.index_of (l_char, 1) - 1
				l_accum_data := l_accum_data * 45 + l_val.to_natural_32
				l_accum_count := l_accum_count + 1
				if l_accum_count = 2 then
					append_bits_to_buffer (l_accum_data, 11, a_buf.area, l_bit_len_cell)
					l_accum_data := 0
					l_accum_count := 0
				end
				i := i + 1
			end
			if l_accum_count > 0 then
				append_bits_to_buffer (l_accum_data, 6, a_buf.area, l_bit_len_cell)
			end
			create Result.make ({QR_TYPES}.mode_alphanumeric, l_text_len, a_buf.area, l_bit_len_cell.item)
		ensure
			mode_is_alphanumeric: Result.mode = {QR_TYPES}.mode_alphanumeric
			num_chars_set: Result.num_chars = a_text.count
			bit_length_exact: Result.bit_length = calc_segment_bit_length ({QR_TYPES}.mode_alphanumeric, a_text.count)
			data_buffer_set: Result.data = a_buf.area
		end

	make_eci (a_assign_val: INTEGER; a_buf: ARRAY [NATURAL_8]): QR_SEGMENT
			-- Create a segment representing an Extended Channel Interpretation (ECI) designator.
		require
			assign_val_non_negative: a_assign_val >= 0
			assign_val_in_range: a_assign_val < 1000000
			buf_large_enough: a_buf.count >= 3
		local
			l_bit_len_cell: CELL [INTEGER]
		do
			create l_bit_len_cell.put (0)
			if a_assign_val < 128 then
				a_buf.fill_with (0)
				append_bits_to_buffer (a_assign_val.to_natural_32, 8, a_buf.area, l_bit_len_cell)
			elseif a_assign_val < 16384 then
				a_buf.fill_with (0)
				append_bits_to_buffer (2, 2, a_buf.area, l_bit_len_cell)
				append_bits_to_buffer (a_assign_val.to_natural_32, 14, a_buf.area, l_bit_len_cell)
			else
				a_buf.fill_with (0)
				append_bits_to_buffer (6, 3, a_buf.area, l_bit_len_cell)
				append_bits_to_buffer ((a_assign_val // 1024).to_natural_32, 11, a_buf.area, l_bit_len_cell)
				append_bits_to_buffer ((a_assign_val \\ 1024).to_natural_32, 10, a_buf.area, l_bit_len_cell)
			end
			create Result.make ({QR_TYPES}.mode_eci, 0, a_buf.area, l_bit_len_cell.item)
		ensure
			mode_is_eci: Result.mode = {QR_TYPES}.mode_eci
			num_chars_zero: Result.num_chars = 0
			data_buffer_set: Result.data = a_buf.area
		end

feature -- Queries

	append_bits_to_buffer (a_val: NATURAL_32; a_num_bits: INTEGER; a_buffer: SPECIAL [NATURAL_8]; a_bit_len: CELL [INTEGER])
			-- Append `a_num_bits` low-order bits of `a_val` to `a_buffer`.
		require
			valid_num_bits: a_num_bits >= 0 and a_num_bits <= 16
		local
			i: INTEGER
			l_byte_idx: INTEGER
			l_bit_idx: INTEGER
			l_bit: NATURAL_8
		do
			from
				i := a_num_bits - 1
			until
				i < 0
			loop
				l_byte_idx := a_bit_len.item // 8
				l_bit_idx := a_bit_len.item \\ 8
				l_bit := (a_val.bit_shift_right (i).bit_and (1)).as_natural_8
				l_bit := l_bit.bit_shift_left (7 - l_bit_idx)
				a_buffer.put (a_buffer.item (l_byte_idx).bit_or (l_bit), l_byte_idx)
				a_bit_len.put (a_bit_len.item + 1)
				i := i - 1
			end
		end

	calc_segment_buffer_size (a_mode: INTEGER; a_num_chars: INTEGER): INTEGER
		local
			l_helpers: QR_HELPERS
		do
			create l_helpers
			Result := l_helpers.calc_segment_buffer_size (a_mode, a_num_chars)
		end

	calc_segment_bit_length (a_mode: INTEGER; a_num_chars: INTEGER): INTEGER
		local
			l_helpers: QR_HELPERS
		do
			create l_helpers
			Result := l_helpers.calc_segment_bit_length (a_mode, a_num_chars)
		end

	is_numeric (a_text: READABLE_STRING_GENERAL): BOOLEAN
		local
			l_helpers: QR_HELPERS
		do
			create l_helpers
			Result := l_helpers.is_numeric (a_text)
		end

	is_alphanumeric (a_text: READABLE_STRING_GENERAL): BOOLEAN
		local
			l_helpers: QR_HELPERS
		do
			create l_helpers
			Result := l_helpers.is_alphanumeric (a_text)
		end

end
