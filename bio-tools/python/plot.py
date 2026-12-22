# A histogram of read lengths, saved as an SVG picture.
import biolang as bl

lengths = [92, 95, 97, 98, 99, 100, 100, 101, 101, 102, 103, 103, 104, 106, 109]
picture = bl.histogram(lengths, {"bins": 6, "title": "Read lengths",
                                 "xlabel": "Length (bases)", "ylabel": "Reads"})
bl.save_svg(picture, "histogram.svg")
print("Saved histogram.svg")
