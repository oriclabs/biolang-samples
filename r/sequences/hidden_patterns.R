# Patterns that are not written out in a sequence: a binding site, the states
# behind a series, and which letters of related proteins belong together.
suppressPackageStartupMessages(library(biolang))

# A site is known from six examples; where else does it look like that?
sites <- c("TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT")
profile <- bl$pwm(sites)
hits <- bl$pwm_scan("GCTATAATGCGTACGATAATCCTACTATAGTT", profile, 2.0)
for (hit in hits) cat(sprintf("site at %d score %.4f\n", hit$pos + 1L, hit$score))

# A casino changes between a fair die and a loaded one (Durbin et al. 1998).
sides <- as.character(1:6)
casino <- list(
  states = c("fair", "loaded"),
  symbols = sides,
  initial = list(fair = 0.5, loaded = 0.5),
  transition = list(fair = list(fair = 0.95, loaded = 0.05), loaded = list(fair = 0.1, loaded = 0.9)),
  emission = list(
    fair = setNames(as.list(rep(1 / 6, 6)), sides),
    loaded = setNames(as.list(c(rep(0.1, 5), 0.5)), sides)
  )
)
rolls <- paste0("315116246446644245311321631164152133625144543631656626566666",
                "651166453132651245636664631636663162326455236266666625151631")
cat("rolls", rolls, "\n")
states <- bl$viterbi(rolls, casino)
cat("state ", toupper(substr(states, 1, 1)), "\n", sep = "")

# The same dice learnt from the rolls, in five rounds.
learnt <- bl$hmm_baum_welch(rolls, casino, 5L)
cat(sprintf("a six from the loaded die %.4f, from the fair one %.4f\n",
            learnt$emission$loaded[["6"]], learnt$emission$fair[["6"]]))
cat(sprintf("stays loaded %.4f, stays fair %.4f\n",
            learnt$transition$loaded$loaded, learnt$transition$fair$fair))

# The first 30 letters of haemoglobin alpha in four versions, two of them a letter short.
family <- c("MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL",
            "MVLSAADKTNVKAAWSKVGGHAGEYGEAL", "MVLSANDKSNVKAAWGKVGNHAGEYGEAL")
cat(bl$msa(family)$sequences, sep = "\n")
