library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# sensitivity: M3 and interaction model without ANXMAT
well_no_anx <- well[well != "ANXMAT"]
rhs_m3_na  <- paste(c(ses, tic, clima, well_no_anx, controls), collapse = "+")
rhs_int_na <- paste(c("ESCS", "ICTRES", "ESCS:ICTRES", clima, well_no_anx, controls), collapse = "+")

m3na_math  <- pv_brr_lm(df_imp_list, pv_math, rhs_m3_na, TRUE) %>% mutate(model = "M3_noANX", outcome = "MATH")
intna_math <- pv_brr_lm(df_imp_list, pv_math, rhs_int_na, TRUE) %>% mutate(model = "INT_noANX", outcome = "MATH")
m3na_read  <- pv_brr_lm(df_imp_list, pv_read, rhs_m3_na, TRUE) %>% mutate(model = "M3_noANX", outcome = "READ")
intna_read <- pv_brr_lm(df_imp_list, pv_read, rhs_int_na, TRUE) %>% mutate(model = "INT_noANX", outcome = "READ")

keep <- c("ESCS", "ICTRES", "ESCS:ICTRES")
supp_no_anxmat <- bind_rows(m3na_math, intna_math, m3na_read, intna_read) %>%
  filter(term %in% keep) %>%
  select(outcome, model, term, beta, se, ci_l, ci_u, p) %>%
  arrange(outcome, model, match(term, keep))
