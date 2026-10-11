target <- "main"
set.seed(123)
t0 <- Sys.time()

source("R/01_load_data.R")
source("R/02_design.R")   # imputation lives here, by far the slowest step
source("R/main/03_descriptives.R")
source("R/main/04_models.R")
source("R/main/05_interaction.R")
source("R/main/06_country_gradients.R")
source("R/main/07_figures.R")

cat(sprintf("Done in %.1f min\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
