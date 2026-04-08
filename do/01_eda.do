// 01_eda.do: Exploratory Data Analysis on Stata's auto dataset
// Outputs: dta/auto_prepared.dta with outlier_flag and sample variables
// Requires: global REPOROOT set (see 00_master.do)

sysuse auto, clear

// --- Basic description ---
describe
codebook price
summarize price, detail

// --- Frequency tables for categorical variables ---
tabulate rep78
tabulate foreign

// --- Histogram: price ---
histogram price, ///
    title("Distribution of Car Price") ///
    xtitle("Price (USD)") ///
    name(hist_price, replace)
graph export "${REPOROOT}/output/graphs/hist_price.png", replace

// --- Histogram: log-price ---
generate double lnprice = ln(price)
label variable lnprice "Log of Price"
histogram lnprice, ///
    title("Distribution of Log Car Price") ///
    xtitle("Log Price") ///
    name(hist_lnprice, replace)
graph export "${REPOROOT}/output/graphs/hist_lnprice.png", replace

// --- Correlation matrix ---
correlate price mpg rep78 headroom trunk weight length turn displacement gear_ratio foreign
matrix corr_matrix = r(C)
matrix list corr_matrix

// --- Scatter plots: price vs each continuous predictor ---
foreach var in mpg weight length displacement gear_ratio headroom trunk turn {
    twoway scatter price `var', ///
        title("Price vs `var'") ///
        name(sc_`var', replace)
    graph export "${REPOROOT}/output/graphs/scatter_price_`var'.png", replace
}

// --- Outlier identification: IQR rule on price ---
summarize price, detail
local q1    = r(p25)
local q3    = r(p75)
local iqr   = `q3' - `q1'
local lower = `q1' - 1.5 * `iqr'
local upper = `q3' + 1.5 * `iqr'
display "IQR bounds: [`lower', `upper']"

generate byte outlier_iqr = (price < `lower' | price > `upper')

// --- Outlier identification: standardized residuals from preliminary regression ---
quietly regress price weight
predict double resid_prelim, residuals
quietly summarize resid_prelim
local sd_r = r(sd)
generate double z_resid = resid_prelim / `sd_r'
generate byte outlier_resid = (abs(z_resid) > 2.5)

display "Residual-based outliers (|z| > 2.5):"
list make price z_resid if outlier_resid == 1

drop resid_prelim z_resid

// --- Combined outlier flag ---
generate byte outlier_flag = (outlier_iqr == 1 | outlier_resid == 1)
label variable outlier_flag "1 = outlier (IQR or |z-resid| > 2.5)"
drop outlier_iqr outlier_resid

count if outlier_flag == 1
display "Total outliers flagged: " r(N)
list make price if outlier_flag == 1

// --- Box plot: price by origin ---
graph box price, over(foreign) ///
    title("Price by Car Origin") ///
    ytitle("Price (USD)") ///
    name(box_price, replace)
graph export "${REPOROOT}/output/graphs/box_price_foreign.png", replace

// --- Train/test partition: 80/20 split ---
set seed 12345
generate double u = runiform()
generate byte sample = (u <= 0.8)
label variable sample "1=train, 0=test"
drop u

tabulate sample
count if sample == 1
global N_TRAIN = r(N)
count if sample == 0
global N_TEST  = r(N)
display "Train: ${N_TRAIN}  |  Test: ${N_TEST}"

// --- Save prepared dataset ---
save "${REPOROOT}/dta/auto_prepared.dta", replace

display "01_eda.do complete."
