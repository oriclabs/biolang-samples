# Correlation and linear regression on ten samples in base R: cor.test and
# lm. Response against dose, with patient age as a second predictor. Spearman
# and Kendall use the large-sample p-values (exact = FALSE); R's default for
# small untied samples is an exact or Edgeworth p-value instead.

dose <- c(0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0)
age <- c(34, 51, 29, 62, 45, 38, 57, 41, 66, 49)
response <- c(2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9)

pearson <- cor.test(dose, response, method = "pearson")
cat(sprintf("pearson r=%.4f t=%.4f p=%.3e\n", pearson$estimate, pearson$statistic, pearson$p.value))
rho <- cor.test(dose, response, method = "spearman", exact = FALSE)
cat(sprintf("spearman rho=%.4f p=%.3e\n", rho$estimate, rho$p.value))
tau <- cor.test(dose, response, method = "kendall", exact = FALSE)
cat(sprintf("kendall tau=%.4f p=%.3e\n", tau$estimate, tau$p.value))
cat(sprintf("pearson age r=%.4f\n", cor(age, response)))

fit <- summary(lm(response ~ dose))
co <- fit$coefficients
cat(sprintf("lm response ~ dose slope=%.4f intercept=%.4f r2=%.4f se_slope=%.4f p_slope=%.3e\n",
            co["dose", "Estimate"], co["(Intercept)", "Estimate"], fit$r.squared,
            co["dose", "Std. Error"], co["dose", "Pr(>|t|)"]))

multi <- summary(lm(response ~ dose + age))
co <- multi$coefficients
cat(sprintf("lm response ~ dose + age %s estimate=%.4f se=%.4f p=%.3e\n", rownames(co),
            co[, "Estimate"], co[, "Std. Error"], co[, "Pr(>|t|)"]), sep = "")
f <- multi$fstatistic
cat(sprintf("lm response ~ dose + age r2=%.4f adj_r2=%.4f F=%.4f p=%.3e\n", multi$r.squared,
            multi$adj.r.squared, f[["value"]], pf(f[["value"]], f[["numdf"]], f[["dendf"]], lower.tail = FALSE)))
