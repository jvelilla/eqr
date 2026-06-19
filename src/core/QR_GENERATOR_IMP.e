note
	description: "Implementation of the QR Code generator in pure Eiffel."

class
	QR_GENERATOR_IMP

inherit
	QR_GENERATOR

create
	default_create

feature -- High-level encoding

	encode_text (text: READABLE_STRING_GENERAL; temp_buffer, qrcode: ARRAY [NATURAL_8]; ecl, min_version, max_version, mask: INTEGER; boost_ecl: BOOLEAN): BOOLEAN
			-- Encode UTF-8 `text` into `qrcode` using workspace `temp_buffer`.
		local
			l_helpers: QR_HELPERS
			l_factory: QR_SEGMENT_FACTORY
			l_text_len: INTEGER
			l_buf_len: INTEGER
			l_segs: ARRAY [QR_SEGMENT]
			l_seg: QR_SEGMENT
			i: INTEGER
			l_conv: UTF_CONVERTER
			l_utf8: STRING_8
			l_utf8_len: INTEGER
		do
			l_text_len := text.count
			create l_helpers
			if l_text_len = 0 then
				create l_segs.make_empty
				Result := encode_segments_advanced (l_segs, 0, ecl, min_version, max_version, mask, boost_ecl, temp_buffer, qrcode)
			else
				l_buf_len := l_helpers.buffer_len_for_version (max_version)
				create l_factory
				if l_helpers.is_numeric (text) then
					if l_helpers.calc_segment_buffer_size ({QR_TYPES}.mode_numeric, l_text_len) > l_buf_len then
						qrcode.put (0, 1)
						Result := False
					else
						l_seg := l_factory.make_numeric (text, temp_buffer)
						create l_segs.make_filled (l_seg, 1, 1)
						Result := encode_segments_advanced (l_segs, 1, ecl, min_version, max_version, mask, boost_ecl, temp_buffer, qrcode)
					end
				elseif l_helpers.is_alphanumeric (text) then
					if l_helpers.calc_segment_buffer_size ({QR_TYPES}.mode_alphanumeric, l_text_len) > l_buf_len then
						qrcode.put (0, 1)
						Result := False
					else
						l_seg := l_factory.make_alphanumeric (text, temp_buffer)
						create l_segs.make_filled (l_seg, 1, 1)
						Result := encode_segments_advanced (l_segs, 1, ecl, min_version, max_version, mask, boost_ecl, temp_buffer, qrcode)
					end
				else
					create l_conv
					l_utf8 := l_conv.utf_32_string_to_utf_8_string_8 (text)
					l_utf8_len := l_utf8.count
					if l_utf8_len > l_buf_len then
						qrcode.put (0, 1)
						Result := False
					else
						from
							i := 1
						until
							i > l_utf8_len
						loop
							temp_buffer.put (l_utf8.item (i).code.to_natural_8, i)
							i := i + 1
						end
						create l_seg.make ({QR_TYPES}.mode_byte, l_utf8_len, temp_buffer.area, l_utf8_len * 8)
						create l_segs.make_filled (l_seg, 1, 1)
						Result := encode_segments_advanced (l_segs, 1, ecl, min_version, max_version, mask, boost_ecl, temp_buffer, qrcode)
					end
				end
			end
		end

	encode_binary (data_and_temp: ARRAY [NATURAL_8]; data_len: INTEGER; qrcode: ARRAY [NATURAL_8]; ecl, min_version, max_version, mask: INTEGER; boost_ecl: BOOLEAN): BOOLEAN
			-- Encode binary data into `qrcode`.
		local
			l_helpers: QR_HELPERS
			l_segs: ARRAY [QR_SEGMENT]
			l_seg: QR_SEGMENT
			l_bit_len: INTEGER
		do
			create l_helpers
			l_bit_len := l_helpers.calc_segment_bit_length ({QR_TYPES}.mode_byte, data_len)
			if l_bit_len = -1 then
				qrcode.put (0, 1)
				Result := False
			else
				create l_seg.make ({QR_TYPES}.mode_byte, data_len, data_and_temp.area, l_bit_len)
				create l_segs.make_filled (l_seg, 1, 1)
				Result := encode_segments_advanced (l_segs, 1, ecl, min_version, max_version, mask, boost_ecl, data_and_temp, qrcode)
			end
		end

feature -- Low-level encoding (segments)

	encode_segments (segs: ARRAY [QR_SEGMENT]; len: INTEGER; ecl: INTEGER; temp_buffer, qrcode: ARRAY [NATURAL_8]): BOOLEAN
			-- Encode `segs` into `qrcode`.
		do
			Result := encode_segments_advanced (segs, len, ecl, qr_version_min, qr_version_max, {QR_TYPES}.mask_auto, True, temp_buffer, qrcode)
		end

	encode_segments_advanced (segs: ARRAY [QR_SEGMENT]; len: INTEGER; ecl: INTEGER; min_version, max_version: INTEGER; mask: INTEGER; boost_ecl: BOOLEAN; temp_buffer, qrcode: ARRAY [NATURAL_8]): BOOLEAN
			-- Encode `segs` into `qrcode` with extra configuration.
		local
			l_helpers: QR_HELPERS
			l_version: INTEGER
			l_found: BOOLEAN
			l_data_capacity_bits: INTEGER
			l_data_used_bits: INTEGER
			l_resolved_ecl: INTEGER
			l_resolved_mask: INTEGER
			i, j: INTEGER
			l_bit_len: CELL [INTEGER]
			l_seg: QR_SEGMENT
			l_byte_val: NATURAL_8
			l_bit_val: INTEGER
			l_terminator_bits: INTEGER
			l_pad_byte: NATURAL_8
			l_min_penalty: INTEGER_64
			l_penalty: INTEGER_64
		do
			create l_helpers
			l_version := min_version
			l_found := False
			from
			until
				l_found or l_version > max_version
			loop
				l_data_capacity_bits := l_helpers.get_num_data_codewords (l_version, ecl) * 8
				l_data_used_bits := get_total_bits (segs, len, l_version)
				if l_data_used_bits /= -1 and l_data_used_bits <= l_data_capacity_bits then
					l_found := True
				else
					l_version := l_version + 1
				end
			end

			if not l_found then
				qrcode.put (0, 1)
				Result := False
			else
				l_resolved_ecl := ecl
				if boost_ecl then
					from
						i := {QR_TYPES}.ecc_medium
					until
						i > {QR_TYPES}.ecc_high
					loop
						l_data_capacity_bits := l_helpers.get_num_data_codewords (l_version, i) * 8
						if l_data_used_bits <= l_data_capacity_bits then
							l_resolved_ecl := i
						end
						i := i + 1
					end
				end

				qrcode.fill_with (0)

				create l_bit_len.put (0)
				from
					i := 1
				until
					i > len
				loop
					l_seg := segs.item (i)
					append_bits_to_buffer (l_seg.mode.to_natural_32, 4, qrcode.area, l_bit_len)
					append_bits_to_buffer (l_seg.num_chars.to_natural_32, num_char_count_bits (l_seg.mode, l_version), qrcode.area, l_bit_len)
					if attached l_seg.data as l_data then
						from
							j := 0
						until
							j >= l_seg.bit_length
						loop
							l_byte_val := l_data.item (j // 8)
							l_bit_val := l_byte_val.bit_shift_right (7 - (j \\ 8)).bit_and (1).to_integer_32
							append_bits_to_buffer (l_bit_val.to_natural_32, 1, qrcode.area, l_bit_len)
							j := j + 1
						end
					end
					i := i + 1
				end

				l_data_capacity_bits := l_helpers.get_num_data_codewords (l_version, l_resolved_ecl) * 8
				l_terminator_bits := l_data_capacity_bits - l_bit_len.item
				if l_terminator_bits > 4 then
					l_terminator_bits := 4
				end
				append_bits_to_buffer (0, l_terminator_bits, qrcode.area, l_bit_len)
				append_bits_to_buffer (0, (8 - l_bit_len.item \\ 8) \\ 8, qrcode.area, l_bit_len)

				l_pad_byte := 0xEC
				from
				until
					l_bit_len.item >= l_data_capacity_bits
				loop
					append_bits_to_buffer (l_pad_byte.to_natural_32, 8, qrcode.area, l_bit_len)
					l_pad_byte := l_pad_byte.bit_xor ((0xEC).to_natural_8.bit_xor (0x11))
				end

				add_ecc_and_interleave (qrcode.area, l_version, l_resolved_ecl, temp_buffer.area)
				initialize_function_modules (l_version, qrcode)
				draw_codewords (temp_buffer.area, l_helpers.get_num_raw_data_modules (l_version) // 8, qrcode)
				draw_light_function_modules (qrcode, l_version)
				initialize_function_modules (l_version, temp_buffer)

				l_resolved_mask := mask
				if mask = {QR_TYPES}.mask_auto then
					l_min_penalty := {INTEGER_64}.max_value
					from
						i := 0
					until
						i >= 8
					loop
						apply_mask (temp_buffer, qrcode, i)
						draw_format_bits (l_resolved_ecl, i, qrcode)
						l_penalty := get_penalty_score (qrcode)
						if l_penalty < l_min_penalty then
							l_resolved_mask := i
							l_min_penalty := l_penalty
						end
						apply_mask (temp_buffer, qrcode, i)
						i := i + 1
					end
				end

				apply_mask (temp_buffer, qrcode, l_resolved_mask)
				draw_format_bits (l_resolved_ecl, l_resolved_mask, qrcode)
				Result := True
			end
		end

feature -- Accessors

	get_size (qrcode: ARRAY [NATURAL_8]): INTEGER
			-- Side length of the given QR Code.
		do
			Result := qrcode.item (1).to_integer_32
		end

	get_module (qrcode: ARRAY [NATURAL_8]; x, y: INTEGER): BOOLEAN
			-- Color of module at coordinates (x, y) (True for dark, False for light).
		local
			l_qrsize: INTEGER
		do
			l_qrsize := get_size (qrcode)
			Result := (0 <= x and x < l_qrsize and 0 <= y and y < l_qrsize) and get_module_bounded (qrcode, x, y)
		end

feature {NONE} -- Implementation helpers

	get_module_bounded (qrcode: ARRAY [NATURAL_8]; x, y: INTEGER): BOOLEAN
			-- Assumes coordinates are in bounds.
		local
			l_qrsize: INTEGER
			l_index: INTEGER
			l_byte_idx: INTEGER
			l_bit_idx: INTEGER
			l_val: NATURAL_8
		do
			l_qrsize := qrcode.item (1).to_integer_32
			l_index := y * l_qrsize + x
			l_byte_idx := (l_index // 8) + 2
			l_bit_idx := l_index \\ 8
			l_val := qrcode.item (l_byte_idx)
			Result := l_val.bit_shift_right (l_bit_idx).bit_and (1) /= 0
		end

	set_module_bounded (qrcode: ARRAY [NATURAL_8]; x, y: INTEGER; is_dark: BOOLEAN)
			-- Assumes coordinates are in bounds.
		local
			l_qrsize: INTEGER
			l_index: INTEGER
			l_byte_idx: INTEGER
			l_bit_idx: INTEGER
			l_val: NATURAL_8
			l_mask: NATURAL_8
		do
			l_qrsize := qrcode.item (1).to_integer_32
			l_index := y * l_qrsize + x
			l_byte_idx := (l_index // 8) + 2
			l_bit_idx := l_index \\ 8
			l_val := qrcode.item (l_byte_idx)
			l_mask := (1).to_natural_8.bit_shift_left (l_bit_idx)
			if is_dark then
				qrcode.put (l_val.bit_or (l_mask), l_byte_idx)
			else
				qrcode.put (l_val.bit_and (l_mask.bit_not), l_byte_idx)
			end
		end

	set_module_unbounded (qrcode: ARRAY [NATURAL_8]; x, y: INTEGER; is_dark: BOOLEAN)
		local
			l_qrsize: INTEGER
		do
			l_qrsize := qrcode.item (1).to_integer_32
			if 0 <= x and x < l_qrsize and 0 <= y and y < l_qrsize then
				set_module_bounded (qrcode, x, y, is_dark)
			end
		end

	fill_rectangle (left, top, width, height: INTEGER; qrcode: ARRAY [NATURAL_8])
		local
			dx, dy: INTEGER
		do
			from
				dy := 0
			until
				dy >= height
			loop
				from
					dx := 0
				until
					dx >= width
				loop
					set_module_bounded (qrcode, left + dx, top + dy, True)
					dx := dx + 1
				end
				dy := dy + 1
			end
		end

	append_bits_to_buffer (a_val: NATURAL_32; a_num_bits: INTEGER; a_buffer: SPECIAL [NATURAL_8]; a_bit_len: CELL [INTEGER])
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

	get_total_bits (segs: ARRAY [QR_SEGMENT]; len: INTEGER; version: INTEGER): INTEGER
		local
			l_result_val: INTEGER
			i: INTEGER
			l_ccbits: INTEGER
			l_num_chars: INTEGER
			l_bit_length: INTEGER
		do
			l_result_val := 0
			from
				i := 1
			until
				i > len or l_result_val = -1
			loop
				l_num_chars := segs.item (i).num_chars
				l_bit_length := segs.item (i).bit_length
				l_ccbits := num_char_count_bits (segs.item (i).mode, version)
				if l_ccbits /= -1 and then l_num_chars >= (1).bit_shift_left (l_ccbits) then
					l_result_val := -1
				else
					l_result_val := l_result_val + 4 + l_ccbits + l_bit_length
					if l_result_val > 32767 then
						l_result_val := -1
					end
				end
				i := i + 1
			end
			Result := l_result_val
		end

	num_char_count_bits (mode: INTEGER; version: INTEGER): INTEGER
		local
			l_i: INTEGER
		do
			l_i := (version + 7) // 17
			if mode = {QR_TYPES}.mode_numeric then
				if l_i = 0 then Result := 10 elseif l_i = 1 then Result := 12 else Result := 14 end
			elseif mode = {QR_TYPES}.mode_alphanumeric then
				if l_i = 0 then Result := 9 elseif l_i = 1 then Result := 11 else Result := 13 end
			elseif mode = {QR_TYPES}.mode_byte then
				if l_i = 0 then Result := 8 else Result := 16 end
			elseif mode = {QR_TYPES}.mode_kanji then
				if l_i = 0 then Result := 8 elseif l_i = 1 then Result := 10 else Result := 12 end
			elseif mode = {QR_TYPES}.mode_eci then
				Result := 0
			else
				Result := -1
			end
		end

	get_bit (val: INTEGER; i: INTEGER): BOOLEAN
		do
			Result := val.bit_shift_right (i).bit_and (1) /= 0
		end

	draw_format_bits (a_ecl: INTEGER; a_mask: INTEGER; a_qrcode: ARRAY [NATURAL_8])
		local
			l_table: ARRAY [INTEGER]
			l_data: INTEGER
			l_rem: INTEGER
			i: INTEGER
			l_bits: INTEGER
			l_qrsize: INTEGER
		do
			l_table := << 1, 0, 3, 2 >>
			l_data := l_table.item (a_ecl + 1)
			l_data := l_data.bit_shift_left (3).bit_or (a_mask)
			l_rem := l_data
			from
				i := 0
			until
				i >= 10
			loop
				if l_rem.bit_shift_right (9).bit_and (1) /= 0 then
					l_rem := l_rem.bit_shift_left (1).bit_xor (0x537)
				else
					l_rem := l_rem.bit_shift_left (1)
				end
				i := i + 1
			end
			l_bits := l_data.bit_shift_left (10).bit_or (l_rem).bit_xor (0x5412)

			from
				i := 0
			until
				i > 5
			loop
				set_module_bounded (a_qrcode, 8, i, get_bit (l_bits, i))
				i := i + 1
			end
			set_module_bounded (a_qrcode, 8, 7, get_bit (l_bits, 6))
			set_module_bounded (a_qrcode, 8, 8, get_bit (l_bits, 7))
			set_module_bounded (a_qrcode, 7, 8, get_bit (l_bits, 8))
			from
				i := 9
			until
				i >= 15
			loop
				set_module_bounded (a_qrcode, 14 - i, 8, get_bit (l_bits, i))
				i := i + 1
			end

			l_qrsize := get_size (a_qrcode)
			from
				i := 0
			until
				i >= 8
			loop
				set_module_bounded (a_qrcode, l_qrsize - 1 - i, 8, get_bit (l_bits, i))
				i := i + 1
			end
			from
				i := 8
			until
				i >= 15
			loop
				set_module_bounded (a_qrcode, 8, l_qrsize - 15 + i, get_bit (l_bits, i))
				i := i + 1
			end
			set_module_bounded (a_qrcode, 8, l_qrsize - 8, True)
		end

	initialize_function_modules (a_version: INTEGER; a_qrcode: ARRAY [NATURAL_8])
		local
			l_qrsize: INTEGER
			l_num_align: INTEGER
			l_align_pat_pos: ARRAY [INTEGER]
			i, j: INTEGER
			l_helpers: QR_HELPERS
		do
			l_qrsize := a_version * 4 + 17
			a_qrcode.fill_with (0)
			a_qrcode.put (l_qrsize.to_natural_8, 1)

			fill_rectangle (6, 0, 1, l_qrsize, a_qrcode)
			fill_rectangle (0, 6, l_qrsize, 1, a_qrcode)

			fill_rectangle (0, 0, 9, 9, a_qrcode)
			fill_rectangle (l_qrsize - 8, 0, 8, 9, a_qrcode)
			fill_rectangle (0, l_qrsize - 8, 9, 8, a_qrcode)

			create l_helpers
			create l_align_pat_pos.make_filled (0, 1, 7)
			l_num_align := l_helpers.get_alignment_pattern_positions (a_version, l_align_pat_pos)
			from
				i := 1
			until
				i > l_num_align
			loop
				from
					j := 1
				until
					j > l_num_align
				loop
					if not ((i = 1 and j = 1) or (i = 1 and j = l_num_align) or (i = l_num_align and j = 1)) then
						fill_rectangle (l_align_pat_pos.item (i) - 2, l_align_pat_pos.item (j) - 2, 5, 5, a_qrcode)
					end
					j := j + 1
				end
				i := i + 1
			end

			if a_version >= 7 then
				fill_rectangle (l_qrsize - 11, 0, 3, 6, a_qrcode)
				fill_rectangle (0, l_qrsize - 11, 6, 3, a_qrcode)
			end
		end

	draw_light_function_modules (a_qrcode: ARRAY [NATURAL_8]; a_version: INTEGER)
		local
			l_qrsize: INTEGER
			i, j: INTEGER
			dy, dx: INTEGER
			l_dist: INTEGER
			l_num_align: INTEGER
			l_align_pat_pos: ARRAY [INTEGER]
			l_helpers: QR_HELPERS
			l_rem: INTEGER
			l_bits: INTEGER
			l_k: INTEGER
		do
			l_qrsize := get_size (a_qrcode)
			from
				i := 7
			until
				i >= l_qrsize - 7
			loop
				set_module_bounded (a_qrcode, 6, i, False)
				set_module_bounded (a_qrcode, i, 6, False)
				i := i + 2
			end

			from
				dy := -4
			until
				dy > 4
			loop
				from
					dx := -4
				until
					dx > 4
				loop
					l_dist := dx.abs
					if dy.abs > l_dist then
						l_dist := dy.abs
					end
					if l_dist = 2 or l_dist = 4 then
						set_module_unbounded (a_qrcode, 3 + dx, 3 + dy, False)
						set_module_unbounded (a_qrcode, l_qrsize - 4 + dx, 3 + dy, False)
						set_module_unbounded (a_qrcode, 3 + dx, l_qrsize - 4 + dy, False)
					end
					dx := dx + 1
				end
				dy := dy + 1
			end

			create l_helpers
			create l_align_pat_pos.make_filled (0, 1, 7)
			l_num_align := l_helpers.get_alignment_pattern_positions (a_version, l_align_pat_pos)
			from
				i := 1
			until
				i > l_num_align
			loop
				from
					j := 1
				until
					j > l_num_align
				loop
					if not ((i = 1 and j = 1) or (i = 1 and j = l_num_align) or (i = l_num_align and j = 1)) then
						from
							dy := -1
						until
							dy > 1
						loop
							from
								dx := -1
							until
								dx > 1
							loop
								set_module_bounded (a_qrcode, l_align_pat_pos.item (i) + dx, l_align_pat_pos.item (j) + dy, dx = 0 and dy = 0)
								dx := dx + 1
							end
							dy := dy + 1
						end
					end
					j := j + 1
				end
				i := i + 1
			end

			if a_version >= 7 then
				l_rem := a_version
				from
					i := 0
				until
					i >= 12
				loop
					if l_rem.bit_shift_right (11).bit_and (1) /= 0 then
						l_rem := l_rem.bit_shift_left (1).bit_xor (0x1F25)
					else
						l_rem := l_rem.bit_shift_left (1)
					end
					i := i + 1
				end
				l_bits := a_version.bit_shift_left (12).bit_or (l_rem)

				from
					i := 0
				until
					i >= 6
				loop
					from
						j := 0
					until
						j >= 3
					loop
						l_k := l_qrsize - 11 + j
						set_module_bounded (a_qrcode, l_k, i, l_bits.bit_and (1) /= 0)
						set_module_bounded (a_qrcode, i, l_k, l_bits.bit_and (1) /= 0)
						l_bits := l_bits.bit_shift_right (1)
						j := j + 1
					end
					i := i + 1
				end
			end
		end

	draw_codewords (a_data: SPECIAL [NATURAL_8]; a_data_len: INTEGER; a_qrcode: ARRAY [NATURAL_8])
		local
			l_qrsize: INTEGER
			l_bit_idx: INTEGER
			l_right: INTEGER
			l_vert: INTEGER
			j: INTEGER
			l_x, l_y: INTEGER
			l_upward: BOOLEAN
			l_byte_val: NATURAL_8
			l_dark: BOOLEAN
		do
			l_qrsize := get_size (a_qrcode)
			l_bit_idx := 0
			from
				l_right := l_qrsize - 1
			until
				l_right < 1
			loop
				if l_right = 6 then
					l_right := 5
				end
				from
					l_vert := 0
				until
					l_vert >= l_qrsize
				loop
					from
						j := 0
					until
						j >= 2
					loop
						l_x := l_right - j
						l_upward := (l_right + 1).bit_and (2) = 0
						if l_upward then
							l_y := l_qrsize - 1 - l_vert
						else
							l_y := l_vert
						end

						if not get_module_bounded (a_qrcode, l_x, l_y) and l_bit_idx < a_data_len * 8 then
							l_byte_val := a_data.item (l_bit_idx // 8)
							l_dark := l_byte_val.bit_shift_right (7 - (l_bit_idx \\ 8)).bit_and (1) /= 0
							set_module_bounded (a_qrcode, l_x, l_y, l_dark)
							l_bit_idx := l_bit_idx + 1
						end
						j := j + 1
					end
					l_vert := l_vert + 1
				end
				l_right := l_right - 2
			end
		end

	apply_mask (a_function_modules: ARRAY [NATURAL_8]; a_qrcode: ARRAY [NATURAL_8]; a_mask: INTEGER)
		local
			l_qrsize: INTEGER
			x, y: INTEGER
			l_invert: BOOLEAN
			l_val: BOOLEAN
		do
			l_qrsize := get_size (a_qrcode)
			from
				y := 0
			until
				y >= l_qrsize
			loop
				from
					x := 0
				until
					x >= l_qrsize
				loop
					if not get_module_bounded (a_function_modules, x, y) then
						if a_mask = 0 then
							l_invert := (x + y) \\ 2 = 0
						elseif a_mask = 1 then
							l_invert := y \\ 2 = 0
						elseif a_mask = 2 then
							l_invert := x \\ 3 = 0
						elseif a_mask = 3 then
							l_invert := (x + y) \\ 3 = 0
						elseif a_mask = 4 then
							l_invert := (x // 3 + y // 2) \\ 2 = 0
						elseif a_mask = 5 then
							l_invert := (x * y) \\ 2 + (x * y) \\ 3 = 0
						elseif a_mask = 6 then
							l_invert := ((x * y) \\ 2 + (x * y) \\ 3) \\ 2 = 0
						elseif a_mask = 7 then
							l_invert := (((x + y) \\ 2 + (x * y) \\ 3) \\ 2) = 0
						end

						l_val := get_module_bounded (a_qrcode, x, y)
						set_module_bounded (a_qrcode, x, y, l_val /= l_invert)
					end
					x := x + 1
				end
				y := y + 1
			end
		end

	get_penalty_score (a_qrcode: ARRAY [NATURAL_8]): INTEGER
		local
			l_qrsize: INTEGER
			l_result: INTEGER
			x, y: INTEGER
			l_run_color: BOOLEAN
			l_run_x, l_run_y: INTEGER
			l_run_history: ARRAY [INTEGER]
			l_color: BOOLEAN
			l_dark: INTEGER
			l_total: INTEGER
			l_k: INTEGER
		do
			l_qrsize := get_size (a_qrcode)
			l_result := 0

			from
				y := 0
			until
				y >= l_qrsize
			loop
				l_run_color := False
				l_run_x := 0
				create l_run_history.make_filled (0, 1, 7)
				from
					x := 0
				until
					x >= l_qrsize
				loop
					if get_module_bounded (a_qrcode, x, y) = l_run_color then
						l_run_x := l_run_x + 1
						if l_run_x = 5 then
							l_result := l_result + 3
						elseif l_run_x > 5 then
							l_result := l_result + 1
						end
					else
						finder_penalty_add_history (l_run_x, l_run_history, l_qrsize)
						if not l_run_color then
							l_result := l_result + finder_penalty_count_patterns (l_run_history, l_qrsize) * 40
						end
						l_run_color := get_module_bounded (a_qrcode, x, y)
						l_run_x := 1
					end
					x := x + 1
				end
				l_result := l_result + finder_penalty_terminate_and_count (l_run_color, l_run_x, l_run_history, l_qrsize) * 40
				y := y + 1
			end

			from
				x := 0
			until
				x >= l_qrsize
			loop
				l_run_color := False
				l_run_y := 0
				create l_run_history.make_filled (0, 1, 7)
				from
					y := 0
				until
					y >= l_qrsize
				loop
					if get_module_bounded (a_qrcode, x, y) = l_run_color then
						l_run_y := l_run_y + 1
						if l_run_y = 5 then
							l_result := l_result + 3
						elseif l_run_y > 5 then
							l_result := l_result + 1
						end
					else
						finder_penalty_add_history (l_run_y, l_run_history, l_qrsize)
						if not l_run_color then
							l_result := l_result + finder_penalty_count_patterns (l_run_history, l_qrsize) * 40
						end
						l_run_color := get_module_bounded (a_qrcode, x, y)
						l_run_y := 1
					end
					y := y + 1
				end
				l_result := l_result + finder_penalty_terminate_and_count (l_run_color, l_run_y, l_run_history, l_qrsize) * 40
				x := x + 1
			end

			from
				y := 0
			until
				y >= l_qrsize - 1
			loop
				from
					x := 0
				until
					x >= l_qrsize - 1
				loop
					l_color := get_module_bounded (a_qrcode, x, y)
					if l_color = get_module_bounded (a_qrcode, x + 1, y) and
						l_color = get_module_bounded (a_qrcode, x, y + 1) and
						l_color = get_module_bounded (a_qrcode, x + 1, y + 1) then
						l_result := l_result + 3
					end
					x := x + 1
				end
				y := y + 1
			end

			l_dark := 0
			from
				y := 0
			until
				y >= l_qrsize
			loop
				from
					x := 0
				until
					x >= l_qrsize
				loop
					if get_module_bounded (a_qrcode, x, y) then
						l_dark := l_dark + 1
					end
					x := x + 1
				end
				y := y + 1
			end
			l_total := l_qrsize * l_qrsize
			l_k := ((l_dark * 20 - l_total * 10).abs + l_total - 1) // l_total - 1
			l_result := l_result + l_k * 10
			Result := l_result
		end

	finder_penalty_add_history (a_current_run_length: INTEGER; a_run_history: ARRAY [INTEGER]; a_qrsize: INTEGER)
		local
			i: INTEGER
			l_len: INTEGER
		do
			l_len := a_current_run_length
			if a_run_history.item (1) = 0 then
				l_len := l_len + a_qrsize
			end
			from
				i := 7
			until
				i < 2
			loop
				a_run_history.put (a_run_history.item (i - 1), i)
				i := i - 1
			end
			a_run_history.put (l_len, 1)
		end

	finder_penalty_count_patterns (a_run_history: ARRAY [INTEGER]; a_qrsize: INTEGER): INTEGER
		local
			n: INTEGER
			l_core: BOOLEAN
		do
			n := a_run_history.item (2)
			l_core := n > 0 and a_run_history.item (3) = n and a_run_history.item (4) = n * 3 and a_run_history.item (5) = n and a_run_history.item (6) = n
			if l_core and a_run_history.item (1) >= n * 4 and a_run_history.item (7) >= n then
				Result := Result + 1
			end
			if l_core and a_run_history.item (7) >= n * 4 and a_run_history.item (1) >= n then
				Result := Result + 1
			end
		end

	finder_penalty_terminate_and_count (a_current_run_color: BOOLEAN; a_current_run_length: INTEGER; a_run_history: ARRAY [INTEGER]; a_qrsize: INTEGER): INTEGER
		local
			l_len: INTEGER
		do
			l_len := a_current_run_length
			if a_current_run_color then
				finder_penalty_add_history (l_len, a_run_history, a_qrsize)
				l_len := 0
			end
			l_len := l_len + a_qrsize
			finder_penalty_add_history (l_len, a_run_history, a_qrsize)
			Result := finder_penalty_count_patterns (a_run_history, a_qrsize)
		end

	add_ecc_and_interleave (a_data: SPECIAL [NATURAL_8]; a_version: INTEGER; a_ecl: INTEGER; a_result: SPECIAL [NATURAL_8])
		local
			l_helpers: QR_HELPERS
			l_num_blocks: INTEGER
			l_block_ecc_len: INTEGER
			l_raw_codewords: INTEGER
			l_data_len: INTEGER
			l_num_short_blocks: INTEGER
			l_short_block_data_len: INTEGER
			l_rsdiv: ARRAY [NATURAL_8]
			i, j, k: INTEGER
			l_dat_idx: INTEGER
			l_dat_len: INTEGER
			l_ecc: SPECIAL [NATURAL_8]
		do
			create l_helpers
			l_num_blocks := l_helpers.num_error_correction_blocks (a_ecl, a_version)
			l_block_ecc_len := l_helpers.ecc_codewords_per_block (a_ecl, a_version)
			l_raw_codewords := l_helpers.get_num_raw_data_modules (a_version) // 8
			l_data_len := l_helpers.get_num_data_codewords (a_version, a_ecl)
			l_num_short_blocks := l_num_blocks - (l_raw_codewords \\ l_num_blocks)
			l_short_block_data_len := l_raw_codewords // l_num_blocks - l_block_ecc_len

			create l_rsdiv.make_filled (0, 1, 30)
			l_helpers.reed_solomon_compute_divisor (l_block_ecc_len, l_rsdiv)

			l_dat_idx := 0
			create l_ecc.make_filled (0, l_block_ecc_len)

			from
				i := 0
			until
				i >= l_num_blocks
			loop
				if i < l_num_short_blocks then
					l_dat_len := l_short_block_data_len
				else
					l_dat_len := l_short_block_data_len + 1
				end

				l_helpers.reed_solomon_compute_remainder (a_data, l_dat_idx, l_dat_len, l_rsdiv, l_block_ecc_len, l_ecc)

				from
					j := 0
					k := i
				until
					j >= l_dat_len
				loop
					if j = l_short_block_data_len then
						k := k - l_num_short_blocks
					end
					a_result.put (a_data.item (l_dat_idx + j), k)
					k := k + l_num_blocks
					j := j + 1
				end

				from
					j := 0
					k := l_data_len + i
				until
					j >= l_block_ecc_len
				loop
					a_result.put (l_ecc.item (j), k)
					k := k + l_num_blocks
					j := j + 1
				end

				l_dat_idx := l_dat_idx + l_dat_len
				i := i + 1
			end
		end

end
