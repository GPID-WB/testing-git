// 00_master.do: Master runner for auto dataset price analysis
// Set REPOROOT below if your path differs, then: do "path/to/do/00_master.do"

set more off
clear all

// --- Set repository root path ---
global REPOROOT "c:/Users/wb384996/OneDrive - WBG/temp/testing-git"

// --- Create output directory structure ---
capture mkdir "${REPOROOT}/output"
capture mkdir "${REPOROOT}/output/graphs"
capture mkdir "${REPOROOT}/output/tables"

// --- Phase 2: EDA, outlier detection, train/test split ---
do "${REPOROOT}/do/01_eda.do"

// --- Phase 3: Regression analysis ---
do "${REPOROOT}/do/02_regression.do"

// --- Phase 4: Graphs ---
do "${REPOROOT}/do/03_graphs.do"

// --- Phase 5: Report ---
do "${REPOROOT}/do/04_report.do"

// --- Phase 6: Unit tests ---
do "${REPOROOT}/do/tests/run_tests.do"

display "All phases complete."
