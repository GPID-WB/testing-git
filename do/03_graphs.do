// 03_graphs.do: Analysis graphs for auto price model
// Exports all graphs as PNG to output/graphs/
// Requires: dta/auto_prepared.dta (from 01_eda.do)

use "${REPOROOT}/dta/auto_prepared.dta", clear

// Estimate parsimonious model once; reuse for coefficient plot and residuals
// (lfit in twoway does not overwrite e() results)
quietly regress price weight mpg foreign rep78 if sample == 1

// --- Scatter + fitted line: price vs weight ---
twoway ///
    (scatter price weight if sample == 1, mcolor(navy) msymbol(circle)) ///
    (lfit    price weight if sample == 1, lcolor(red)) ///
    (scatter price weight if sample == 0, mcolor(orange) msymbol(triangle)), ///
    title("Price vs Weight") ///
    xtitle("Weight (lbs)") ytitle("Price (USD)") ///
    legend(order(1 "Train" 2 "Fitted (train)" 3 "Test")) ///
    name(sc_weight_fit, replace)
graph export "${REPOROOT}/output/graphs/scatter_weight_fit.png", replace

// --- Scatter + fitted line: price vs mpg ---
twoway ///
    (scatter price mpg if sample == 1, mcolor(navy) msymbol(circle)) ///
    (lfit    price mpg if sample == 1, lcolor(red)) ///
    (scatter price mpg if sample == 0, mcolor(orange) msymbol(triangle)), ///
    title("Price vs MPG") ///
    xtitle("Miles per Gallon") ytitle("Price (USD)") ///
    legend(order(1 "Train" 2 "Fitted (train)" 3 "Test")) ///
    name(sc_mpg_fit, replace)
graph export "${REPOROOT}/output/graphs/scatter_mpg_fit.png", replace

// --- Box plot: price by foreign ---
graph box price, over(foreign) ///
    title("Price by Car Origin") ///
    ytitle("Price (USD)") ///
    name(box_by_foreign, replace)
graph export "${REPOROOT}/output/graphs/box_by_foreign.png", replace

// --- Coefficient plot (manual; no external packages needed) ---
// Store coefficient data in a frame, plot from there, then clean up
frame create coefplot_data
frame coefplot_data {
    set obs 4
    generate str20  varname  = ""
    generate double coef_pt  = .
    generate double coef_lo  = .
    generate double coef_hi  = .

    local coef_vars weight mpg foreign rep78
    local i = 1
    foreach v of local coef_vars {
        replace varname  = "`v'"                       in `i'
        replace coef_pt  = _b[`v']                     in `i'
        replace coef_lo  = _b[`v'] - 1.96 * _se[`v']  in `i'
        replace coef_hi  = _b[`v'] + 1.96 * _se[`v']  in `i'
        local i = `i' + 1
    }
    generate ypos = _n

    twoway ///
        (rspike  coef_lo coef_hi ypos, horizontal lcolor(navy)) ///
        (scatter ypos coef_pt, mcolor(navy) msymbol(circle) msize(medium)), ///
        xline(0, lcolor(red) lpattern(dash)) ///
        ylabel(1 "weight" 2 "mpg" 3 "foreign" 4 "rep78", angle(0)) ///
        xtitle("Coefficient (95% CI)") ///
        title("Parsimonious Model: Coefficient Plot") ///
        legend(off) ///
        name(coef_plot, replace)
    graph export "${REPOROOT}/output/graphs/coefplot.png", replace
}
frame drop coefplot_data

// --- Residuals vs fitted (train set) ---
predict double fitted_v if sample == 1, xb
predict double resid_v  if sample == 1, residuals

twoway scatter resid_v fitted_v if sample == 1, ///
    yline(0, lcolor(red) lpattern(dash)) ///
    title("Residuals vs Fitted Values (Train Set)") ///
    xtitle("Fitted values") ytitle("Residuals") ///
    name(resid_fitted, replace)
graph export "${REPOROOT}/output/graphs/resid_fitted.png", replace

drop fitted_v resid_v

display "03_graphs.do complete."
