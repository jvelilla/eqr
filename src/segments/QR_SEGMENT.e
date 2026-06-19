note
    description: "Represent a data segment (mode, count, bit buffer) with contracts."

class
    QR_SEGMENT

create
    make

feature -- Access
	mode: INTEGER
	num_chars: INTEGER
	data: detachable SPECIAL [NATURAL_8]
	bit_length: INTEGER

feature {NONE} -- Initialization
	make (a_mode: INTEGER; a_num_chars: INTEGER; a_data: detachable SPECIAL [NATURAL_8]; a_bit_length: INTEGER)
			-- Initialize a segment with given attributes.
		require
			a_num_chars_non_negative: a_num_chars >= 0
			a_bit_length_non_negative: a_bit_length >= 0
			a_bit_length_bounded: a_bit_length <= 32767
			data_large_enough: attached a_data as l_data implies a_bit_length <= l_data.count * 8
		do
			mode := a_mode
			num_chars := a_num_chars
			data := a_data
			bit_length := a_bit_length
		ensure
			mode_set: mode = a_mode
			num_chars_set: num_chars = a_num_chars
			bit_length_set: bit_length = a_bit_length
			data_assigned: data = a_data
		end

invariant
	num_chars_non_negative: num_chars >= 0
	bit_length_non_negative: bit_length >= 0
	bit_length_bounded: bit_length <= 32767
	buffer_large_enough: attached data as d implies bit_length <= d.count * 8
	num_chars_bounded: num_chars <= 32767
	eci_num_chars_zero: (mode = {QR_TYPES}.mode_eci) implies (num_chars = 0)

end
