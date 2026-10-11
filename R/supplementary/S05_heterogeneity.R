library(dplyr)

# country gradients written by main/06_country_gradients.R
country_escs <- readxl::read_xlsx("output/main/tables/table_country_escs_math.xlsx")

# Cochran's Q and I2 on the country ESCS slopes (fixed effect, inverse-variance weights)
beta <- country_escs$beta
se <- country_escs$se
k <- length(beta)
w_i <- 1 / se^2
beta_bar <- sum(w_i * beta) / sum(w_i)
Q <- sum(w_i * (beta - beta_bar)^2)
df_Q <- k - 1
p_Q <- pchisq(Q, df = df_Q, lower.tail = FALSE)
I2 <- max(0, (Q - df_Q) / Q) * 100
H2 <- Q / df_Q

cat(sprintf("Cochran Q = %.2f, df = %d, p = %.4f, I2 = %.1f%%\n", Q, df_Q, p_Q, I2))

supp_heterogeneity <- tibble(
  statistic = c("Cochran_Q", "df", "p_value", "I_squared_pct", "H_squared",
                "beta_FE_pooled", "k_countries"),
  value = c(round(Q, 2), df_Q, round(p_Q, 6), round(I2, 1), round(H2, 2),
            round(beta_bar, 2), k)
)
