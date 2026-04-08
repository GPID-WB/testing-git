// test_eda.do: Unit tests for outputs of 01_eda.do
// Uses capture + assert pattern; no external packages required
// Requires: dta/auto_prepared.dta

local errors = 0

// Load prepared dataset
capture use "${REPOROOT}/dta/auto_prepared.dta", clear
if _rc != 0 {
    display as error "FAIL: Could not load dta/auto_prepared.dta - run 01_eda.do first"
    local errors = `errors' + 1
    global EDA_TEST_ERRORS = `errors'
    exit 1
}

// Test 1: Dataset has 74 observations
capture assert _N == 74
if _rc != 0 {
    display as error "FAIL Test 1: Expected N=74, got " _N
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 1: N == 74"
}

// Test 2: All prices are strictly positive
capture assert price > 0
if _rc != 0 {
    display as error "FAIL Test 2: Some prices are non-positive"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 2: All prices > 0"
}

// Test 3: rep78 has exactly 5 missing values
quietly count if missing(rep78)
local n_miss = r(N)
capture assert `n_miss' == 5
if _rc != 0 {
    display as error "FAIL Test 3: Expected 5 missing rep78, got `n_miss'"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 3: rep78 has 5 missing values"
}

// Test 4: Correlation between price and weight is positive
quietly correlate price weight
local rho_pw = r(rho)
capture assert `rho_pw' > 0
if _rc != 0 {
    display as error "FAIL Test 4: price-weight correlation is non-positive (" %5.3f `rho_pw' ")"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 4: price-weight correlation = " %5.3f `rho_pw'
}

// Test 5: outlier_flag variable exists
capture confirm variable outlier_flag
if _rc != 0 {
    display as error "FAIL Test 5: outlier_flag variable not found"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 5: outlier_flag exists"
}

// Test 6: sample variable sums to a value in expected range (55-62 given seed 12345)
quietly count if sample == 1
local n_train = r(N)
capture assert `n_train' >= 55 & `n_train' <= 62
if _rc != 0 {
    display as error "FAIL Test 6: Training set size `n_train' not in expected range [55, 62]"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 6: Training set size = `n_train'"
}

// --- Summary ---
if `errors' == 0 {
    display as result "test_eda.do: All 6 tests passed."
}
else {
    display as error "test_eda.do: `errors' test(s) failed."
}
global EDA_TEST_ERRORS = `errors'
