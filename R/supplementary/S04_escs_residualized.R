library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# residualize ESCS on ICTRES in each imputation to strip out their shared part
df_imp_resid <- lapply(df_imp_list, function(d) {
  fit <- lm(ESCS ~ ICTRES, data = d, weights = d[[w_full]])
  d$ESCS <- residuals(fit)
  d
})

rhs_m1_r  <- paste(c("ESCS", controls), collapse = "+")
rhs_m2_r  <- paste(c("ESCS", "ICTRES", controls), collapse = "+")
rhs_m3_r  <- paste(c("ESCS", "ICTRES", clima, well, controls), collapse = "+")
rhs_int_r <- paste(c("ESCS", "ICTRES", "ESCS:ICTRES", clima, well, controls), collapse = "+")

m1r_math   <- pv_brr_lm(df_imp_resid, pv_math, rhs_m1_r, TRUE) %>% mutate(model = "M1_resid", outcome = "MATH")
m2r_math   <- pv_brr_lm(df_imp_resid, pv_math, rhs_m2_r, TRUE) %>% mutate(model = "M2_resid", outcome = "MATH")
m3r_math   <- pv_brr_lm(df_imp_resid, pv_math, rhs_m3_r, TRUE) %>% mutate(model = "M3_resid", outcome = "MATH")
int_r_math <- pv_brr_lm(df_imp_resid, pv_math, rhs_int_r, TRUE) %>% mutate(model = "INT_resid", outcome = "MATH")
m2r_read   <- pv_brr_lm(df_imp_resid, pv_read, rhs_m2_r, TRUE) %>% mutate(model = "M2_resid", outcome = "READ")
int_r_read <- pv_brr_lm(df_imp_resid, pv_read, rhs_int_r, TRUE) %>% mutate(model = "INT_resid", outcome = "READ")

keep <- c("ESCS", "ICTRES", "ESCS:ICTRES")
supp_escs_resid <- bind_rows(m1r_math, m2r_math, m3r_math, int_r_math,
                             m2r_read, int_r_read) %>%
  filter(term %in% keep) %>%
  select(outcome, model, term, beta, se, ci_l, ci_u, p) %>%
  arrange(outcome, model, match(term, keep))

print(supp_escs_resid)
