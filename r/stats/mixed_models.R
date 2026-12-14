# Repeated measurements: 24 patients seen five times, on a drug or a placebo.
# Each patient has a level and a trend of their own, which a mixed model
# separates from what the drug does.
suppressPackageStartupMessages(library(biolang))

visits <- read.delim("data/clinic_visits.tsv")

show <- function(fit, digits) {
  cat(fit$formula, "\n", sep = "")
  cat(sprintf("%s %.*f se %.*f\n", fit$terms, digits, fit$coefficients,
              digits, fit$standard_errors), sep = "")
}

# A number: the score, with a level and a slope for each patient.
score <- bl$lmer("score ~ arm * visit + (visit | patient)", visits)
show(score, 3L)
spread <- score$variance_components
of <- ifelse(spread$effect == "", spread$group, spread$effect)
cat(sprintf("spread of %s %.3f\n", of, spread$sd), sep = "")
cat(sprintf("REML log-likelihood %.3f\n", score$log_likelihood))

# Yes or no: whether the patient responded.
response <- bl$glmer("responded ~ arm * visit + (1 | patient)", visits, "binomial")
show(response, 2L)
cat(sprintf("AIC %.2f\n", response$aic))

# A count: relapses since the visit before.
relapses <- bl$glmer("relapses ~ arm + (1 | patient)", visits, "poisson")
show(relapses, 2L)
cat(sprintf("AIC %.2f\n", relapses$aic))
