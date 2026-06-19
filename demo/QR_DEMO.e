note
	description: "Demo application using the high-level QR_CODE API to generate, print, and save a QR code."

class
	QR_DEMO

create
	make

feature -- Initialization

	make
		local
			l_qr: QR_CODE
			l_text: READABLE_STRING_GENERAL
			l_file: RAW_FILE
		do
			print ("=====================================%N")
			print ("      Eiffel QR Code Generator       %N")
			print ("=====================================%N%N")

			l_text := "https://github.com/nayuki/QR-Code-generator"
			print ({STRING_32} "Encoding text: " + l_text.to_string_32 + "%N%N")

			-- Create high-level QR code object (auto-handles ECC Medium, versions, and masks)
			create l_qr.make (l_text)

			if l_qr.is_valid then
				print ("QR Code generated successfully! (Size: " + l_qr.size.out + "x" + l_qr.size.out + ")%N%N")

				-- Print QR Code block-art to the console (border size 4)
				print (l_qr.to_ascii_art (4))
				print ("%N")

				-- Write SVG to file
				create l_file.make_with_name ("qrcode1.svg")
				l_file.open_write
				l_file.put_string (l_qr.to_svg (4).to_string_8)
				l_file.close
				print ("SVG file saved to: qrcode.svg%N")
			else
				print ("Error: Data does not fit into the maximum version capacity.%N")
			end
		end

end
