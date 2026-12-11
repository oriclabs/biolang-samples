# Correlation and linear regression on ten samples: response against dose,
# with patient age as a second predictor. Pearson's p-value is the usual t
# test on n - 2 degrees of freedom; Spearman's and Kendall's p-values are the
# large-sample approximations (R cor.test exact = FALSE).
suppressPackageStartupMessages(library(biolang))

dose <- c(0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0)
age <- c(34, 51, 29, 62, 45, 38, 57, 41, 66, 49)
response <- c(2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9)
n <- length(dose)

# cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
r <- bl$cor(dose, response)
t <- r * sqrt((n - 2) / (1 - r * r))
p_pearson <- 2 * bl$pt(-abs(t), n - 2L)
cat(sprintf("pearson r=%.4f t=%.4f p=%.3e\n", r, t, p_pearson))

rho <- bl$spearman(dose, response)
cat(sprintf("spearman rho=%.4f p=%.3e\n", rho$coefficient, rho$p_value))
tau <- bl$kendall(dose, response)
cat(sprintf("kendall tau=%.4f p=%.3e\n", tau$coefficient, tau$p_value))
cat(sprintf("pearson age r=%.4f\n", bl$cor(age, response)))

# Simple linear regression: lm(x, y).
fit <- bl$lm(dose, response)
cat(sprintf("lm response ~ dose slope=%.4f intercept=%.4f r2=%.4f se_slope=%.4f p_slope=%.3e\n",
            fit$slope, fit$intercept, fit$r_squared, fit$std_error, fit$p_value))

# Multiple regression: a formula over a data.frame, coefficients in formula
# order.
samples <- data.frame(dose = dose, age = age, response = response)
multi <- bl$lm("response ~ dose + age", samples)
terms <- c("(Intercept)", "dose", "age")
cat(sprintf("lm response ~ dose + age %s estimate=%.4f se=%.4f p=%.3e\n", terms,
            multi$coefficients, multi$std_errors, multi$p_values), sep = "")
cat(sprintf("lm response ~ dose + age r2=%.4f adj_r2=%.4f F=%.4f p=%.3e\n", multi$r_squared,
            multi$adj_r_squared, multi$f_statistic, multi$f_p_value))
