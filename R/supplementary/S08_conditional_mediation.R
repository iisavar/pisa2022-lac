library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

ict_stats <- pooled_w_stats(df_imp_list, "ICTRES", w_full)
ict_mean <- ict_stats$mean
ict_sd <- ict_stats$sd

# path a: same as in the average decomposition (S02_mediation.R)
a_path <- supp_mediation$estimate[supp_mediation$path == "a: ESCS->ICTRES"]

int_tab <- readxl::read_xlsx("output/main/tables/table_interaction.xlsx") %>% filter(outcome == "MATH")
ss_tab <- readxl::read_xlsx("output/main/tables/table_simple_slopes.xlsx") %>% filter(outcome == "MATH")

b_ictres <- int_tab$beta[int_tab$term == "ICTRES"]
indirect <- a_path * b_ictres

# the indirect part is fixed but the total is not: the direct ESCS slope shifts
# with ICTRES level through the interaction, and so does the %
supp_conditional_mediation <- ss_tab %>%
  select(level, direct = beta) %>%
  mutate(
    indirect = indirect,
    total = direct + indirect,
    pct_indirect = round(indirect / total * 100, 1),
    ictres_value = c(ict_mean - ict_sd, ict_mean, ict_mean + ict_sd)
  ) %>%
  select(level, ictres_value, direct, indirect, total, pct_indirect)

print(supp_conditional_mediation)
