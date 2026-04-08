// test_regression.do: Unit tests for outputs of 02_regression.do
// Uses capture + assert pattern; no external packages required
// Requires: dta/auto_prepared.dta and output/report.md

local errors = 0

// Load prepared dataset
capture use "${REPOROOT}/dta/auto_prepared.dta", clear
if _rc != 0 {
    display as error "FAIL: Could not load dta/auto_prepared.dta - run 01_eda.do first"
    local errors = `errors' + 1
    global REG_TEST_ERRORS = `errors'
    exit 1
}

// Test 1: Coefficient on weight in simple regression is positive (train set)
quietly regress price weight if sample == 1
local b_weight = _b[weight]
capture assert `b_weight' > 0
if _rc != 0 {
    display as error "FAIL Test 1: weight coefficient = " %8.3f `b_weight' " (expected > 0)"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 1: weight coefficient = " %8.3f `b_weight'
}

// Test 2: R2 of multiple OLS exceeds 0.45 on train set
quietly regress price mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign ///
    if sample == 1
local r2_multi = e(r2)
capture assert `r2_multi' > 0.45
if _rc != 0 {
    display as error "FAIL Test 2: Full model R2 = " %6.4f `r2_multi' " (expected > 0.45)"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 2: Full model R2 = " %6.4f `r2_multi'
}

// Test 3: weight and length are highly correlated (confirms multicollinearity concern)
quietly correlate weight length
local corr_wl = r(rho)
capture assert `corr_wl' > 0.8
if _rc != 0 {
    display as error "FAIL Test 3: weight-length correlation = " %5.3f `corr_wl' " (expected > 0.8)"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 3: weight-length correlation = " %5.3f `corr_wl'
}

// Test 4: Out-of-sample RMSE from parsimonious model is positive and finite
quietly regress price weight mpg foreign rep78 if sample == 1
quietly predict double price_hat if sample == 0, xb
quietly generate double sq_err = (price - price_hat)^2 if sample == 0
quietly summarize sq_err if sample == 0
local rmse = sqrt(r(mean))
drop price_hat sq_err

capture assert `rmse' > 0 & `rmse' < .
if _rc != 0 {
    display as error "FAIL Test 4: RMSE not positive and finite (RMSE = " `rmse' ")"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 4: Out-of-sample RMSE = " %8.2f `rmse'
}

// Test 5: output/report.md exists (requires 04_report.do to have run)
capture confirm file "${REPOROOT}/output/report.md"
if _rc != 0 {
    display as error "FAIL Test 5: output/report.md not found - run 04_report.do first"
    local errors = `errors' + 1
}
else {
    display as result "PASS Test 5: output/report.md exists"
}

// --- Summary ---
if `errors' == 0 {
    display as result "test_regression.do: All 5 tests passed."
}
else {
    display as error "test_regression.do: `errors' test(s) failed."
}
global REG_TEST_ERRORS = `errors'
