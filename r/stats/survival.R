# How long did leukaemia stay away? Weeks in remission of 42 children, half on
# 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
# An event of 0 means that the child was still in remission when last seen.
suppressPackageStartupMessages(library(biolang))

drug_weeks <- c(6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35)
drug_events <- c(1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0)
placebo_weeks <- c(1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23)
placebo_events <- rep(1, 21)

# The share still in remission after each relapse on the drug.
k <- bl$kaplan_meier(drug_weeks, drug_events)
cat(sprintf("week %.0f: %.4f of %d\n", k$times, k$survival, k$at_risk), sep = "")

# Are the two curves the same?
test <- bl$log_rank_test(drug_weeks, drug_events, placebo_weeks, placebo_events)
cat(sprintf("log-rank chi2=%.4f p=%.3e\n", test$chi2, test$p_value))

# By how much does the drug lower the risk? Many relapses fall in the same
# week, so how ties are treated matters.
weeks <- c(drug_weeks, placebo_weeks)
events <- c(drug_events, placebo_events)
on_drug <- rep(c(1, 0), each = 21)
for (ties in c("efron", "breslow")) {
  cox <- bl$cox_ph(weeks, events, on_drug, list(ties = ties))
  cat(sprintf("%s hazard ratio %.4f (%.4f to %.4f) p=%.3e concordance %.4f\n", ties,
              cox$hazard_ratios, cox$hazard_ratio_lower, cox$hazard_ratio_upper,
              cox$pvalues, cox$concordance))
}
