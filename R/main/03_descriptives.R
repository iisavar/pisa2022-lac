library(dplyr)

source("R/00_config.R")

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# descriptives on the raw (non-imputed) data, these are the ones in Table 1
df_raw <- readRDS("data/processed/pisa2022_lac_core.rds")

vars <- c("ESCS", "ICTRES", "BELONG", "RELATST", "DISCLIM",
          "BULLIED", "TEACHSUP", "EMOCOAGR", "ANXMAT", "AGE", "GRADE",
          "ST004D01T", "IMMIG", "LANGN", "REPEAT")

desc_raw <- lapply(vars, function(v) {
  x <- as.numeric(df_raw[[v]])
  w <- df_raw[[w_full]]
  ok <- !is.na(x)
  tibble(
    variable = v,
    n_valid = sum(ok),
    n_missing = sum(!ok),
    missing_pct = round(mean(!ok) * 100, 2),
    w_mean = round(w_mean(x[ok], w[ok]), 2),
    w_sd = round(w_sd(x[ok], w[ok]), 2)
  )
}) |> bind_rows()

save_xlsx(desc_raw, "table_descriptives.xlsx")

# weighted ESCS-ICTRES correlation (cases observed on both)
ok <- complete.cases(df_raw$ESCS, df_raw$ICTRES)
r_escs_ictres <- cov.wt(cbind(df_raw$ESCS, df_raw$ICTRES)[ok, ],
                        wt = df_raw[[w_full]][ok], cor = TRUE)$cor[1, 2]
cat("Weighted ESCS-ICTRES correlation:", round(r_escs_ictres, 3), "\n")
save_xlsx(tibble(statistic = "r_ESCS_ICTRES_weighted", n = sum(ok), value = r_escs_ictres),
          "table_correlation_escs_ictres.xlsx")

# post-imputation, just to check the means do not shift much
desc_imp <- lapply(vars, function(v) {
  stats <- pooled_w_stats(df_imp_list, v, w_full)
  n_valid_i <- vapply(df_imp_list, function(d) sum(!is.na(d[[v]])), numeric(1))
  tibble(variable = v, n_valid = round(mean(n_valid_i)),
         w_mean = stats$mean, w_sd = stats$sd)
}) |> bind_rows()

save_xlsx(desc_imp, "table_descriptives_postimputation.xlsx")
