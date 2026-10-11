# Figures 2 and 3 of the paper (ESCS x ICTRES interaction). Runs without the
# imputations: it reads the tables that 03 and 05 write to output/main/tables.
library(dplyr)
library(ggplot2)
library(readxl)

target <- "main"
out_fig <- file.path("output", target, "figures")
dir.create(out_fig, recursive = TRUE, showWarnings = FALSE)

save_fig <- function(name, plot, w, h, dpi = 500) {
  ggplot2::ggsave(file.path(out_fig, paste0(name, ".png")),
                  plot, width = w, height = h, dpi = dpi, bg = "white")
}

tbl <- "output/main/tables"
desc_imp <- read_xlsx(file.path(tbl, "table_descriptives_postimputation.xlsx"))
int_tab  <- read_xlsx(file.path(tbl, "table_interaction.xlsx"))
slopes   <- read_xlsx(file.path(tbl, "table_simple_slopes.xlsx"))

# pooled post-imputation mean and SD (same values 05 uses for the slopes)
ict_mean  <- desc_imp$w_mean[desc_imp$variable == "ICTRES"]
ict_sd    <- desc_imp$w_sd[desc_imp$variable == "ICTRES"]
escs_mean <- desc_imp$w_mean[desc_imp$variable == "ESCS"]
escs_sd   <- desc_imp$w_sd[desc_imp$variable == "ESCS"]

escs_range <- seq(escs_mean - 2 * escs_sd, escs_mean + 2 * escs_sd, length.out = 100)

ict_levels <- c("Low (−1 SD)" = "Low", "Mean" = "Mean", "High (+1 SD)" = "High")

# axis labels with a true minus sign (U+2212) instead of a hyphen
minus_lab <- function(x) gsub("-", "−", format(x, trim = TRUE, scientific = FALSE), fixed = TRUE)

theme_pub <- function() {
  theme_minimal(base_family = "serif", base_size = 11.5) +
    theme(panel.grid.minor = element_blank(),
          axis.text = element_text(colour = "black"))
}

# Each line is the simple slope from Table 3. The band is the 95% CI
# of that slope, anchored at the regional ESCS mean.
make_pred <- function(outcome_label) {
  b_ict <- int_tab$beta[int_tab$outcome == outcome_label & int_tab$term == "ICTRES"]
  ict_vals <- c(Low = ict_mean - ict_sd, Mean = ict_mean, High = ict_mean + ict_sd)

  lapply(names(ict_levels), function(lbl) {
    s <- slopes %>% filter(outcome == outcome_label, level == ict_levels[[lbl]])
    base <- b_ict * ict_vals[[ict_levels[[lbl]]]] + s$beta * escs_mean
    dx <- escs_range - escs_mean
    tibble(ESCS = escs_range,
           predicted = base + s$beta * dx,
           lo = base + pmin(s$ci_l * dx, s$ci_u * dx),
           hi = base + pmax(s$ci_l * dx, s$ci_u * dx),
           ICTRES_level = lbl)
  }) %>%
    bind_rows() %>%
    mutate(ICTRES_level = factor(ICTRES_level, levels = names(ict_levels)))
}

plot_interaction <- function(pred_df, outcome_label) {
  domain <- ifelse(outcome_label == "MATH", "Mathematics", "Reading")
  greys <- c("Low (−1 SD)" = "#B0B0B0", "Mean" = "#606060", "High (+1 SD)" = "#000000")

  ggplot(pred_df, aes(x = ESCS, y = predicted,
                      color = ICTRES_level, linetype = ICTRES_level)) +
    geom_ribbon(aes(ymin = lo, ymax = hi, fill = ICTRES_level),
                alpha = 0.12, color = NA) +
    geom_line(linewidth = 0.85) +
    scale_color_manual(values = greys, name = "ICTRES level") +
    scale_fill_manual(values = greys, guide = "none") +
    scale_linetype_manual(values = c("Low (−1 SD)" = "dotted",
                                     "Mean" = "dashed",
                                     "High (+1 SD)" = "solid"),
                          name = "ICTRES level") +
    labs(x = "ESCS (standardized)",
         y = sprintf("Predicted %s score (PISA points, centered)", domain)) +
    scale_x_continuous(labels = minus_lab) +
    scale_y_continuous(labels = minus_lab) +
    theme_pub() +
    theme(legend.position = "bottom",
          legend.key.width = unit(1.2, "cm"))
}

fig_math <- plot_interaction(make_pred("MATH"), "MATH")
fig_read <- plot_interaction(make_pred("READ"), "READ")

save_fig("fig2_interaction_math", fig_math, w = 7.8, h = 5.4)
save_fig("fig3_interaction_read", fig_read, w = 7.8, h = 5.4)

message("Done.")
