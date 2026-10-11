library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

all_vars <- c(ses, tic, clima, well, controls)

ok_rows <- complete.cases(df[, all_vars])
df_cc <- df[ok_rows, ]
cat(sprintf("Complete cases: %d of %d (%.1f%%)\n",
            nrow(df_cc), nrow(df), 100 * nrow(df_cc) / nrow(df)))

# same data twice, so Rubin pooling collapses to the single-dataset variance
df_cc_list <- list(df_cc, df_cc)

m1_math_cc <- pv_brr_lm(df_cc_list, pv_math, rhs_m1, TRUE) %>% mutate(model = "M1", outcome = "MATH")
m2_math_cc <- pv_brr_lm(df_cc_list, pv_math, rhs_m2, TRUE) %>% mutate(model = "M2", outcome = "MATH")
m3_math_cc <- pv_brr_lm(df_cc_list, pv_math, rhs_m3, TRUE) %>% mutate(model = "M3", outcome = "MATH")
m1_read_cc <- pv_brr_lm(df_cc_list, pv_read, rhs_m1, TRUE) %>% mutate(model = "M1", outcome = "READ")
m2_read_cc <- pv_brr_lm(df_cc_list, pv_read, rhs_m2, TRUE) %>% mutate(model = "M2", outcome = "READ")
m3_read_cc <- pv_brr_lm(df_cc_list, pv_read, rhs_m3, TRUE) %>% mutate(model = "M3", outcome = "READ")

cc_mods <- bind_rows(m1_math_cc, m2_math_cc, m3_math_cc,
                     m1_read_cc, m2_read_cc, m3_read_cc)

keep <- c("ESCS", "ICTRES", "BELONG", "RELATST", "DISCLIM",
          "BULLIED", "TEACHSUP", "EMOCOAGR", "ANXMAT")

cc_compact <- cc_mods %>%
  filter(term %in% keep) %>%
  select(outcome, model, term, beta, se, ci_l, ci_u, p) %>%
  arrange(outcome, model, match(term, keep))

cc_compact$n_complete <- nrow(df_cc)
