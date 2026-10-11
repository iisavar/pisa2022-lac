target <- "supp"
set.seed(123)

library(dplyr)
library(writexl)
library(readxl)

dir.create("output/supp/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("output/supp/.cache", recursive = TRUE, showWarnings = FALSE)

# run the main analysis first, several of its tables are read here
if (!exists("df_imp_list") || !exists("pv_brr_lm")) source("R/02_design.R")

# source the script and save its objects to an rds; if the rds exists, just load it.
# delete the .rds to force a rerun
.cache <- function(file, script, objs) {
  if (file.exists(file)) {
    e <- readRDS(file)
    for (n in names(e)) assign(n, e[[n]], envir = .GlobalEnv)
  } else {
    source(script)
    saveRDS(mget(objs, envir = .GlobalEnv), file)
  }
}

t0s <- Sys.time()

.cache("output/supp/.cache/s01.rds", "R/supplementary/S01_country_full.R", "supp_country_full")
.cache("output/supp/.cache/s02.rds", "R/supplementary/S02_mediation.R", "supp_mediation")
.cache("output/supp/.cache/s03.rds", "R/supplementary/S03_complete_case.R", "cc_compact")
.cache("output/supp/.cache/s04.rds", "R/supplementary/S04_escs_residualized.R", "supp_escs_resid")
.cache("output/supp/.cache/s05.rds", "R/supplementary/S05_heterogeneity.R", "supp_heterogeneity")
.cache("output/supp/.cache/s06.rds", "R/supplementary/S06_equal_weights.R", "supp_equal_weights")
.cache("output/supp/.cache/s07.rds", "R/supplementary/S07_without_anxmat.R", "supp_no_anxmat")
.cache("output/supp/.cache/s08.rds", "R/supplementary/S08_conditional_mediation.R",
       "supp_conditional_mediation")

main_tbl <- "output/main/tables"
vif_df <- read_xlsx(file.path(main_tbl, "table_vif.xlsx"))
supp_models <- read_xlsx(file.path(main_tbl, "table_models_full.xlsx"))
supp_interaction_full <- read_xlsx(file.path(main_tbl, "table_interaction_full.xlsx"))
supp_simple_slopes <- read_xlsx(file.path(main_tbl, "table_simple_slopes.xlsx"))
country_base <- read_xlsx(file.path(main_tbl, "table_country_escs_math.xlsx"))

# tables numbered in the order they are cited in the paper
vif_out <- vif_df %>%
  rename(GVIF_scaled_mean = VIF_mean, GVIF_scaled_min = VIF_min, GVIF_scaled_max = VIF_max)

country_out <- bind_rows(
  country_base %>% mutate(outcome = "MATH",
                          specification = "Baseline (ESCS + demographic controls; Figure 4)"),
  supp_country_full %>% mutate(specification = "Adjusted for ICTRES (ESCS + ICTRES + demographic controls)")
)

contents <- tibble(
  Sheet = c(paste("Table", paste0("S", 1:12)), "Figure S1"),
  Description = c(
    "Scaled generalized variance inflation factors across imputations",
    "Average descriptive statistical decomposition",
    "Full hierarchical model output (M1–M3), mathematics and reading",
    "Full interaction model output",
    "Simple slopes at three ICTRES levels",
    "Conditional decomposition at three ICTRES levels",
    "Country-specific ESCS coefficients (baseline models and models additionally adjusted for ICTRES)",
    "Cochran Q test of slope heterogeneity",
    "Sensitivity analysis with ESCS residualized on ICTRES",
    "Sensitivity analysis with complete cases",
    "Sensitivity analysis with equal country weights",
    "Sensitivity analysis excluding mathematics anxiety",
    "Analytical workflow")
)

supp_list <- list(
  "Contents"  = contents,
  "Table S1"  = vif_out,
  "Table S2"  = supp_mediation,
  "Table S3"  = supp_models,
  "Table S4"  = supp_interaction_full,
  "Table S5"  = supp_simple_slopes,
  "Table S6"  = supp_conditional_mediation,
  "Table S7"  = country_out,
  "Table S8"  = supp_heterogeneity,
  "Table S9"  = supp_escs_resid,
  "Table S10" = cc_compact,
  "Table S11" = supp_equal_weights,
  "Table S12" = supp_no_anxmat
)

write_xlsx(supp_list, "output/supp/tables/Supplementary_Materials.xlsx")
cat(sprintf("Done in %.1f min, %d tables\n",
            as.numeric(difftime(Sys.time(), t0s, units = "mins")), length(supp_list)))
