note
	description: "Unit tests for QR_HELPERS and QR_SEGMENT_FACTORY with output flushing."

class
	TEST_QR_HELPERS

create
	make

feature -- Test runner

	make
		local
			l_passed, l_failed: INTEGER
			l_qr_helpers: QR_HELPERS
			l_factory: QR_SEGMENT_FACTORY
			l_align: ARRAY [INTEGER]
			l_buf: ARRAY [NATURAL_8]
			l_seg: QR_SEGMENT
			l_generator: ARRAY [NATURAL_8]
			l_data: SPECIAL [NATURAL_8]
			l_result: SPECIAL [NATURAL_8]
		do
			io.put_string ("Starting TEST_QR_HELPERS...%N")
			io.output.flush
			create l_qr_helpers
			create l_factory
			l_passed := 0
			l_failed := 0

			io.put_string ("Running original calc checks...%N")
			io.output.flush
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_numeric, 1) = 4 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_numeric, 2) = 7 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_numeric, 3) = 10 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_alphanumeric, 1) = 6 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_alphanumeric, 2) = 11 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_byte, 5) = 40 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_kanji, 2) = 26 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_eci, 0) = 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_buffer_size ({QR_TYPES}.mode_numeric, 1) = 1 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_buffer_size ({QR_TYPES}.mode_eci, 0) = 3 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.calc_segment_bit_length ({QR_TYPES}.mode_byte, 40000) = -1 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running raw data modules checks...%N")
			io.output.flush
			if l_qr_helpers.get_num_raw_data_modules (1) = 208 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.get_num_raw_data_modules (2) = 359 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.get_num_raw_data_modules (40) = 29648 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running data codewords checks...%N")
			io.output.flush
			if l_qr_helpers.get_num_data_codewords (1, {QR_TYPES}.ecc_low) = 19 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.get_num_data_codewords (40, {QR_TYPES}.ecc_high) = 1276 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running alignment pattern positions checks...%N")
			io.output.flush
			create l_align.make_filled (0, 1, 7)
			if l_qr_helpers.get_alignment_pattern_positions (1, l_align) = 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.get_alignment_pattern_positions (2, l_align) = 2 and l_align.item (1) = 6 and l_align.item (2) = 18 then
				l_passed := l_passed + 1
			else
				l_failed := l_failed + 1
			end

			io.put_string ("Running GF multiply checks...%N")
			io.output.flush
			if l_qr_helpers.reed_solomon_multiply (0, 5) = 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.reed_solomon_multiply (5, 0) = 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.reed_solomon_multiply (1, 9) = 9 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.reed_solomon_multiply (2, 2) = 4 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.reed_solomon_multiply (128, 2) = 29 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running RS divisor checks...%N")
			io.output.flush
			create l_generator.make_filled (0, 1, 5)
			l_qr_helpers.reed_solomon_compute_divisor (5, l_generator)
			if l_generator.item (5) /= 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running RS remainder checks...%N")
			io.output.flush
			create l_data.make_filled (0, 10)
			create l_result.make_filled (0, 5)
			l_qr_helpers.reed_solomon_compute_remainder (l_data, 0, 10, l_generator, 5, l_result)
			if l_result.item (0) = 0 and l_result.item (4) = 0 then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running string validation checks...%N")
			io.output.flush
			if l_qr_helpers.is_numeric ("12345") then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if not l_qr_helpers.is_numeric ("12a45") then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if l_qr_helpers.is_alphanumeric ("ABC 123 $%%*+-./:") then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			if not l_qr_helpers.is_alphanumeric ("abc") then l_passed := l_passed + 1 else l_failed := l_failed + 1 end

			io.put_string ("Running segment factory checks...%N")
			io.output.flush
			create l_buf.make_filled (0, 1, 100)
			l_seg := l_factory.make_numeric ("123456", l_buf)
			if l_seg.mode = {QR_TYPES}.mode_numeric and l_seg.num_chars = 6 and l_seg.bit_length = 20 then
				l_passed := l_passed + 1
			else
				l_failed := l_failed + 1
			end

			l_seg := l_factory.make_alphanumeric ("HELLO", l_buf)
			if l_seg.mode = {QR_TYPES}.mode_alphanumeric and l_seg.num_chars = 5 and l_seg.bit_length = 28 then
				l_passed := l_passed + 1
			else
				l_failed := l_failed + 1
			end

			l_seg := l_factory.make_eci (1234, l_buf)
			if l_seg.mode = {QR_TYPES}.mode_eci and l_seg.num_chars = 0 and l_seg.bit_length = 16 then
				l_passed := l_passed + 1
			else
				l_failed := l_failed + 1
			end

			-- Output results
			io.put_string ("QR_HELPERS and QR_SEGMENT_FACTORY tests: ")
			io.put_integer (l_passed)
			io.put_string (" passed, ")
			io.put_integer (l_failed)
			io.put_string (" failed.")
			io.put_new_line
			io.output.flush
		end

end
