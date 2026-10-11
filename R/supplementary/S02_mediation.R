library(dplyr)

if (!exists("df_imp_list") || !exists("pv_brr_lm") || !exists("w_full")) source("R/02_design.R")

X <- "ESCS"
M <- "ICTRES"
Y_pv <- pv_math

covs <- c(clima, well, controls)

rhs_M     <- paste(c(X, covs, "CNT"), collapse = "+")
rhs_Y_med <- paste(c(X, M, covs, "CNT"), collapse = "+")
rhs_Y_tot <- paste(c(X, covs, "CNT"), collapse = "+")

brr_var <- function(theta_full, theta_rep) {
  scale_brr * sum((theta_rep - theta_full)^2, na.rm = TRUE)
}

fit_coef_single <- function(data, y, rhs, wcol, term) {
  f <- as.formula(paste0(y, " ~ ", rhs))
  fit <- lm(f, data = data, weights = data[[wcol]])
  b <- coef(fit)
  if (!(term %in% names(b))) return(NA_real_)
  as.numeric(b[[term]])
}

# Rubin's rules for a single coefficient
pool_mi_scalar <- function(q, u) {
  m <- length(q)
  qbar <- mean(q, na.rm = TRUE)
  ubar <- mean(u, na.rm = TRUE)
  b <- var(q, na.rm = TRUE)
  tvar <- ubar + (1 + 1 / m) * b
  se <- sqrt(tvar)
  between <- (1 + 1 / m) * b
  df <- ifelse(is.na(between) || between < .Machine$double.eps,
               Inf, (m - 1) * (1 + (ubar / between))^2)
  t_stat <- qbar / se
  crit <- qt(0.975, df = df)
  if (!is.finite(crit)) crit <- 1.96
  list(est = qbar, se = se, df = df, t = t_stat,
       p = 2 * pt(-abs(t_stat), df = df),
       ci_l = qbar - crit * se, ci_u = qbar + crit * se)
}

# path a: ICTRES ~ ESCS + covariates + country FE. No plausible values involved
pool_path_a <- function(data_list) {
  q <- numeric(length(data_list))
  u <- numeric(length(data_list))
  for (m in seq_along(data_list)) {
    d <- data_list[[m]]
    q[m] <- fit_coef_single(d, M, rhs_M, w_full, X)
    rep_est <- sapply(repw, function(rw) fit_coef_single(d, M, rhs_M, rw, X))
    u[m] <- brr_var(q[m], rep_est)
  }
  pool_mi_scalar(q, u)
}

# paths b, c' and c: variance also includes the PV component
pool_path_pv <- function(data_list, rhs, term) {
  q <- numeric(length(data_list))
  u <- numeric(length(data_list))
  for (m in seq_along(data_list)) {
    d <- data_list[[m]]
    q_pv <- sapply(Y_pv, function(y) fit_coef_single(d, y, rhs, w_full, term))
    q[m] <- mean(q_pv, na.rm = TRUE)
    rep_est <- sapply(repw, function(rw) {
      mean(sapply(Y_pv, function(y) fit_coef_single(d, y, rhs, rw, term)), na.rm = TRUE)
    })
    u[m] <- brr_var(q[m], rep_est) + (1 + 1 / length(Y_pv)) * var(q_pv, na.rm = TRUE)
  }
  pool_mi_scalar(q, u)
}

# indirect effect a*b, recomputed in every replicate
pool_indirect <- function(data_list) {
  q <- numeric(length(data_list))
  u <- numeric(length(data_list))
  for (m in seq_along(data_list)) {
    d <- data_list[[m]]
    a_m <- fit_coef_single(d, M, rhs_M, w_full, X)
    b_pv <- sapply(Y_pv, function(y) fit_coef_single(d, y, rhs_Y_med, w_full, M))
    b_m <- mean(b_pv, na.rm = TRUE)
    q[m] <- a_m * b_m
    ind_rep <- sapply(repw, function(rw) {
      a_r <- fit_coef_single(d, M, rhs_M, rw, X)
      b_r <- mean(sapply(Y_pv, function(y) fit_coef_single(d, y, rhs_Y_med, rw, M)),
                  na.rm = TRUE)
      a_r * b_r
    })
    u[m] <- brr_var(q[m], ind_rep) + (1 + 1 / length(Y_pv)) * var(a_m * b_pv, na.rm = TRUE)
  }
  pool_mi_scalar(q, u)
}

res_a   <- pool_path_a(df_imp_list)
res_b   <- pool_path_pv(df_imp_list, rhs_Y_med, M)
res_cp  <- pool_path_pv(df_imp_list, rhs_Y_med, X)
res_c   <- pool_path_pv(df_imp_list, rhs_Y_tot, X)
res_ind <- pool_indirect(df_imp_list)

supp_mediation <- tibble(
  path = c("a: ESCS->ICTRES", "b: ICTRES->MATH|ESCS",
           "c': ESCS->MATH (direct)", "c: ESCS->MATH (total)", "indirect (a x b)"),
  estimate = c(res_a$est, res_b$est, res_cp$est, res_c$est, res_ind$est),
  se   = c(res_a$se, res_b$se, res_cp$se, res_c$se, res_ind$se),
  df   = c(res_a$df, res_b$df, res_cp$df, res_c$df, res_ind$df),
  t    = c(res_a$t, res_b$t, res_cp$t, res_c$t, res_ind$t),
  p    = c(res_a$p, res_b$p, res_cp$p, res_c$p, res_ind$p),
  ci_l = c(res_a$ci_l, res_b$ci_l, res_cp$ci_l, res_c$ci_l, res_ind$ci_l),
  ci_u = c(res_a$ci_u, res_b$ci_u, res_cp$ci_u, res_c$ci_u, res_ind$ci_u)
) %>%
  mutate(percent_mediated = ifelse(path == "indirect (a x b)",
                                   100 * (estimate / res_c$est), NA_real_))

print(supp_mediation %>% select(path, estimate, se, ci_l, ci_u, percent_mediated), n = 5)

# c' + a*b should come out very close to c
cat(sprintf("\nCheck: c' + a*b = %.4f + %.4f = %.4f, c = %.4f\n",
            res_cp$est, res_ind$est, res_cp$est + res_ind$est, res_c$est))
