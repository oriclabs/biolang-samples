# How long did leukaemia stay away? Weeks in remission of 42 children, half on
# 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
# An event of 0 means that the child was still in remission when last seen.
# With the survival package.
library(survival)
weeks <- c(6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35,
           1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23)
events <- c(1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, rep(1, 21))
on_drug <- rep(1:0, each = 21)

# The share still in remission after each relapse on the drug.
k <- summary(survfit(Surv(weeks, events) ~ 1, subset = on_drug == 1))
cat(sprintf("week %d: %.4f of %d\n", k$time, k$surv, k$n.risk), sep = "")

# Are the two curves the same?
test <- survdiff(Surv(weeks, events) ~ on_drug)
cat(sprintf("log-rank chi2=%.4f p=%.3e\n", test$chisq, test$pvalue))

# By how much does the drug lower the risk? Many relapses fall in the same
# week, so how ties are treated matters.
for (ties in c("efron", "breslow")) {
  cox <- summary(coxph(Surv(weeks, events) ~ on_drug, ties = ties))
  cat(sprintf("%s hazard ratio %.4f (%.4f to %.4f) p=%.3e concordance %.4f\n", ties, cox$conf.int[1],
              cox$conf.int[3], cox$conf.int[4], cox$coefficients[5], cox$concordance[1]))
}
