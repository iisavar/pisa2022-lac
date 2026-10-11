library(tidyverse)
library(readxl)

source("R/00_config.R")

# proper minus sign on the axes instead of a hyphen
label_minus <- function(accuracy = 1) {
  function(x) gsub("-", "−", scales::label_number(accuracy = accuracy)(x), fixed = TRUE)
}

theme_pub <- function() {
  theme_minimal(base_family = "serif", base_size = 11.5) +
    theme(panel.grid.minor = element_blank(),
          panel.grid.major.y = element_blank(),
          axis.text = element_text(colour = "black"))
}

country <- read_xlsx(file.path(out_tbl, "table_country_escs_math.xlsx"))

sig_stars <- function(p) case_when(p < 0.001 ~ "***", p < 0.01 ~ "**", p < 0.05 ~ "*", TRUE ~ "")

forest <- country %>%
  arrange(beta) %>%
  mutate(CNT = fct_inorder(CNT),
         stars = sig_stars(p),
         label_text = sprintf("%.2f [%.2f, %.2f] %s", beta, ci_l, ci_u, stars))

# put the label just right of the CI, offset scaled to the axis range
span <- max(forest$ci_u, na.rm = TRUE) - min(forest$ci_l, na.rm = TRUE)
forest <- forest %>% mutate(x_star = ci_u + 0.05 * span)

p_forest <- ggplot(forest, aes(x = beta, y = CNT)) +
  geom_vline(xintercept = 0, linewidth = 0.30, linetype = "dashed", colour = "grey45") +
  geom_errorbar(aes(xmin = ci_l, xmax = ci_u), orientation = "y",
                width = 0.12, linewidth = 0.55, colour = "grey35") +
  geom_point(shape = 21, size = 2.4, fill = "white", colour = "black", stroke = 0.75) +
  geom_text(aes(x = x_star, label = label_text),
            size = 3.2, family = "serif", hjust = 0, vjust = 0.5) +
  scale_x_continuous(labels = label_minus(1), expand = expansion(mult = c(0.02, 0.35))) +
  labs(x = "ESCS coefficient on mathematics (PISA points)", y = NULL) +
  theme_pub()

save_fig("fig4_forest_escs_math", p_forest, 7.8, 5.8)
