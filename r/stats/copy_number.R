# Where does a chromosome's copy number change? Log2 ratios of tumour to
# normal, cut into segments by circular binary segmentation.
suppressPackageStartupMessages(library(biolang))

ratios <- as.numeric(readLines("data/log2_ratios.txt"))
cat(sprintf("%d bins\n", length(ratios)))
segments <- bl$cbs_segment(ratios)
called <- bl$cn_call(segments, 2L) # people have two copies of a chromosome
cat(sprintf("bins %d to %d: mean %.3f, copies %d\n", called$start + 1L, called$end,
            called$mean_ratio, called$copy_number), sep = "")
