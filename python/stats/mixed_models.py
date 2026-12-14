# Repeated measurements: 24 patients seen five times, on a drug or a placebo.
# Each patient has a level and a trend of their own, which a mixed model
# separates from what the drug does.

import pandas as pd

import biolang as bl

visits = pd.read_csv("data/clinic_visits.tsv", sep="\t")


def show(fit, digits):
    print(fit["formula"])
    for term, estimate, error in zip(fit["terms"], fit["coefficients"], fit["standard_errors"]):
        print(f"{term} {estimate:.{digits}f} se {error:.{digits}f}")


# A number: the score, with a level and a slope for each patient.
score = bl.lmer("score ~ arm * visit + (visit | patient)", visits)
show(score, 3)
for v in score["variance_components"].to_dicts():
    print(f"spread of {v['effect'] or v['group']} {v['sd']:.3f}")
print(f"REML log-likelihood {score['log_likelihood']:.3f}")

# Yes or no: whether the patient responded.
response = bl.glmer("responded ~ arm * visit + (1 | patient)", visits, "binomial")
show(response, 2)
print(f"AIC {response['aic']:.2f}")

# A count: relapses since the visit before.
relapses = bl.glmer("relapses ~ arm + (1 | patient)", visits, "poisson")
show(relapses, 2)
print(f"AIC {relapses['aic']:.2f}")
