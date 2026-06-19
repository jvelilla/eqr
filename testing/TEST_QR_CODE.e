note
	description: "Unit tests for the high-level QR_CODE API class."

class
	TEST_QR_CODE

create
	make

feature -- Test runner

	make
		local
			l_passed, l_failed: INTEGER
			l_qr: QR_CODE
			l_buf: ARRAY [NATURAL_8]
			l_svg: STRING_32
			l_ascii: STRING_32
		do
			l_passed := 0
			l_failed := 0

			io.put_string ("Starting TEST_QR_CODE...%N")

			-- Test 1: Simple make
			create l_qr.make ("HELLO WORLD")
			if l_qr.is_valid then
				l_passed := l_passed + 1
				if l_qr.size = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end

				-- Check some standard modules (corners of finder pattern)
				if l_qr.is_dark (0, 0) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
				if l_qr.is_light (1, 1) then l_passed := l_passed + 1 else l_failed := l_failed + 1 end
			else
				l_failed := l_failed + 4
			end

			-- Test 2: make_with_error_correction (high)
			create l_qr.make_with_error_correction ("HELLO", {QR_TYPES}.ecc_high)
			if l_qr.is_valid then
				l_passed := l_passed + 1
				if l_qr.size = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 2
			end

			-- Test 3: make_from_binary
			create l_buf.make_filled (0, 1, 5)
			l_buf.put (49, 1)
			l_buf.put (50, 2)
			l_buf.put (51, 3)
			l_buf.put (52, 4)
			l_buf.put (53, 5)

			create l_qr.make_from_binary (l_buf, {QR_TYPES}.ecc_medium)
			if l_qr.is_valid then
				l_passed := l_passed + 1
				if l_qr.size = 21 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 2
			end

			-- Test 4: to_svg and to_ascii_art
			create l_qr.make ("TEST")
			if l_qr.is_valid then
				l_passed := l_passed + 1
				l_svg := l_qr.to_svg (4)
				if l_svg.count > 0 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end

				l_ascii := l_qr.to_ascii_art (4)
				if l_ascii.count > 0 then
					l_passed := l_passed + 1
				else
					l_failed := l_failed + 1
				end
			else
				l_failed := l_failed + 3
			end

			-- Output results
			io.put_string ("QR_CODE tests: ")
			io.put_integer (l_passed)
			io.put_string (" passed, ")
			io.put_integer (l_failed)
			io.put_string (" failed.")
			io.put_new_line
		end

end
