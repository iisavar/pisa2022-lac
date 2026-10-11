library(dplyr)

source("R/00_config.R")

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

rhs_int <- paste(c("ESCS", "ICTRES", "ESCS:ICTRES", clima, well, controls), collapse = "+")

int_math <- pv_brr_lm(df_imp_list, pv_math, rhs_int, TRUE) %>% mutate(model = "INT", outcome = "MATH")
int_read <- pv_brr_lm(df_imp_list, pv_read, rhs_int, TRUE) %>% mutate(model = "INT", outcome = "READ")

key <- bind_rows(int_math, int_read) %>%
  filter(term %in% c("ESCS", "ICTRES", "ESCS:ICTRES"))

save_xlsx(key, "table_interaction.xlsx")
save_xlsx(bind_rows(int_math, int_read), "table_interaction_full.xlsx")  # Table S4

# Simple slopes: center ICTRES at -1 SD, the mean and +1 SD,
# so the ESCS coefficient is the slope at that level
ict_stats <- pooled_w_stats(df_imp_list, "ICTRES", w_full)
ict_mean <- ict_stats$mean
ict_sd <- ict_stats$sd

cat(sprintf("Pooled ICTRES: mean = %.4f, SD = %.4f\n", ict_mean, ict_sd))

df_imp_low  <- lapply(df_imp_list, function(d) mutate(d, ICTRES_c = ICTRES - (ict_mean - ict_sd)))
df_imp_mean <- lapply(df_imp_list, function(d) mutate(d, ICTRES_c = ICTRES - ict_mean))
df_imp_high <- lapply(df_imp_list, function(d) mutate(d, ICTRES_c = ICTRES - (ict_mean + ict_sd)))

rhs_ss <- paste(c("ESCS", "ICTRES_c", "ESCS:ICTRES_c", clima, well, controls), collapse = "+")

slopes_low <- pv_brr_lm(df_imp_low, pv_math, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "Low", outcome = "MATH")
slopes_mean <- pv_brr_lm(df_imp_mean, pv_math, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "Mean", outcome = "MATH")
slopes_high <- pv_brr_lm(df_imp_high, pv_math, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "High", outcome = "MATH")

slopes_low_read <- pv_brr_lm(df_imp_low, pv_read, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "Low", outcome = "READ")
slopes_mean_read <- pv_brr_lm(df_imp_mean, pv_read, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "Mean", outcome = "READ")
slopes_high_read <- pv_brr_lm(df_imp_high, pv_read, rhs_ss, TRUE) %>%
  filter(term == "ESCS") %>% mutate(level = "High", outcome = "READ")

simple_slopes <- bind_rows(slopes_low, slopes_mean, slopes_high,
                           slopes_low_read, slopes_mean_read, slopes_high_read) %>%
  select(outcome, level, beta, se, p, ci_l, ci_u)

save_xlsx(simple_slopes, "table_simple_slopes.xlsx")
print(simple_slopes)
