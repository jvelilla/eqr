# Eiffel QR Code Generator (eqr)

A pure Eiffel port and implementation of the high-quality QR Code generator library, based on Nayuki's standard QR Code generator and conforming to the formal specifications in [spec.md](.\spec.md).

This library provides full support for generating robust, standard-compliant QR codes (Versions 1 to 40) directly in Eiffel, complete with Design-by-Contract (DbC) assertions, full void safety, and zero external binary dependencies.

---

## Features

- **Standard Compliance:** Full generator supporting QR Code Model 2 (Versions 1 to 40).
- **Multiple Error Correction Levels (ECC):** Low (L), Medium (M), Quartile (Q), and High (H).
- **Automated & Manual Masking:** Evaluates all 8 standard QR masks to automatically select the one yielding the lowest penalty score, or allows forcing a specific mask.
- **Dynamic Input Segment Encoding:**
  - **Numeric** (efficiently packs digits)
  - **Alphanumeric** (encodes uppercase letters, digits, and select punctuation characters)
  - **Byte/UTF-8** (supports any UTF-8 encoded text or raw binary data)
- **Design by Contract (DbC):** Fully implemented Eiffel preconditions, postconditions, and class invariants representing formal specification rules.
- **Diverse Output Formats:**
  - Standard SVG generation via vector path tags.
  - Interactive ASCII console block art for easy debugging.

---

## Project Structure & Architecture

The system is configured in [eqr2.ecf](file:///c:/home/Learn/Eiffel/erq2.0/eqr2.ecf) with three distinct targets: `eqr` (the library), `demo` (the interactive CLI example), and `tests` (the validation suite).

```
erq2.0/
│
├── eqr2.ecf                         # Eiffel Configuration File defining all system targets
├── README.md                        # Documentation of the project
├── Tutorial.md                      # General porting guide & Eiffel implementation documentation
│
├── src/                             # Core library source code (target: eqr)
│   ├── api/
│   │   └── QR_CODE.e                # High-level client API class wrapping generation and formatting
│   │
│   ├── core/
│   │   ├── QR_GENERATOR.e           # Deferred interface defining specifications and contracts
│   │   └── QR_GENERATOR_IMP.e       # Concrete pure Eiffel encoder with packing, RS-ECC, and masking
│   │
│   ├── segments/
│   │   ├── QR_SEGMENT.e             # Data segment model representation (mode, count, bits)
│   │   └── QR_SEGMENT_FACTORY.e     # Factory to create numeric, alphanumeric, and byte segments
│   │
│   └── helpers/
│       ├── QR_CONSTANTS.e           # Shared QR layout rules and version limits
│       ├── QR_TYPES.e               # Enumeration symbols for ECC levels, modes, and masks
│       ├── QR_HELPERS.e             # Galois Field (GF) math, Reed-Solomon division, and validations
│
├── demo/                            # Demonstrative driver (target: demo)
│   └── QR_DEMO.e                    # Entry point demonstrating basic SVG and ASCII generation
│
└── testing/                         # Verification suite (target: tests)
    ├── TEST_RUNNER.e                # Bootstrapper that executes all unit test sets
    ├── TEST_QR_HELPERS.e            # Validates Galois Field math, RS divisor generation, and helpers
    ├── TEST_QR_GENERATOR.e          # Validates low-level segment encoding and masking logic
    ├── TEST_QR_CODE.e              # Validates high-level QR_CODE operations and outputs
    └── qr_code_test_set.e           # AutoTest harness class wrapper
```

---

## Getting Started

### 1. Build and Run the Demo CLI

To compile and run the demonstration executable using Eiffel Studio:

```bash
# Compile target demo in non-interactive batch mode
ec -config eqr2.ecf -target demo -batch

# Execute the compiled demo binary
.\EIFGENs\demo\W_code\eqr.exe
```

This compiles the demo application whose entry point is [QR_DEMO](file:///c:/home/Learn/Eiffel/erq2.0/demo/QR_DEMO.e). The demo generates a QR code from a target URL, prints a block ASCII representation directly to the console, and writes a vector SVG file (`qrcode1.svg`) to the project root.

### 2. Run the Unit Test Suite

The test suite validates helper computations, Galois Field arithmetic, RS error correction coding, masking logic, and full-stack API generation.

```bash
# Compile target tests in batch mode
ec -config eqr2.ecf -target tests -batch

# Execute the unit tests
.\EIFGENs\tests\W_code\eqr.exe
```

---

## Code Example: Using the High-Level API

The [QR_CODE](file:///c:/home/Learn/Eiffel/erq2.0/src/api/QR_CODE.e) class provides a simple, first-class interface for generating standard QR codes:

```eiffel
class APPLICATION
create
    make

feature -- Initialization

    make
        local
            l_qr: QR_CODE
            l_file: RAW_FILE
        do
            -- 1. Create a QR code automatically selecting version, mask, and using ECC Medium
            create l_qr.make ("Hello, Eiffel World!")

            if l_qr.is_valid then
                -- 2. Print a quick console-art representation to stdout
                print (l_qr.to_ascii_art (4)) -- 4-module thick quiet zone border

                -- 3. Save as SVG vector format
                create l_file.make_with_name ("hello_qr.svg")
                l_file.open_write
                l_file.put_string (l_qr.to_svg (4).to_string_8)
                l_file.close
            else
                print ("Error: Data is too large to fit in a QR Code.")
            end
        end
end
```

---

## Advanced API: Custom Segment Configuration

For optimal compaction or binary payloads, you can build custom segments manually via [QR_SEGMENT_FACTORY](file:///c:/home/Learn/Eiffel/erq2.0/src/segments/QR_SEGMENT_FACTORY.e) and encode them using [QR_CODE.make_from_segments](file:///c:/home/Learn/Eiffel/erq2.0/src/api/QR_CODE.e#L98-L134):

```eiffel
feature -- Segment generation
    make_custom_qr
        local
            l_factory: QR_SEGMENT_FACTORY
            l_segs: ARRAY [QR_SEGMENT]
            l_qr: QR_CODE
            l_buffer: ARRAY [NATURAL_8]
        do
            create l_factory
            create l_buffer.make_filled (0, 1, 100) -- temporary helper workspace buffer
            
            -- Combine numeric parts and alphanumeric parts to save space
            create l_segs.make_empty
            l_segs.force (l_factory.make_numeric ("123456", l_buffer), 1)
            l_segs.force (l_factory.make_alphanumeric ("EIFFEL", l_buffer), 2)
            
            -- Create a QR code with ECC level High
            create l_qr.make_from_segments (l_segs, {QR_TYPES}.ecc_high)
        end
```
