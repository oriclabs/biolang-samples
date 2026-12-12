# Protein structures: the backbone angles, disulfide bonds, contacts and surface
# of crambin, and how closely two crystal structures of it agree.
#
# 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13 residues
# of an mmCIF file. Where 3NIR has two positions for an atom, the one labelled A
# is used. A helix is counted as residues with phi and psi within 30 degrees of
# -60 and -45. The surface is what a 1.4 Angstrom probe can touch (Shrake and
# Rupley, 960 points an atom).
suppressPackageStartupMessages(library(biolang))

atoms <- bl$read_structure("data/crambin_1crn.pdb")   # a data.frame, one row an atom
alphas <- atoms[atoms$atom == "CA", ]
cat(sprintf("1CRN %d residues %d atoms\n", nrow(alphas), nrow(atoms)))

# The first residue has no phi, which is NaN.
angle <- function(x) ifelse(is.nan(x), "NA", sprintf("%.1f", x))
angles <- bl$torsion_angles(atoms)
cat("residue phi psi\n")
first <- head(angles, 8)
cat(sprintf("%s%d %s %s\n", first$resname, first$resseq, angle(first$phi), angle(first$psi)), sep = "")
helix <- which(abs(angles$phi + 60) <= 30 & abs(angles$psi + 45) <= 30)
cat(sprintf("residues with helix angles %d\n", length(helix)))

# contact_map() gives each pair as two positions in the table, from 0.
sulfurs <- atoms[atoms$atom == "SG", ]
bonds <- bl$contact_map(sulfurs, 2.5)
cat(sprintf("disulfide %d-%d %.2f\n", sulfurs$resseq[bonds$i + 1], sulfurs$resseq[bonds$j + 1],
            bonds$distance), sep = "")
contacts <- bl$contact_map(alphas, 8)
cat(sprintf("CA pairs within 8 Angstrom, 4 or more residues apart %d\n",
            sum(contacts$j - contacts$i >= 4)))

surface <- bl$solvent_accessibility(atoms)
most <- head(surface[order(-surface$sasa), ], 3)
cat(sprintf("exposed %s%d %.1f\n", most$resname, most$resseq, most$sasa), sep = "")
cat(sprintf("residues with no surface %d\n", sum(surface$sasa == 0)))

finer <- bl$read_structure("data/crambin_3nir_part.cif")
fit <- bl$superpose(alphas, finer[finer$atom == "CA", ], list(pair = "residue"))
cat(sprintf("1CRN on 3NIR %d CA atoms RMSD %.3f\n", fit$pairs, fit$rmsd))
