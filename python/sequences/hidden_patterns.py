# Patterns that are not written out in a sequence: a binding site, the states
# behind a series, and which letters of related proteins belong together.

import biolang as bl

# A site is known from six examples; where else does it look like that?
sites = ["TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT"]
profile = bl.pwm(sites)
for hit in bl.pwm_scan("GCTATAATGCGTACGATAATCCTACTATAGTT", profile, 2.0):
    print(f"site at {hit['pos'] + 1} score {hit['score']:.4f}")

# A casino changes between a fair die and a loaded one (Durbin et al. 1998).
casino = {
    "states": ["fair", "loaded"],
    "symbols": list("123456"),
    "initial": {"fair": 0.5, "loaded": 0.5},
    "transition": {"fair": {"fair": 0.95, "loaded": 0.05}, "loaded": {"fair": 0.1, "loaded": 0.9}},
    "emission": {
        "fair": {side: 1 / 6 for side in "123456"},
        "loaded": {side: 0.5 if side == "6" else 0.1 for side in "123456"},
    },
}
rolls = ("315116246446644245311321631164152133625144543631656626566666"
         "651166453132651245636664631636663162326455236266666625151631")
print("rolls", rolls)
print("state", "".join(state[0].upper() for state in bl.viterbi(rolls, casino)))

# The same dice learnt from the rolls, in five rounds.
learnt = bl.hmm_baum_welch(rolls, casino, 5)
emission, transition = learnt["emission"], learnt["transition"]
print(f"a six from the loaded die {emission['loaded']['6']:.4f}, from the fair one {emission['fair']['6']:.4f}")
print(f"stays loaded {transition['loaded']['loaded']:.4f}, stays fair {transition['fair']['fair']:.4f}")

# The first 30 letters of haemoglobin alpha in four versions, two of them a letter short.
family = ["MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL",
          "MVLSAADKTNVKAAWSKVGGHAGEYGEAL", "MVLSANDKSNVKAAWGKVGNHAGEYGEAL"]
for row in bl.msa(family)["sequences"]:
    print(row)
