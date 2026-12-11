# Home Digital Resources and the Socioeconomic Gradient in PISA 2022 (Latin America and the Caribbean)

Replication code for the article:

> **Do Home Digital Resources Bridge or Widen the Achievement Gap? Evidence from PISA 2022 in Latin America and the Caribbean.** *Education Sciences*, 16(10), 1709 (2026). https://doi.org/10.3390/educsci16101709

The scripts reproduce every table and figure of the article and the full Supplementary Materials (Tables S1 to S12) from the public PISA 2022 student file. The analysis covers 89,339 students in 13 education systems and estimates whether home digital resources (ICTRES) moderate the socioeconomic gradient (ESCS) in mathematics and reading.

**Authors of the code:** Ignacio Isa-Vargas and Pedro Javier Fajardo-Aguilar, Universidad Estatal de Milagro (UNEMI), Ecuador.

---

## Data

The PISA 2022 microdata are not included in this repository. Download the student questionnaire file from the OECD and place it in `data/raw/`:

| | |
|---|---|
| File | `CY08MSP_STU_QQQ.SAV` (SPSS format) |
| Source | [OECD PISA 2022 Database](https://www.oecd.org/en/data/datasets/pisa-2022-database.html) |
| Location | `data/raw/CY08MSP_STU_QQQ.SAV` |

The code keeps the 14 participating systems of Latin America and the Caribbean and then drops Costa Rica, because ESCS and ICTRES are not available for that country in the public file.

## Requirements

- R (the results in the article were produced with R 4.6.1; package versions: mice 3.19.0, car 3.1.5, dplyr 1.2.1, ggplot2 4.0.3, haven 2.5.5, readxl 1.5.0, writexl 2.0.1)
- Packages:

```r
install.packages(c("tidyverse", "haven", "mice", "car", "writexl", "readxl"))
```

Survey estimation is written directly in base R (`R/02_design.R`): balanced repeated replication with Fay's adjustment (80 replicate weights, rho = 0.5), combination of the ten plausible values, and Rubin's rules across the ten imputed datasets. No survey package is needed.

## How to run

Open `pisa2022_lac.Rproj` in RStudio, so that the working directory is the project root, and run the three steps in this order:

```r
source("R/main/99_run_main.R")                  # main analysis: Tables 1-3, Figure 4
source("R/main/08_interaction_plots_standalone.R")  # Figures 2 and 3
source("R/supplementary/S99_run_supp.R")         # Supplementary Tables S1-S12
```

Multiple imputation (`mice`, m = 10, seed = 123) is the slowest step. It is saved to `data/processed/mice_imp_m10.rds` and reused on later runs. The supplementary step reads several tables written by the main analysis, so it must run after it.

## What each output corresponds to

| Article | Output file | Script |
|---|---|---|
| Table 1 | `output/main/tables/table_descriptives.xlsx` | `main/03_descriptives.R` |
| Table 2 | `output/main/tables/table_models_compact.xlsx` | `main/04_models.R` |
| Table 3 | `output/main/tables/table_interaction.xlsx`, `table_simple_slopes.xlsx` | `main/05_interaction.R` |
| Figure 2 | `output/main/figures/fig2_interaction_math.png` | `main/08_interaction_plots_standalone.R` |
| Figure 3 | `output/main/figures/fig3_interaction_read.png` | `main/08_interaction_plots_standalone.R` |
| Figure 4 | `output/main/figures/fig4_forest_escs_math.png` (and `.pdf`) | `main/07_figures.R` |
| Tables S1-S12 | `output/supp/tables/Supplementary_Materials.xlsx` | `supplementary/S99_run_supp.R` |

Figure 1 (conceptual model) and Figure S1 (analytical workflow) are diagrams and are not produced by the code.

## Repository structure

```
R/
  00_config.R                    output folders and helpers to save tables and figures
  01_load_data.R                 reads the PISA file, selects the 13 systems, recodes LANGN
  02_design.R                    multiple imputation and estimation functions (BRR-Fay, PV, Rubin)
  main/
    03_descriptives.R            weighted descriptives and ESCS-ICTRES correlation
    04_models.R                  hierarchical models M1-M3 and collinearity diagnostics
    05_interaction.R             ESCS x ICTRES interaction and simple slopes
    06_country_gradients.R       country-specific ESCS gradients in mathematics
    07_figures.R                 forest plot of country gradients
    08_interaction_plots_standalone.R   interaction plots
    99_run_main.R                runs 01 to 07
  supplementary/
    S01_country_full.R           country models additionally adjusted for ICTRES
    S02_mediation.R              average decomposition of the ESCS-mathematics association
    S03_complete_case.R          sensitivity: complete cases
    S04_escs_residualized.R      sensitivity: ESCS residualized on ICTRES
    S05_heterogeneity.R          Cochran's Q and I2 across country gradients
    S06_equal_weights.R          sensitivity: equal weight for each country
    S07_without_anxmat.R         sensitivity: model without mathematics anxiety
    S08_conditional_mediation.R  decomposition at three ICTRES levels
    S99_run_supp.R               runs S01 to S08 and writes the supplementary workbook
data/raw/                        place the PISA file here (not included)
```

Intermediate results of the supplementary step are cached in `output/supp/.cache/`. Delete that folder to force a full re-run after editing any supplementary script.

## Citation

If you use this code, please cite both the article and the code:

> Torres-Ordóñez, L. H., Isa-Vargas, I., Fajardo-Aguilar, P. J., Romero Mendoza, S. I., Cárdenas Dávila, V. G., & Calderón Cisneros, J. T. (2026). Do home digital resources bridge or widen the achievement gap? Evidence from PISA 2022 in Latin America and the Caribbean. *Education Sciences*, *16*(10), 1709. https://doi.org/10.3390/educsci16101709

> Isa-Vargas, I., & Fajardo-Aguilar, P. J. (2026). *Replication code for "Do Home Digital Resources Bridge or Widen the Achievement Gap? Evidence from PISA 2022 in Latin America and the Caribbean"* (Version 1.0.0) [Computer software]. Zenodo. https://doi.org/10.5281/zenodo.22962495

A machine-readable citation is provided in `CITATION.cff`.

## License

Released under the MIT License (see `LICENSE`). The PISA data are subject to the OECD terms of use and are not redistributed here.
