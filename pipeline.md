# Project Pipeline

```mermaid
flowchart TD
    A[00_master.do] --> B[01_eda.do\nEDA & Outlier Detection]
    A --> C[02_regression.do\nRegression Analysis]
    A --> D[03_graphs.do\nGraphs]
    A --> E[04_report.do\nReport]
    A --> F[tests/run_tests.do\nUnit Tests]

    B --> G[(output/tables)]
    C --> G
    D --> H[(output/graphs)]
    E --> G
```
