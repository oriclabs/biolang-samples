# BLAST results, a protein's properties and primer melting temperatures.
#
# The search is blastn's, of two pieces of phage phiX174, saved as XML. Each row
# is one alignment (HSP); the best of a query is the one with the highest bit
# score. Positions are 1-based with both ends included, and BLAST gives the
# subject's start after its end on the minus strand. Melting temperatures are
# by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
# sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each strand.
suppressPackageStartupMessages(library(biolang))

hits <- bl$read_blast("data/phage_blastn.xml")   # a data.frame
cat("query length hsps best_hit identity aligned covered evalue bits strand\n")
for (hsps in split(hits, hits$qseqid)) {
  best <- hsps[which.max(hsps$bitscore), ]
  ends <- range(best$sstart, best$send)
  covered <- 100 * (best$qend - best$qstart + 1) / best$qlen
  cat(sprintf("%s %d %d %s:%d-%d %.2f %d %.1f %.3e %.1f %s\n", best$qseqid, best$qlen, nrow(hsps),
              strsplit(best$sseqid, "|", fixed = TRUE)[[1]][4], ends[1], ends[2], best$pident,
              best$length, covered, best$evalue, best$bitscore,
              if (best$sstart < best$send) "+" else "-"))
}

proteins <- c(
  ubiquitin = "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG",
  lysozyme = paste0("KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLC",
                    "NIPCSALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL")
)
cat("protein residues daltons pI charge_pH7 gravy instability extinction\n")
for (name in names(proteins)) {
  p <- bl$protein_properties(bl_protein(proteins[[name]]))
  cat(sprintf("%s %d %.1f %.2f %.2f %.3f %.2f %d\n", name, p$length, p$molecular_weight,
              p$isoelectric_point, p$charge, p$gravy, p$instability_index, p$extinction_cystines))
}

primers <- c("M13 forward" = "GTAAAACGACGGCCAGT", "M13 reverse" = "CAGGAAACAGCTATGAC")
conditions <- list(method = "nn", table = "santalucia_2004", conc = 250, template_conc = 250,
                   mg = 1.5, dntps = 0.2)
cat("primer bases wallace nearest_neighbour\n")
for (name in names(primers)) {
  seq <- bl_dna(primers[[name]])
  cat(sprintf("%s %d %.0f %.2f\n", name, nchar(primers[[name]]),
              bl$tm(seq, list(method = "wallace")), bl$tm(seq, conditions)))
}
