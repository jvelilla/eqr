note
	description: "First-class representation of a QR Code, encapsulating grid generation, parameters, and formats."

class
	QR_CODE

create
	make,
	make_with_error_correction,
	make_from_binary,
	make_from_segments

feature {NONE} -- Initialization

	make (a_text: READABLE_STRING_GENERAL)
			-- Create a QR code from text using ECC Medium.
		do
			make_with_error_correction (a_text, {QR_TYPES}.ecc_medium)
		end

	make_with_error_correction (a_text: READABLE_STRING_GENERAL; a_error_correction_level: INTEGER)
			-- Create a QR code from text with a specific error correction level.
		require
			valid_error_correction_level: a_error_correction_level >= 0 and a_error_correction_level <= 3
		local
			l_gen: QR_GENERATOR_IMP
			l_helpers: QR_HELPERS
			l_temp_buf: ARRAY [NATURAL_8]
			l_qr_buf: ARRAY [NATURAL_8]
			l_ok: BOOLEAN
		do
			create l_helpers
			create l_gen
			create l_temp_buf.make_filled (0, 1, l_helpers.buffer_len_max)
			create l_qr_buf.make_filled (0, 1, l_helpers.buffer_len_max)

			l_ok := l_gen.encode_text (
				a_text,
				l_temp_buf,
				l_qr_buf,
				a_error_correction_level,
				1,
				40,
				{QR_TYPES}.mask_auto,
				True
			)

			if l_ok then
				is_valid := True
				initialize_grid (l_qr_buf, l_gen.get_size (l_qr_buf))
			else
				is_valid := False
				create grid.make_empty
				size := 0
			end
		end

	make_from_binary (a_data: ARRAY [NATURAL_8]; a_error_correction_level: INTEGER)
			-- Create a QR code from binary data.
		require
			valid_error_correction_level: a_error_correction_level >= 0 and a_error_correction_level <= 3
		local
			l_gen: QR_GENERATOR_IMP
			l_helpers: QR_HELPERS
			l_temp_buf: ARRAY [NATURAL_8]
			l_qr_buf: ARRAY [NATURAL_8]
			l_ok: BOOLEAN
		do
			create l_helpers
			create l_gen
			create l_temp_buf.make_filled (0, 1, l_helpers.buffer_len_max)
			-- Copy binary data into temp buffer at start
			l_temp_buf.subcopy (a_data, a_data.lower, a_data.upper, 1)

			create l_qr_buf.make_filled (0, 1, l_helpers.buffer_len_max)

			l_ok := l_gen.encode_binary (
				l_temp_buf,
				a_data.count,
				l_qr_buf,
				a_error_correction_level,
				1,
				40,
				{QR_TYPES}.mask_auto,
				True
			)

			if l_ok then
				is_valid := True
				initialize_grid (l_qr_buf, l_gen.get_size (l_qr_buf))
			else
				is_valid := False
				create grid.make_empty
				size := 0
			end
		end

	make_from_segments (a_segments: ARRAY [QR_SEGMENT]; a_error_correction_level: INTEGER)
			-- Create a QR code from custom segments.
		require
			valid_error_correction_level: a_error_correction_level >= 0 and a_error_correction_level <= 3
		local
			l_gen: QR_GENERATOR_IMP
			l_helpers: QR_HELPERS
			l_temp_buf: ARRAY [NATURAL_8]
			l_qr_buf: ARRAY [NATURAL_8]
			l_ok: BOOLEAN
		do
			create l_helpers
			create l_gen
			create l_temp_buf.make_filled (0, 1, l_helpers.buffer_len_max)
			create l_qr_buf.make_filled (0, 1, l_helpers.buffer_len_max)

			l_ok := l_gen.encode_segments_advanced (
				a_segments,
				a_segments.count,
				a_error_correction_level,
				1,
				40,
				{QR_TYPES}.mask_auto,
				True,
				l_temp_buf,
				l_qr_buf
			)

			if l_ok then
				is_valid := True
				initialize_grid (l_qr_buf, l_gen.get_size (l_qr_buf))
			else
				is_valid := False
				create grid.make_empty
				size := 0
			end
		end

feature -- Status Report

	is_valid: BOOLEAN
			-- Is the QR code valid and successfully generated?

feature -- Access

	size: INTEGER
			-- Side length of the QR Code grid.

	is_dark (a_x, a_y: INTEGER): BOOLEAN
			-- Is the module at coordinates (a_x, a_y) dark?
		require
			valid_instance: is_valid
			valid_x: a_x >= 0 and a_x < size
			valid_y: a_y >= 0 and a_y < size
		local
			l_index: INTEGER
			l_byte_idx: INTEGER
			l_bit_idx: INTEGER
			l_val: NATURAL_8
		do
			l_index := a_y * size + a_x
			l_byte_idx := (l_index // 8) + 2
			l_bit_idx := l_index \\ 8
			l_val := grid.item (l_byte_idx)
			Result := l_val.bit_shift_right (l_bit_idx).bit_and (1) /= 0
		end

	is_light (a_x, a_y: INTEGER): BOOLEAN
			-- Is the module at coordinates (a_x, a_y) light?
		require
			valid_instance: is_valid
			valid_x: a_x >= 0 and a_x < size
			valid_y: a_y >= 0 and a_y < size
		do
			Result := not is_dark (a_x, a_y)
		end

feature -- Output

	to_svg (a_border: INTEGER): STRING_32
			-- SVG representation of the QR code with given border size.
		require
			valid_instance: is_valid
			border_non_negative: a_border >= 0
		local
			l_total: INTEGER
			x, y: INTEGER
			l_path: STRING_32
		do
			l_total := size + a_border * 2
			create l_path.make (1024)
			from
				y := 0
			until
				y >= size
			loop
				from
					x := 0
				until
					x >= size
				loop
					if is_dark (x, y) then
						l_path.append ("M")
						l_path.append ((x + a_border).out)
						l_path.append (",")
						l_path.append ((y + a_border).out)
						l_path.append ("h1v1h-1z")
					end
					x := x + 1
				end
				y := y + 1
			end

			create Result.make (2048)
			Result.append ("<?xml version=%"1.0%" encoding=%"UTF-8%"?>%N")
			Result.append ("<!DOCTYPE svg PUBLIC %"-//W3C//DTD SVG 1.1//EN%" %"http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd%">%N")
			Result.append ("<svg xmlns=%"http://www.w3.org/2000/svg%" version=%"1.1%" viewBox=%"0 0 ")
			Result.append (l_total.out)
			Result.append (" ")
			Result.append (l_total.out)
			Result.append ("%" stroke=%"none%" width=%"")
			Result.append ((l_total * 8).out)
			Result.append ("%" height=%"")
			Result.append ((l_total * 8).out)
			Result.append ("%">%N")
			Result.append ("%T<rect width=%"100%%%" height=%"100%%%" fill=%"#FFFFFF%"/>%N")
			Result.append ("%T<path d=%"")
			Result.append (l_path)
			Result.append ("%" fill=%"#000000%"/>%N")
			Result.append ("</svg>%N")
		end

	to_ascii_art (a_border: INTEGER): STRING_32
			-- Console block representation of the QR code with given border size.
		require
			valid_instance: is_valid
			border_non_negative: a_border >= 0
		local
			x, y: INTEGER
		do
			create Result.make (2048)
			from
				y := - a_border
			until
				y >= size + a_border
			loop
				from
					x := - a_border
				until
					x >= size + a_border
				loop
					if 0 <= x and x < size and 0 <= y and y < size then
						if is_dark (x, y) then
							Result.append ("██")
						else
							Result.append ("  ")
						end
					else
						Result.append ("  ")
					end
					x := x + 1
				end
				Result.append ("%N")
				y := y + 1
			end
		end

feature {NONE} -- Implementation

	grid: ARRAY [NATURAL_8]
			-- The compact generated QR Code grid data.

	initialize_grid (a_qr_buf: ARRAY [NATURAL_8]; a_size: INTEGER)
			-- Copy only the active portion of the QR code buffer to grid.
		local
			l_bytes_needed: INTEGER
		do
			size := a_size
			l_bytes_needed := (size * size + 7) // 8 + 2
			create grid.make_filled (0, 1, l_bytes_needed)
			grid.subcopy (a_qr_buf, 1, l_bytes_needed, 1)
		end

end
