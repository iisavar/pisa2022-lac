library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

# same as the country gradients in 06, plus ICTRES (no country FE)
rhs_country <- paste(c("ESCS", "ICTRES", controls), collapse = "+")
countries <- levels(df_imp_list[[1]]$CNT)

out_list <- vector("list", length(countries))

for (i in seq_along(countries)) {
  cc <- countries[i]
  dcc_list <- lapply(df_imp_list, function(d) filter(d, CNT == cc))
  m_math <- pv_brr_lm(dcc_list, pv_math, rhs_country, FALSE) %>% mutate(CNT = cc, outcome = "MATH")
  m_read <- pv_brr_lm(dcc_list, pv_read, rhs_country, FALSE) %>% mutate(CNT = cc, outcome = "READ")
  out_list[[i]] <- bind_rows(m_math, m_read)
}

supp_country_full <- bind_rows(out_list)
