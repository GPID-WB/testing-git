// 04_report.do: Generate markdown analysis report via file write
// Outputs: output/report.md
// Requires: dta/auto_prepared.dta and globals N_TRAIN, N_TEST (from 01_eda.do)

use "${REPOROOT}/dta/auto_prepared.dta", clear

// --- Re-estimate models to populate e() ---
quietly regress price mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign ///
    if sample == 1
local r2_full  = e(r2)
local n_full   = e(N)

quietly regress price weight mpg foreign rep78 if sample == 1
local r2_pars  = e(r2)
local n_pars   = e(N)
local df_r     = e(df_r)

// --- Out-of-sample RMSE from parsimonious model ---
predict double price_hat if sample == 0, xb
generate double sq_err = (price - price_hat)^2 if sample == 0
quietly summarize sq_err if sample == 0
local rmse = sqrt(r(mean))
drop price_hat sq_err

// --- Open report file ---
local report "${REPOROOT}/output/report.md"
capture file close rpt
file open rpt using "`report'", write replace

// === Executive Summary ===
file write rpt "# Auto Dataset: Car Price Analysis" _n _n
file write rpt "**Date generated:** `c(current_date)'" _n _n
file write rpt "## 1. Executive Summary" _n _n
file write rpt "This report analyzes the Stata built-in auto dataset (N=74) to identify " _n
file write rpt "which car characteristics are most associated with price. " _n
file write rpt "Weight, fuel efficiency (mpg), and car origin (foreign vs domestic) " _n
file write rpt "are the strongest predictors. The parsimonious 4-predictor model achieves " _n
file write rpt "R-squared = " %5.3f (`r2_pars') " on the training set " _n
file write rpt "and an out-of-sample RMSE of approximately " %8.0f (`rmse') " USD." _n _n

// === Data ===
file write rpt "## 2. Data" _n _n
file write rpt "- **Source:** Stata built-in auto dataset" _n
file write rpt "- **Observations:** 74 cars" _n
file write rpt "- **Outcome:** price (USD)" _n
file write rpt "- **Predictors:** mpg, rep78, headroom, trunk, weight, length, turn, " _n
file write rpt "  displacement, gear_ratio, foreign" _n
file write rpt "- **Note:** rep78 has 5 missing values" _n _n

file write rpt "### 2.1 Train/Test Split" _n _n
file write rpt "- Training observations: ${N_TRAIN} (~80%)" _n
file write rpt "- Test observations: ${N_TEST} (~20%)" _n
file write rpt "- Random seed: 12345" _n _n

// === Outliers ===
count if outlier_flag == 1
local n_out = r(N)
file write rpt "### 2.2 Outliers" _n _n
file write rpt "`n_out' observations flagged (IQR rule or |standardized residual| > 2.5)." _n _n
file write rpt "| Make | Price (USD) |" _n
file write rpt "|------|------------:|" _n
levelsof make if outlier_flag == 1, local(outlier_makes)
foreach m of local outlier_makes {
    quietly summarize price if make == "`m'"
    file write rpt "| `m' | " %8.0fc (r(mean)) " |" _n
}
file write rpt _n

// === EDA Findings ===
file write rpt "## 3. EDA Findings" _n _n
file write rpt "- Price is right-skewed; log transformation improves normality." _n
file write rpt "- Weight and length are strongly positively correlated with price." _n
file write rpt "- MPG is negatively correlated with price." _n
file write rpt "- Foreign cars tend to command higher prices on average." _n _n
file write rpt "### Key Correlations with Price" _n _n
file write rpt "| Variable | Correlation with Price |" _n
file write rpt "|----------|:---------------------:|" _n
foreach var in mpg weight foreign rep78 length displacement {
    quietly correlate price `var'
    file write rpt "| `var' | " %6.3f (r(rho)) " |" _n
}
file write rpt _n

// === Regression Results ===
file write rpt "## 4. Regression Results" _n _n
file write rpt "### 4.1 Full Model (all predictors, train set)" _n _n
file write rpt "- Observations: `n_full'" _n
file write rpt "- R-squared: " %6.4f (`r2_full') _n _n

file write rpt "### 4.2 Parsimonious Model (weight, mpg, foreign, rep78)" _n _n
quietly regress price weight mpg foreign rep78 if sample == 1
file write rpt "| Variable | Coefficient | Std. Err. | p-value |" _n
file write rpt "|----------|------------:|----------:|--------:|" _n
foreach var in weight mpg foreign rep78 _cons {
    local cv = _b[`var']
    local sv = _se[`var']
    local tv = `cv' / `sv'
    local pv = 2 * ttail(`df_r', abs(`tv'))
    file write rpt "| `var' | " %10.3f (`cv') " | " %10.3f (`sv') " | " %7.4f (`pv') " |" _n
}
file write rpt _n
file write rpt "- **R-squared (train): " %6.4f (`r2_pars') "**" _n
file write rpt "- **Out-of-sample RMSE (test): " %8.2f (`rmse') " USD**" _n _n

// === Graphs ===
file write rpt "## 5. Graphs" _n _n
file write rpt "![Price vs Weight](graphs/scatter_weight_fit.png)" _n _n
file write rpt "![Price vs MPG](graphs/scatter_mpg_fit.png)" _n _n
file write rpt "![Price by Origin](graphs/box_by_foreign.png)" _n _n
file write rpt "![Coefficient Plot](graphs/coefplot.png)" _n _n
file write rpt "![Residuals vs Fitted](graphs/resid_fitted.png)" _n _n

// === Conclusions ===
file write rpt "## 6. Conclusions" _n _n
file write rpt "- **Weight** is the strongest positive predictor: heavier cars cost more." _n
file write rpt "- **MPG** is negatively associated with price." _n
file write rpt "- **Foreign** cars command a price premium over domestic cars." _n
file write rpt "- The parsimonious model achieves R-squared = " %5.3f (`r2_pars') _n
file write rpt "  on the training set and an out-of-sample RMSE of " %8.0f (`rmse') " USD." _n

file close rpt
display "Report written to: `report'"
display "04_report.do complete."
