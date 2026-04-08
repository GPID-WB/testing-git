// 02_regression.do: Regression analysis - price as outcome variable
// Trains on sample==1, evaluates out-of-sample RMSE on sample==0
// Requires: dta/auto_prepared.dta (from 01_eda.do)

use "${REPOROOT}/dta/auto_prepared.dta", clear

// --- Simple OLS: each predictor individually (train set) ---
display "Variable        Coef       p-value    R2"
display "{hline 50}"
foreach var in mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign {
    quietly regress price `var' if sample == 1
    local cv = _b[`var']
    local tv = _b[`var'] / _se[`var']
    local pv = 2 * ttail(e(df_r), abs(`tv'))
    local r2 = e(r2)
    display "`var'" _col(16) %8.3f `cv' _col(29) %6.4f `pv' _col(40) %6.4f `r2'
}

// --- Multiple OLS: all predictors (train set) ---
regress price mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign ///
    if sample == 1
estimates store full_ols
global R2_MULTI = e(r2)
display "Full model R2 (train): " %6.4f ${R2_MULTI}

// --- VIF check ---
estat vif

// --- Heteroskedasticity test (Breusch-Pagan) ---
estat hettest
local p_het = r(p)
display "Breusch-Pagan p-value: " %6.4f `p_het'

if `p_het' < 0.05 {
    display "Heteroskedasticity detected - re-estimating with robust SEs"
    regress price mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign ///
        if sample == 1, vce(robust)
    estimates store full_ols_robust
}

// --- Parsimonious model: weight, mpg, foreign, rep78 (train set) ---
// Drop length, displacement, turn (high collinearity with weight); headroom, trunk (weak)
regress price weight mpg foreign rep78 if sample == 1
estimates store pars_ols
global R2_PARS = e(r2)
display "Parsimonious model R2 (train): " %6.4f ${R2_PARS}

// --- Out-of-sample RMSE on test set ---
predict double price_hat if sample == 0, xb
generate double sq_err = (price - price_hat)^2 if sample == 0
quietly summarize sq_err if sample == 0
global OOS_RMSE = sqrt(r(mean))
drop price_hat sq_err

display "Out-of-sample RMSE: " %8.2f ${OOS_RMSE}

display "02_regression.do complete."
