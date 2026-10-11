library(dplyr)
library(tibble)
library(mice)

if (!file.exists("data/processed/pisa2022_lac_core.rds")) source("R/01_load_data.R")
df <- readRDS("data/processed/pisa2022_lac_core.rds")

w_full <- "W_FSTUWT"
repw <- paste0("W_FSTURWT", 1:80)
pv_math <- paste0("PV", 1:10, "MATH")
pv_read <- paste0("PV", 1:10, "READ")

# BRR with Fay adjustment: factor = 1 / (R * (1 - rho)^2), rho = 0.5 as in PISA
rho_fay <- 0.5
scale_brr <- 1 / (length(repw) * (1 - rho_fay)^2)

controls <- c("AGE", "GRADE", "ST004D01T", "IMMIG", "LANGN", "REPEAT")
ses <- "ESCS"
tic <- "ICTRES"
clima <- c("BELONG", "RELATST", "DISCLIM", "BULLIED", "TEACHSUP")
well <- c("EMOCOAGR", "ANXMAT")

vars_pred <- c("CNT", ses, tic, clima, well, controls)
vars_pred <- vars_pred[vars_pred %in% names(df)]

# imputation method by variable type
cont_vars <- c(ses, tic, clima, well, "AGE")
ordinal_vars <- c("GRADE")
binary_vars <- c("ST004D01T", "LANGN", "REPEAT")
nominal_vars <- c("IMMIG")

cont_vars <- cont_vars[cont_vars %in% vars_pred]
ordinal_vars <- ordinal_vars[ordinal_vars %in% vars_pred]
binary_vars <- binary_vars[binary_vars %in% vars_pred]
nominal_vars <- nominal_vars[nominal_vars %in% vars_pred]

df_for_imp <- df[vars_pred]

if (length(binary_vars) > 0) df_for_imp[binary_vars] <- lapply(df_for_imp[binary_vars], factor)
if (length(nominal_vars) > 0) df_for_imp[nominal_vars] <- lapply(df_for_imp[nominal_vars], factor)
if (length(ordinal_vars) > 0) df_for_imp[ordinal_vars] <- lapply(df_for_imp[ordinal_vars], ordered)

imp_methods <- setNames(rep("", length(vars_pred)), vars_pred)
imp_methods[cont_vars] <- "pmm"
imp_methods[ordinal_vars] <- "polr"
imp_methods[binary_vars] <- "logreg"
imp_methods[nominal_vars] <- "polyreg"

# CNT is used as a predictor but is not imputed
pred <- mice::make.predictorMatrix(df_for_imp)
if ("CNT" %in% rownames(pred)) pred["CNT", ] <- 0

# imputation is slow, so it gets cached and reused
cache_file <- "data/processed/mice_imp_m10.rds"
if (file.exists(cache_file)) {
  cat("Loading cached imputation from", cache_file, "\n")
  imp <- readRDS(cache_file)
} else {
  cat("Running MICE (m = 10), this can take 30-40 minutes...\n")
  imp <- mice(df_for_imp, m = 10, method = imp_methods, predictorMatrix = pred,
              printFlag = FALSE, seed = 123)
  saveRDS(imp, cache_file)
}

# restore original types and attach weights and PVs (they were left out of the imputation)
df_imp_list <- lapply(seq_len(imp$m), function(i) {
  d <- complete(imp, i)
  if (length(binary_vars) > 0)
    d[binary_vars] <- lapply(d[binary_vars], function(x) as.numeric(as.character(x)))
  if (length(nominal_vars) > 0)
    d[nominal_vars] <- lapply(d[nominal_vars], factor)
  bind_cols(d, df[c(w_full, repw, pv_math, pv_read)])
})

# half of the physical cores for the 80 replicates
n_cores_detected <- parallel::detectCores(logical = FALSE)
if (is.na(n_cores_detected)) n_cores_detected <- 1L
n_cores <- max(1L, floor(n_cores_detected / 2))
cat("Using", n_cores, "core(s) for the BRR replicates\n")

w_mean <- function(x, w) {
  ok <- !is.na(x) & !is.na(w)
  sum(w[ok] * x[ok]) / sum(w[ok])
}

w_sd <- function(x, w) {
  ok <- !is.na(x) & !is.na(w)
  mu <- sum(w[ok] * x[ok]) / sum(w[ok])
  sqrt(sum(w[ok] * (x[ok] - mu)^2) / sum(w[ok]))
}

coerce_weighted_stat_var <- function(x) {
  if (is.factor(x)) {
    x_num <- suppressWarnings(as.numeric(as.character(x)))
    if (all(is.na(x_num) & !is.na(x))) x_num <- as.numeric(x)
    return(x_num)
  }
  if (is.character(x)) return(suppressWarnings(as.numeric(x)))
  x
}

# weighted mean and SD pooled across imputations
pooled_w_stats <- function(data_list, var, wcol) {
  stats_i <- lapply(data_list, function(d) {
    x <- coerce_weighted_stat_var(d[[var]]); w <- d[[wcol]]
    ok <- !is.na(x) & !is.na(w); x <- x[ok]; w <- w[ok]
    mu <- sum(w * x) / sum(w)
    list(mean = mu, var = sum(w * (x - mu)^2) / sum(w))
  })
  mu_bar <- mean(vapply(stats_i, `[[`, numeric(1), "mean"), na.rm = TRUE)
  second_moment <- mean(vapply(stats_i, function(s) s$var + s$mean^2, numeric(1)), na.rm = TRUE)
  list(mean = mu_bar, sd = sqrt(max(second_moment - mu_bar^2, 0)))
}

# Variance in two stages: within each imputed dataset (BRR-Fay + PV),
# then between imputations with Rubin's rules
pv_brr_lm <- function(data_list, y_pv, rhs, add_fe = TRUE) {

  get_coef <- function(d, wcol, ycol) {
    rhs2 <- if (add_fe && "CNT" %in% names(d)) paste(rhs, "+ CNT") else rhs
    fit <- lm(as.formula(paste(ycol, "~", rhs2)), data = d, weights = d[[wcol]])
    coef(fit)
  }

  one_imputation <- function(d) {
    pv_coefs <- lapply(y_pv, function(y) get_coef(d, w_full, y))
    terms <- Reduce(intersect, lapply(pv_coefs, names))
    q_pv <- do.call(rbind, lapply(pv_coefs, function(b) b[terms]))
    q_m <- colMeans(q_pv, na.rm = TRUE)

    one_rep <- function(i) {
      rep_coefs <- lapply(y_pv, function(y) get_coef(d, repw[i], y))
      rep_mat <- do.call(rbind, lapply(rep_coefs, function(b) b[terms]))
      colMeans(rep_mat, na.rm = TRUE)
    }

    # no fork on Windows, hence the PSOCK cluster
    if (.Platform$OS.type == "unix" && n_cores > 1L) {
      rep_list <- parallel::mclapply(seq_along(repw), one_rep, mc.cores = n_cores)
    } else if (n_cores > 1L) {
      cl <- parallel::makeCluster(n_cores)
      on.exit(parallel::stopCluster(cl), add = TRUE)
      parallel::clusterExport(
        cl, c("d", "y_pv", "rhs", "add_fe", "repw", "w_full", "get_coef", "terms"),
        envir = environment())
      rep_list <- parallel::parLapply(cl, seq_along(repw), one_rep)
    } else {
      rep_list <- lapply(seq_along(repw), one_rep)
    }

    q_rep <- do.call(rbind, rep_list)
    v_brr <- scale_brr * colSums(
      (q_rep - matrix(q_m, nrow = length(repw), ncol = length(terms), byrow = TRUE))^2,
      na.rm = TRUE)

    # measurement variance across the 10 PVs
    b_pv <- apply(q_pv, 2, var, na.rm = TRUE)
    u_m <- v_brr + (1 + 1 / length(y_pv)) * b_pv

    list(q = q_m, u = u_m, terms = terms)
  }

  per_imp <- lapply(data_list, one_imputation)

  terms <- Reduce(intersect, lapply(per_imp, function(x) x$terms))
  q_mat <- do.call(rbind, lapply(per_imp, function(x) x$q[terms]))
  u_mat <- do.call(rbind, lapply(per_imp, function(x) x$u[terms]))
  m <- nrow(q_mat)

  q_bar <- colMeans(q_mat, na.rm = TRUE)
  u_bar <- colMeans(u_mat, na.rm = TRUE)
  b_mi <- apply(q_mat, 2, var, na.rm = TRUE)

  total_var <- u_bar + (1 + 1 / m) * b_mi
  se <- sqrt(total_var)

  # Rubin df; with almost no between-imputation variance, fall back to the normal (1.96)
  between <- (1 + 1 / m) * b_mi
  df <- ifelse(is.na(between) | between < .Machine$double.eps,
               Inf, (m - 1) * (1 + (u_bar / between))^2)

  t_stat <- q_bar / se
  crit <- qt(0.975, df = df)
  crit[!is.finite(crit)] <- 1.96
  p_val <- 2 * pt(-abs(t_stat), df = df)

  tibble(
    term = terms,
    beta = as.numeric(q_bar), se = as.numeric(se),
    df = as.numeric(df), t = as.numeric(t_stat), p = as.numeric(p_val),
    ci_l = as.numeric(q_bar - crit * se),
    ci_u = as.numeric(q_bar + crit * se)
  )
}

# M1: ESCS + controls; M2: + ICTRES; M3: + school climate and well-being
rhs_m1 <- paste(c(ses, controls), collapse = "+")
rhs_m2 <- paste(c(ses, tic, controls), collapse = "+")
rhs_m3 <- paste(c(ses, tic, clima, well, controls), collapse = "+")
