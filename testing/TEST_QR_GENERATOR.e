note
	description: "Unit tests for QR_GENERATOR_IMP."

class
	TEST_QR_GENERATOR

create
	make

feature -- Test runner

	make
		local
			l_passed, l_failed: INTEGER
			l_gen: QR_GENERATOR_IMP
			l_temp: ARRAY [NATURAL_8]
			l_qr: ARRAY [NATURAL_8]
			l_helpers: QR_HELPERS
			l_factory: QR_SEGMENT_FACTORY
			l_ok: BOOLEAN
			l_size: INTEGER
			l_segs: ARRAY [QR_SEGMENT]
			l_s1, l_s2: QR_SEGMENT
			l_buf1, l_buf2: ARRAY [NATURAL_8]
		do
			create l_gen
			create l_helpers
			create l_factory
			l_passed := 0
			l_failed := 0

			-- Allocate buffers for version 40 (worst case)
			create l_temp.make_filled (0, 1, l_helpers.buffer_len_max)
			create l_qr.make_filled (0, 1, l_helpers.buffer_len_max)

			-- Test 1: Simple Alphanumeric Text Encoding
			l_ok := l_gen.encode_text ("HELLO WORLD", l_temp, l_qr, {QR_TYPES}.ecc_low, 1, 40, {QR_TYPES}.mask_auto, True)
			if l_ok then
				l_passed := l_passed + 1
				l_size := l_gen.get_size (l_qr)
				if l_size = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end

				-- Check finder patterns (corners are dark, centers are dark, borders are light)
				if l_gen.get_module (l_qr, 0, 0) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
				if not l_gen.get_module (l_qr, 1, 1) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
				if l_gen.get_module (l_qr, 3, 3) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
				if l_gen.get_module (l_qr, l_size - 1, 0) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
				if l_gen.get_module (l_qr, 0, l_size - 1) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			else
				l_failed := l_failed + 5
			end

			-- Test 2: Binary Mode Encoding
			l_temp.fill_with (0)
			l_qr.fill_with (0)
			-- load some test bytes: "12345" in ASCII
			l_temp.put (49, 1)
			l_temp.put (50, 2)
			l_temp.put (51, 3)
			l_temp.put (52, 4)
			l_temp.put (53, 5)

			l_ok := l_gen.encode_binary (l_temp, 5, l_qr, {QR_TYPES}.ecc_medium, 1, 5, {QR_TYPES}.mask_0, False)
			if l_ok then
				l_passed := l_passed + 1
				if l_gen.get_size (l_qr) = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 2
			end

			-- Test 3: Multiple Segment Encoding (Numeric + Alphanumeric)
			create l_buf1.make_filled (0, 1, 50)
			create l_buf2.make_filled (0, 1, 50)
			l_s1 := l_factory.make_numeric ("12345", l_buf1)
			l_s2 := l_factory.make_alphanumeric ("ABC", l_buf2)

			create l_segs.make_empty
			l_segs.force (l_s1, 1)
			l_segs.force (l_s2, 2)

			l_temp.fill_with (0)
			l_qr.fill_with (0)

			l_ok := l_gen.encode_segments_advanced (l_segs, 2, {QR_TYPES}.ecc_quartile, 1, 5, {QR_TYPES}.mask_auto, True, l_temp, l_qr)
			if l_ok then
				l_passed := l_passed + 1
				if l_gen.get_size (l_qr) = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 2
			end

			-- Test 4: Unicode Text Encoding (STRING_32 and non-ASCII chars)
			l_temp.fill_with (0)
			l_qr.fill_with (0)
			l_ok := l_gen.encode_text ({STRING_32} "HÉLLO WÖRLD", l_temp, l_qr, {QR_TYPES}.ecc_low, 1, 40, {QR_TYPES}.mask_auto, True)
			if l_ok then
				l_passed := l_passed + 1
				l_size := l_gen.get_size (l_qr)
				if l_size >= 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 2
			end

			-- Output results
			io.put_string ("QR_GENERATOR tests: ")
			io.put_integer (l_passed)
			io.put_string (" passed, ")
			io.put_integer (l_failed)
			io.put_string (" failed.")
			io.put_new_line
		end

end
