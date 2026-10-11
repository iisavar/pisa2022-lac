# target ("main" or "supp") is set by the master script before this is sourced
out_dir <- file.path("output", target)
out_tbl <- file.path(out_dir, "tables")
out_fig <- file.path(out_dir, "figures")

dir.create(out_tbl, recursive = TRUE, showWarnings = FALSE)
dir.create(out_fig, recursive = TRUE, showWarnings = FALSE)

save_xlsx <- function(df, filename) {
  writexl::write_xlsx(df, file.path(out_tbl, filename))
}

# each figure goes out as png and pdf (cairo so the minus signs render properly)
save_fig <- function(name, plot, w, h, dpi = 500) {
  ggplot2::ggsave(file.path(out_fig, paste0(name, ".png")),
                  plot, width = w, height = h, dpi = dpi, bg = "white")
  ggplot2::ggsave(file.path(out_fig, paste0(name, ".pdf")),
                  plot, width = w, height = h, bg = "white",
                  device = grDevices::cairo_pdf)
}
