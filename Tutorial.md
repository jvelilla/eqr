# Building QR Codes in Eiffel: A Developer's Tutorial

This tutorial guides you through using the pure Eiffel QR Code library (`eqr`) to generate, display, and export custom QR codes. 

We will cover:
1. **Adding the library** to your Eiffel project ECF.
2. **Basic text and URL encoding** with automatic configuration.
3. **Advanced segment-based encoding** (numeric, alphanumeric, byte, and multi-segment).
4. **Rendering the QR code** to the console as ASCII block art.
5. **Exporting the QR code** to a clean, scalable SVG file.

---

## 1. Project Configuration

To use the QR Code library in your Eiffel application, add the `eqr2` library to your Eiffel Configuration File (`.ecf`):

```xml
<system name="my_app" ...>
	<target name="my_app">
		<root class="APPLICATION" feature="make"/>
		<!-- Standard Eiffel Base Library -->
		<library name="base" location="$ISE_LIBRARY\library\base\base.ecf"/>
		
		<!-- Add the Eiffel QR Code Library -->
		<library name="eqr" location="path\to\eqr2.ecf"/>
		
		<!-- Your source code clusters -->
		<cluster name="src" location=".\src\" recursive="true"/>
	</target>
</system>
```

---

## 2. Basic Text & URL Encoding

The easiest way to generate a QR Code is by using `encode_text` from the `QR_GENERATOR` interface. It automatically handles input sanitization, encoding mode detection, and error correction level boosting.

Here is a complete, minimal class example encoding a URL:

```eiffel
class
	APPLICATION

create
	make

feature -- Initialization

	make
		local
			l_gen: QR_GENERATOR_IMP
			l_helpers: QR_HELPERS
			l_temp_buf: ARRAY [NATURAL_8]
			l_qr_buf: ARRAY [NATURAL_8]
			l_ok: BOOLEAN
			l_text: READABLE_STRING_GENERAL
		do
			create l_gen
			create l_helpers

			l_text := "https://github.com/nayuki/QR-Code-generator"

			-- Allocate buffers for version 40 (worst case size)
			create l_temp_buf.make_filled (0, 1, l_helpers.buffer_len_max)
			create l_qr_buf.make_filled (0, 1, l_helpers.buffer_len_max)

			-- Encode text
			l_ok := l_gen.encode_text (
				l_text,
				l_temp_buf,
				l_qr_buf,
				{QR_TYPES}.ecc_medium, -- Error Correction Level
				1,                     -- Minimum QR version
				40,                    -- Maximum QR version
				{QR_TYPES}.mask_auto,  -- Automatically find best mask
				True                   -- Boost ECC level if it fits
			)

			if l_ok then
				print ("QR Code successfully generated! Size: " + l_gen.get_size (l_qr_buf).out + "x" + l_gen.get_size (l_qr_buf).out + "%N")
			else
				print ("Error: Data too large for maximum QR version capacity.%N")
			end
		end

end
```

---

## 3. Error Correction & Masks

The library exposes configuration parameters through the `{QR_TYPES}` constants:

### Error Correction Levels (ECL)
ECL determines how much data corruption the QR Code can recover from. High ECL allows scanning even when portions of the code are dirty or damaged:

| Level | Constant | Recovery Capacity | Use Case |
| :--- | :--- | :--- | :--- |
| **Low** | `{QR_TYPES}.ecc_low` | ~7% of codewords | Clean high-density screens |
| **Medium** | `{QR_TYPES}.ecc_medium` | ~15% of codewords | General print media (Default) |
| **Quartile** | `{QR_TYPES}.ecc_quartile`| ~25% of codewords | Textured surfaces or dirty environments |
| **High** | `{QR_TYPES}.ecc_high` | ~30% of codewords | Logos embedded in QR, rugged environments |

### Masks
Masks are mathematical patterns applied to balance the distribution of dark and light pixels. This prevents scanning sensors from losing tracking.
* Set the mask to `{QR_TYPES}.mask_auto` to programmatically evaluate all 8 masks and pick the one with the lowest penalty score (Highly Recommended).
* Set to specific masks `{QR_TYPES}.mask_0` through `{QR_TYPES}.mask_7` for debugging or special requirements.

---

## 4. Advanced Multi-Segment Encoding

If your data contains blocks of different data types (e.g. a sequence of numbers followed by characters), you can save space by creating custom segments using `QR_SEGMENT_FACTORY` and combining them.

```eiffel
	encode_multi_segments
		local
			l_gen: QR_GENERATOR_IMP
			l_factory: QR_SEGMENT_FACTORY
			l_segs: ARRAY [QR_SEGMENT]
			l_buf_num: ARRAY [NATURAL_8]
			l_buf_alpha: ARRAY [NATURAL_8]
			l_temp_buf: ARRAY [NATURAL_8]
			l_qr_buf: ARRAY [NATURAL_8]
			l_ok: BOOLEAN
			l_helpers: QR_HELPERS
		do
			create l_gen
			create l_factory
			create l_helpers

			-- Create custom segment buffers
			create l_buf_num.make_filled (0, 1, 50)
			create l_buf_alpha.make_filled (0, 1, 50)

			-- Build custom segments
			create l_segs.make_empty
			l_segs.force (l_factory.make_numeric ("123456789", l_buf_num), 1)
			l_segs.force (l_factory.make_alphanumeric ("TESTING", l_buf_alpha), 2)

			create l_temp_buf.make_filled (0, 1, l_helpers.buffer_len_max)
			create l_qr_buf.make_filled (0, 1, l_helpers.buffer_len_max)

			l_ok := l_gen.encode_segments_advanced (
				l_segs,
				l_segs.count,
				{QR_TYPES}.ecc_high,
				1, 40,
				{QR_TYPES}.mask_auto,
				True,
				l_temp_buf,
				l_qr_buf
			)
		end
```

---

## 5. Rendering & Exporting

Once the QR Code is packed into the array, you can inspect modules using `get_module (qrcode, x, y)`. `True` represents a dark module, and `False` represents a light module.

### A. Console Block Art Renderer
Use console character block strings (`██` for dark modules, `  ` for light modules) with a 4-module quiet zone (white border) around the QR code:

```eiffel
	print_qr_to_console (a_gen: QR_GENERATOR; a_qrcode: ARRAY [NATURAL_8])
		local
			l_size: INTEGER
			x, y: INTEGER
		do
			l_size := a_gen.get_size (a_qrcode)
			from
				y := -4 -- Start in the upper quiet zone
			until
				y >= l_size + 4
			loop
				from
					x := -4 -- Start in the left quiet zone
				until
					x >= l_size + 4
				loop
					if 0 <= x and x < l_size and 0 <= y and y < l_size then
						if a_gen.get_module (a_qrcode, x, y) then
							print ("██") -- Dark module
						else
							print ("  ") -- Light module
						end
					else
						print ("  ") -- Quiet zone (light)
					end
					x := x + 1
				end
				print ("%N")
				y := y + 1
			end
		end
```

### B. Vector SVG Exporter
This code generates a scalable, vector-based SVG file representation. It groups all dark modules into a single SVG `<path>` command for compact file sizes and quick loading:

```eiffel
	to_svg (a_gen: QR_GENERATOR; a_qrcode: ARRAY [NATURAL_8]; a_border: INTEGER): STRING
			-- Generate SVG XML content representing the given QR Code.
		require
			border_non_negative: a_border >= 0
		local
			l_size: INTEGER
			l_total: INTEGER
			x, y: INTEGER
			l_path: STRING
		do
			l_size := a_gen.get_size (a_qrcode)
			l_total := l_size + a_border * 2
			
			create l_path.make (1024)
			from
				y := 0
			until
				y >= l_size
			loop
				from
					x := 0
				until
					x >= l_size
				loop
					if a_gen.get_module (a_qrcode, x, y) then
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

	write_svg (a_gen: QR_GENERATOR; a_qrcode: ARRAY [NATURAL_8]; a_border: INTEGER; a_filename: STRING)
			-- Save the QR Code as an SVG file.
		local
			l_file: RAW_FILE
			l_svg: STRING
		do
			l_svg := to_svg (a_gen, a_qrcode, a_border)
			create l_file.make_with_name (a_filename)
			l_file.open_write
			l_file.put_string (l_svg)
			l_file.close
		end
```

---

## 6. Pro-Tips for Eiffel Developers

> [!TIP]
> **Memory Allocation**: Always allocate static buffer sizes once using `QR_HELPERS.buffer_len_max` if you plan to reuse buffers in a loop or performance-sensitive environment to avoid garbage collector overhead.

> [!NOTE]
> **Void Safety**: This library is built under Eiffel's modern **Void Safety** rules. All arguments are attached by default, meaning you do not need to do manual `Void` checks when passing variables.
