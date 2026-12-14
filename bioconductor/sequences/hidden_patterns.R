# Patterns that are not written out in a sequence: a binding site, the states
# behind a series, and which letters of related proteins belong together. With
# Biostrings, HMM and msa.
suppressPackageStartupMessages({
  library(Biostrings)
  library(HMM)
  library(msa)
})

# A site is known from six examples; where else does it look like that?
sites <- c("TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT")
shares <- consensusMatrix(sites)[c("A", "C", "G", "T"), ] / length(sites)
profile <- log2(pmax(shares, 0.001) / 0.25)
hits <- matchPWM(profile, "GCTATAATGCGTACGATAATCCTACTATAGTT", min.score = 2, with.score = TRUE)
cat(sprintf("site at %d score %.4f\n", start(hits), mcols(hits)$score), sep = "")

# A casino changes between a fair die and a loaded one (Durbin et al. 1998).
casino <- initHMM(c("fair", "loaded"), as.character(1:6), c(0.5, 0.5),
                  rbind(c(0.95, 0.05), c(0.1, 0.9)), rbind(rep(1 / 6, 6), c(rep(0.1, 5), 0.5)))
rolls <- "315116246446644245311321631164152133625144543631656626566666651166453132651245636664631636663162326455236266666625151631"
thrown <- strsplit(rolls, "")[[1]]
cat("rolls ", rolls, "\n", sep = "")
cat("state ", toupper(substr(viterbi(casino, thrown), 1, 1)), "\n", sep = "")

# The same dice learnt from the rolls, in five rounds.
learnt <- baumWelch(casino, thrown, 5)$hmm
cat(sprintf("a six from the loaded die %.4f, from the fair one %.4f\n",
            learnt$emissionProbs["loaded", "6"], learnt$emissionProbs["fair", "6"]))
cat(sprintf("stays loaded %.4f, stays fair %.4f\n",
            learnt$transProbs["loaded", "loaded"], learnt$transProbs["fair", "fair"]))

# The first 30 letters of haemoglobin alpha in four versions, two of them a letter short.
family <- AAStringSet(c(a = "MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", b = "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL",
                        c = "MVLSAADKTNVKAAWSKVGGHAGEYGEAL", d = "MVLSANDKSNVKAAWGKVGNHAGEYGEAL"))
invisible(capture.output(aligned <- msa(family, "Muscle", order = "input")))
cat(as.character(aligned), sep = "\n")
