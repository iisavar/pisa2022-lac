library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

n_countries <- nlevels(df_imp_list[[1]]$CNT)

# rescale final and replicate weights so every country carries the same total
df_imp_eq <- lapply(df_imp_list, function(d) {
  d %>%
    group_by(CNT) %>%
    mutate(across(all_of(c(w_full, repw)),
                  ~ . / sum(., na.rm = TRUE) * (1 / n_countries))) %>%
    ungroup()
})

rhs_int <- paste(c("ESCS", "ICTRES", "ESCS:ICTRES", clima, well, controls), collapse = "+")

m2eq_math  <- pv_brr_lm(df_imp_eq, pv_math, rhs_m2, TRUE) %>%
  mutate(model = "M2_eq", outcome = "MATH")
m3eq_math  <- pv_brr_lm(df_imp_eq, pv_math, rhs_m3, TRUE) %>%
  mutate(model = "M3_eq", outcome = "MATH")
inteq_math <- pv_brr_lm(df_imp_eq, pv_math, rhs_int, TRUE) %>%
  mutate(model = "INT_eq", outcome = "MATH")
m2eq_read  <- pv_brr_lm(df_imp_eq, pv_read, rhs_m2, TRUE) %>%
  mutate(model = "M2_eq", outcome = "READ")
inteq_read <- pv_brr_lm(df_imp_eq, pv_read, rhs_int, TRUE) %>%
  mutate(model = "INT_eq", outcome = "READ")

keep <- c("ESCS", "ICTRES", "ESCS:ICTRES")
supp_equal_weights <- bind_rows(m2eq_math, m3eq_math, inteq_math, m2eq_read, inteq_read) %>%
  filter(term %in% keep) %>%
  select(outcome, model, term, beta, se, ci_l, ci_u, p) %>%
  arrange(outcome, model, match(term, keep))

print(supp_equal_weights)
