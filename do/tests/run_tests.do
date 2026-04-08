// run_tests.do: Master unit test runner
// Runs all test files and reports total pass/fail count
// Requires: global REPOROOT set (see 00_master.do)

global EDA_TEST_ERRORS = 0
global REG_TEST_ERRORS = 0

display "{hline 50}"
display "Running unit tests..."
display "{hline 50}"

do "${REPOROOT}/do/tests/test_eda.do"
do "${REPOROOT}/do/tests/test_regression.do"

local total_errors = ${EDA_TEST_ERRORS} + ${REG_TEST_ERRORS}

display "{hline 50}"
if `total_errors' == 0 {
    display as result "ALL TESTS PASSED (0 failures)"
}
else {
    display as error "`total_errors' TOTAL TEST(S) FAILED"
}
display "{hline 50}"
