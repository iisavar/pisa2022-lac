library(dplyr)
library(car)

source("R/00_config.R")

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# M1: ESCS + controls; M2 adds ICT; M3 adds school climate and well-being
m1_math <- pv_brr_lm(df_imp_list, pv_math, rhs_m1, TRUE) %>% mutate(model = "M1", outcome = "MATH")
m2_math <- pv_brr_lm(df_imp_list, pv_math, rhs_m2, TRUE) %>% mutate(model = "M2", outcome = "MATH")
m3_math <- pv_brr_lm(df_imp_list, pv_math, rhs_m3, TRUE) %>% mutate(model = "M3", outcome = "MATH")

m1_read <- pv_brr_lm(df_imp_list, pv_read, rhs_m1, TRUE) %>% mutate(model = "M1", outcome = "READ")
m2_read <- pv_brr_lm(df_imp_list, pv_read, rhs_m2, TRUE) %>% mutate(model = "M2", outcome = "READ")
m3_read <- pv_brr_lm(df_imp_list, pv_read, rhs_m3, TRUE) %>% mutate(model = "M3", outcome = "READ")

mods <- bind_rows(m1_math, m2_math, m3_math, m1_read, m2_read, m3_read)
save_xlsx(mods, "table_models_full.xlsx")  # Table S3

keep <- c("ESCS", "ICTRES", "BELONG", "RELATST", "DISCLIM",
          "BULLIED", "TEACHSUP", "EMOCOAGR", "ANXMAT")

compact <- mods %>%
  filter(term %in% keep) %>%
  select(outcome, model, term, beta, se, ci_l, ci_u, p) %>%
  arrange(outcome, model, match(term, keep))

save_xlsx(compact, "table_models_compact.xlsx")

# VIF averaged across imputations. PV1MATH is there only because lm needs a y;
# the VIF itself depends on the predictors alone
extract_vif <- function(fit) {
  vif_raw <- car::vif(fit)
  if (is.matrix(vif_raw)) {
    # with factors car returns GVIF; use GVIF^(1/(2*Df)) so terms are comparable
    if ("GVIF^(1/(2*Df))" %in% colnames(vif_raw)) {
      tibble(term = rownames(vif_raw), VIF = as.numeric(vif_raw[, "GVIF^(1/(2*Df))"]))
    } else if (all(c("GVIF", "Df") %in% colnames(vif_raw))) {
      tibble(term = rownames(vif_raw),
             VIF = as.numeric(vif_raw[, "GVIF"]^(1 / (2 * vif_raw[, "Df"]))))
    } else {
      tibble(term = rownames(vif_raw), VIF = as.numeric(vif_raw[, 1]))
    }
  } else {
    tibble(term = names(vif_raw), VIF = as.numeric(vif_raw))
  }
}

f_vif <- as.formula(paste(pv_math[1], "~", rhs_m3, "+ CNT"))

vif_list <- lapply(seq_along(df_imp_list), function(i) {
  # so lm can see the local i when it evaluates weights
  environment(f_vif) <- environment()
  fit_i <- lm(f_vif, data = df_imp_list[[i]], weights = df_imp_list[[i]][[w_full]])
  extract_vif(fit_i)
})

vif_df <- bind_rows(vif_list) %>%
  group_by(term) %>%
  summarise(VIF_mean = mean(VIF, na.rm = TRUE),
            VIF_min = min(VIF, na.rm = TRUE),
            VIF_max = max(VIF, na.rm = TRUE),
            .groups = "drop") %>%
  arrange(desc(VIF_mean))

save_xlsx(vif_df, "table_vif.xlsx")
