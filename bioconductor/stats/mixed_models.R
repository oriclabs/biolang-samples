# Repeated measurements: 24 patients seen five times, on a drug or a placebo.
# Each patient has a level and a trend of their own, which a mixed model
# separates from what the drug does. With lme4.
suppressPackageStartupMessages(library(lme4))
visits <- read.delim("data/clinic_visits.tsv")
show_terms <- function(fit, digits) {
  terms <- coef(summary(fit))
  cat(sprintf("%s %.*f se %.*f\n", rownames(terms), digits, terms[, 1], digits, terms[, 2]), sep = "")
}

# A number: the score, with a level and a slope for each patient.
score <- lmer(score ~ arm * visit + (visit | patient), visits)
cat(deparse1(formula(score)), "\n", sep = "")
show_terms(score, 3)
spread <- as.data.frame(VarCorr(score))
spread <- spread[is.na(spread$var2), ]
cat(sprintf("spread of %s %.3f\n", ifelse(is.na(spread$var1), spread$grp, spread$var1), spread$sdcor), sep = "")
cat(sprintf("REML log-likelihood %.3f\n", logLik(score)))

# Yes or no: whether the patient responded.
response <- glmer(responded ~ arm * visit + (1 | patient), visits, family = binomial)
cat(deparse1(formula(response)), "\n", sep = "")
show_terms(response, 2)
cat(sprintf("AIC %.2f\n", AIC(response)))

# A count: relapses since the visit before.
relapses <- glmer(relapses ~ arm + (1 | patient), visits, family = poisson)
cat(deparse1(formula(relapses)), "\n", sep = "")
show_terms(relapses, 2)
cat(sprintf("AIC %.2f\n", AIC(relapses)))
