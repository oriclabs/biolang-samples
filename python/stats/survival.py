# How long did leukaemia stay away? Weeks in remission of 42 children, half on
# 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
# An event of 0 means that the child was still in remission when last seen.

import biolang as bl

drug_weeks = [6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35]
drug_events = [1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0]
placebo_weeks = [1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23]
placebo_events = [1] * 21

# The share still in remission after each relapse on the drug.
k = bl.kaplan_meier(drug_weeks, drug_events)
for week, share, children in zip(k["times"], k["survival"], k["at_risk"]):
    print(f"week {week:.0f}: {share:.4f} of {children}")

# Are the two curves the same?
test = bl.log_rank_test(drug_weeks, drug_events, placebo_weeks, placebo_events)
print(f"log-rank chi2={test['chi2']:.4f} p={test['p_value']:.3e}")

# By how much does the drug lower the risk? Many relapses fall in the same
# week, so how ties are treated matters.
weeks = drug_weeks + placebo_weeks
events = drug_events + placebo_events
on_drug = [1] * 21 + [0] * 21
for ties in ["efron", "breslow"]:
    cox = bl.cox_ph(weeks, events, on_drug, {"ties": ties})
    # One answer per thing compared, and here there is one: the drug.
    print(f"{ties} hazard ratio {cox['hazard_ratios'][0]:.4f} "
          f"({cox['hazard_ratio_lower'][0]:.4f} to {cox['hazard_ratio_upper'][0]:.4f}) "
          f"p={cox['pvalues'][0]:.3e} concordance {cox['concordance']:.4f}")
