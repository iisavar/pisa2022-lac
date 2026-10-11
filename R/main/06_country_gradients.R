library(dplyr)

source("R/00_config.R")

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# ESCS gradient by country, demographic controls only
# (reduced model so it still fits in the smaller samples)
rhs_country <- paste(c("ESCS", controls), collapse = "+")
countries <- levels(df_imp_list[[1]]$CNT)

out_list <- vector("list", length(countries))

for (i in seq_along(countries)) {
  cc <- countries[i]
  dcc_list <- lapply(df_imp_list, function(d) filter(d, CNT == cc))
  out_list[[i]] <- pv_brr_lm(dcc_list, pv_math, rhs_country, add_fe = FALSE) %>%
    mutate(CNT = cc)
}

out <- bind_rows(out_list) %>% filter(term == "ESCS")
save_xlsx(out, "table_country_escs_math.xlsx")
