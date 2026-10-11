library(haven)
library(dplyr)

source("R/00_config.R")

pv_math <- paste0("PV", 1:10, "MATH")
pv_read <- paste0("PV", 1:10, "READ")
repw    <- paste0("W_FSTURWT", 1:80)

# only read the columns we need, the full .SAV is very large
vars_key <- c("CNT", "W_FSTUWT", repw, pv_math, pv_read,
              "ESCS", "ICTRES", "BELONG", "RELATST", "DISCLIM", "BULLIED",
              "TEACHSUP", "EMOCOAGR", "ANXMAT", "AGE", "GRADE", "ST004D01T",
              "IMMIG", "LANGN", "LANGTEST_COG", "REPEAT")

df <- read_sav("data/raw/CY08MSP_STU_QQQ.SAV", col_select = all_of(vars_key))
df <- zap_labels(df)

lac <- c("ARG", "BRA", "CHL", "COL", "CRI", "DOM", "SLV",
         "GTM", "JAM", "MEX", "PAN", "PRY", "PER", "URY")
df <- df %>% filter(CNT %in% lac)

# LANGN = 1 if the home language matches the test language
# 997-999 are missing codes; 993 = English-medium schools in Panama
df <- df %>%
  mutate(LANGTEST_COG = ifelse(LANGTEST_COG == 993, 313, LANGTEST_COG),
         LANGN = ifelse(LANGN %in% c(997, 998, 999), NA, LANGN),
         LANGN = as.numeric(LANGN == LANGTEST_COG)) %>%
  select(-LANGTEST_COG)

key_vars <- c("ESCS", "ICTRES", "BELONG", "RELATST", "DISCLIM",
              "BULLIED", "TEACHSUP", "EMOCOAGR", "ANXMAT")

# % missing by country, before dropping Costa Rica
audit <- df %>%
  group_by(CNT) %>%
  summarise(n = n(),
            across(all_of(key_vars),
                   ~ round(mean(is.na(.)) * 100, 2),
                   .names = "miss_{.col}"))

save_xlsx(audit, "audit_missing_by_country.xlsx")

# Costa Rica has no ESCS or ICTRES in the public file (100% missing)
df <- df %>%
  filter(CNT != "CRI") %>%
  mutate(CNT = factor(CNT))

cat("Analytic sample: N =", nrow(df), "in", nlevels(df$CNT), "systems\n")

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
saveRDS(df, "data/processed/pisa2022_lac_core.rds")
