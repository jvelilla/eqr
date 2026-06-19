note
	description: "Helper computations for segment bit lengths, buffer sizes, and Galois Field calculations."

class
	QR_HELPERS

inherit
	QR_CONSTANTS

feature -- Lookups

	ecc_codewords_per_block (a_ecl: INTEGER; a_version: INTEGER): INTEGER
			-- Number of ECC codewords per block for `a_ecl` at `a_version`.
		require
			valid_ecl: a_ecl >= 0 and a_ecl <= 3
			valid_version: a_version >= 1 and a_version <= 40
		do
			Result := Ecc_codewords_per_block_array.item (a_ecl * 40 + a_version)
		end

	num_error_correction_blocks (a_ecl: INTEGER; a_version: INTEGER): INTEGER
			-- Number of error correction blocks for `a_ecl` at `a_version`.
		require
			valid_ecl: a_ecl >= 0 and a_ecl <= 3
			valid_version: a_version >= 1 and a_version <= 40
		do
			Result := Num_error_correction_blocks_array.item (a_ecl * 40 + a_version)
		end

feature -- Calculation

	calc_segment_bit_length (a_mode: INTEGER; a_num_chars: INTEGER): INTEGER
			-- Return number of bits required to store `a_num_chars` in `a_mode`.
			-- Return -1 on overflow or unknown mode.
		require
			num_chars_non_negative: a_num_chars >= 0
		local
			l_groups, l_rem, l_rem_bits: INTEGER
		do
			if a_num_chars > 32767 then
				Result := -1
			else
				if a_mode = {QR_TYPES}.mode_numeric then
					l_groups := a_num_chars // 3
					l_rem := a_num_chars \\ 3
					l_rem_bits := 0
					if l_rem = 1 then
						l_rem_bits := 4
					elseif l_rem = 2 then
						l_rem_bits := 7
					end
					Result := l_groups * 10 + l_rem_bits

				elseif a_mode = {QR_TYPES}.mode_alphanumeric then
					l_groups := a_num_chars // 2
					l_rem := a_num_chars \\ 2
					Result := l_groups * 11 + l_rem * 6

				elseif a_mode = {QR_TYPES}.mode_byte then
					if a_num_chars > 32767 // 8 then
						Result := -1
					else
						Result := a_num_chars * 8
					end

				elseif a_mode = {QR_TYPES}.mode_kanji then
					if a_num_chars > 32767 // 13 then
						Result := -1
					else
						Result := a_num_chars * 13
					end

				elseif a_mode = {QR_TYPES}.mode_eci then
					Result := 0

				else
					Result := -1
				end

				if Result /= -1 and Result > 32767 then
					Result := -1
				end
			end
		ensure
			overflow_or_valid: Result = -1 or (Result >= 0 and Result <= 32767)
		end

	calc_segment_buffer_size (a_mode: INTEGER; a_num_chars: INTEGER): INTEGER
			-- Number of bytes needed to hold the encoded bits for a segment.
			-- Returns -1 on overflow.
		require
			num_chars_non_negative: a_num_chars >= 0
			eci_num_chars_zero: a_mode = {QR_TYPES}.mode_eci implies a_num_chars = 0
		local
			l_bits: INTEGER
		do
			if a_mode = {QR_TYPES}.mode_eci then
				if a_num_chars = 0 then
					Result := 3
				else
					Result := -1
				end
			else
				l_bits := calc_segment_bit_length (a_mode, a_num_chars)
				if l_bits = -1 then
					Result := -1
				else
					if l_bits > 32767 then
						Result := -1
					else
						Result := (l_bits + 7) // 8
					end
				end
			end
		ensure
			overflow_sentinel: Result = -1 or (Result >= 0 and Result <= 4096)
			exact_for_non_eci: a_mode /= {QR_TYPES}.mode_eci implies Result = (calc_segment_bit_length (a_mode, a_num_chars) + 7) // 8
			worst_case_for_eci: a_mode = {QR_TYPES}.mode_eci implies Result = 3
		end

	get_num_raw_data_modules (a_ver: INTEGER): INTEGER
			-- Number of raw data modules for version `a_ver`.
		require
			valid_version: a_ver >= qr_version_min and a_ver <= qr_version_max
		local
			l_num_align: INTEGER
		do
			Result := (16 * a_ver + 128) * a_ver + 64
			if a_ver >= 2 then
				l_num_align := a_ver // 7 + 2
				Result := Result - ((25 * l_num_align - 10) * l_num_align - 55)
				if a_ver >= 7 then
					Result := Result - 36
				end
			end
		ensure
			result_bounded: Result >= 208 and Result <= 29648
		end

	get_num_data_codewords (a_version: INTEGER; a_ecl: INTEGER): INTEGER
			-- Number of data codewords (excluding ECC) for `a_version` and `a_ecl`.
		require
			valid_version: a_version >= qr_version_min and a_version <= qr_version_max
			valid_ecl: a_ecl >= 0 and a_ecl <= 3
		do
			Result := get_num_raw_data_modules (a_version) // 8
				- ecc_codewords_per_block (a_ecl, a_version)
				* num_error_correction_blocks (a_ecl, a_version)
		ensure
			result_positive: Result >= 9
			result_bounded: Result <= 2956
		end

	get_alignment_pattern_positions (a_version: INTEGER; a_result_array: ARRAY [INTEGER]): INTEGER
			-- Alignment pattern positions for `a_version` stored in `a_result_array`.
		require
			valid_version: a_version >= qr_version_min and a_version <= qr_version_max
			result_large_enough: a_result_array.count >= 7
		local
			l_num_align: INTEGER
			l_step: INTEGER
			i: INTEGER
			l_pos: INTEGER
		do
			if a_version = 1 then
				Result := 0
			else
				l_num_align := a_version // 7 + 2
				l_step := (a_version * 8 + l_num_align * 3 + 5) // (l_num_align * 4 - 4) * 2
				l_pos := a_version * 4 + 10
				from
					i := l_num_align - 1
				until
					i < 1
				loop
					a_result_array.put (l_pos, i + 1)
					l_pos := l_pos - l_step
					i := i - 1
				end
				a_result_array.put (6, 1)
				Result := l_num_align
			end
		ensure
			count_for_v1: a_version = 1 implies Result = 0
			count_range: Result >= 0 and Result <= 7
		end

feature -- Validations

	is_numeric (a_text: READABLE_STRING_GENERAL): BOOLEAN
			-- Can `a_text` be encoded as numeric?
		local
			i: INTEGER
			l_char: CHARACTER_32
		do
			Result := True
			from
				i := 1
			until
				i > a_text.count or not Result
			loop
				l_char := a_text.item (i)
				Result := l_char >= '0' and l_char <= '9'
				i := i + 1
			end
		end

	is_alphanumeric (a_text: READABLE_STRING_GENERAL): BOOLEAN
			-- Can `a_text` be encoded as alphanumeric?
		local
			l_charset: STRING_32
			i: INTEGER
			l_char: CHARACTER_32
		do
			l_charset := {STRING_32} "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%%*+-./:"
			Result := True
			from
				i := 1
			until
				i > a_text.count or not Result
			loop
				l_char := a_text.item (i)
				Result := l_charset.has (l_char)
				i := i + 1
			end
		end

feature -- Galois Field Math

	reed_solomon_multiply (x: NATURAL_8; y: NATURAL_8): NATURAL_8
			-- Galois Field multiplication modulo GF(2^8/0x11D).
		local
			z: NATURAL_8
			i: INTEGER
			sh: NATURAL_8
			bit: NATURAL_8
		do
			z := 0
			from
				i := 7
			until
				i < 0
			loop
				sh := z.bit_shift_right (7)
				z := z.bit_shift_left (1)
				if sh /= 0 then
					z := z.bit_xor (0x1D)
				end
				bit := y.bit_shift_right (i).bit_and (1)
				if bit /= 0 then
					z := z.bit_xor (x)
				end
				i := i - 1
			end
			Result := z
		ensure
			commutativity: Result = reed_solomon_multiply (y, x)
			zero_absorbing: x = 0 implies Result = 0
			one_identity: x = 1 implies Result = y
		end

	reed_solomon_compute_divisor (a_degree: INTEGER; a_result: ARRAY [NATURAL_8])
			-- Compute RS generator polynomial and store in `a_result` (1-based).
		require
			valid_degree: a_degree >= 1 and a_degree <= 30
			result_large_enough: a_result.count >= a_degree
		local
			i, j: INTEGER
			l_root: NATURAL_8
		do
			a_result.fill_with (0)
			a_result.put (1, a_degree)
			l_root := 1
			from
				i := 0
			until
				i >= a_degree
			loop
				from
					j := 1
				until
					j > a_degree
				loop
					a_result.put (reed_solomon_multiply (a_result.item (j), l_root), j)
					if j < a_degree then
						a_result.put (a_result.item (j).bit_xor (a_result.item (j + 1)), j)
					end
					j := j + 1
				end
				l_root := reed_solomon_multiply (l_root, 2)
				i := i + 1
			end
		end

	reed_solomon_compute_remainder (a_data: SPECIAL [NATURAL_8]; a_start_idx: INTEGER; a_data_len: INTEGER; a_generator: ARRAY [NATURAL_8]; a_degree: INTEGER; a_result: SPECIAL [NATURAL_8])
			-- Compute Reed-Solomon ECC remainder polynomial.
		require
			valid_degree: a_degree >= 1 and a_degree <= 30
			generator_large_enough: a_generator.count >= a_degree
			result_large_enough: a_result.count >= a_degree
		local
			i, j: INTEGER
			l_factor: NATURAL_8
		do
			from
				i := 0
			until
				i >= a_degree
			loop
				a_result.put (0, i)
				i := i + 1
			end

			from
				i := 0
			until
				i >= a_data_len
			loop
				l_factor := a_data.item (a_start_idx + i).bit_xor (a_result.item (0))
				from
					j := 0
				until
					j >= a_degree - 1
				loop
					a_result.put (a_result.item (j + 1), j)
					j := j + 1
				end
				a_result.put (0, a_degree - 1)
				from
					j := 0
				until
					j >= a_degree
				loop
					a_result.put (a_result.item (j).bit_xor (reed_solomon_multiply (a_generator.item (j + 1), l_factor)), j)
					j := j + 1
				end
				i := i + 1
			end
		end

feature {NONE} -- Constants

	Ecc_codewords_per_block_array: ARRAY [INTEGER]
		once
			Result := <<
				-- ecl = 0 (Low): 1..40
				7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30,
				-- ecl = 1 (Medium): 1..40
				10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
				-- ecl = 2 (Quartile): 1..40
				13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30,
				-- ecl = 3 (High): 1..40
				17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30
			>>
		end

	Num_error_correction_blocks_array: ARRAY [INTEGER]
		once
			Result := <<
				-- ecl = 0 (Low): 1..40
				1, 1, 1, 1, 1, 2, 2, 2, 2, 4,  4,  4,  4,  4,  6,  6,  6,  6,  7,  8,  8,  9,  9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25,
				-- ecl = 1 (Medium): 1..40
				1, 1, 1, 2, 2, 4, 4, 4, 5, 5,  5,  8,  9,  9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49,
				-- ecl = 2 (Quartile): 1..40
				1, 1, 2, 2, 4, 4, 6, 6, 8, 8,  8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68,
				-- ecl = 3 (High): 1..40
				1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81
			>>
		end

end
