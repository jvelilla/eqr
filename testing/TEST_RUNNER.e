note
	description: "Simple test runner that invokes helpers and generator tests."

class
	TEST_RUNNER

create
	make

feature

	make
		local
			l_helpers_test: TEST_QR_HELPERS
			l_generator_test: TEST_QR_GENERATOR
			l_code_test: TEST_QR_CODE
		do
			create l_helpers_test.make
			create l_generator_test.make
			create l_code_test.make
		end

end
