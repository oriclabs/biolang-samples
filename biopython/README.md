# Biopython reference implementations

These programs do each sample with Biopython, pandas, NumPy, SciPy,
statsmodels, scikit-learn, matplotlib and (for single-cell data) scanpy. They do not use BioLang. Together
with the Bioconductor versions they define the expected output in
`expected/`, which every BioLang implementation must reproduce.

## Install

```
python -m venv biopython/.venv
biopython/.venv/bin/pip install -r biopython/requirements.txt     # Windows: biopython\.venv\Scripts\pip
```

The versions in `requirements.txt` are the ones the expected outputs were
checked with. Newer versions should print the same results within the
tolerance run-all uses.

## Run

From the repository root:

```
python biopython/sequences/basics.py
PYTHON_REF=biopython/.venv/bin/python ./run-all.sh --impl biopython
```

run-all runs these programs with the interpreter named by `PYTHON_REF`, or with
`python` if that is not set.

Each program prints its results to standard output. Files it writes (such as
filtered FASTA and plots) go to `out/biopython/<area>/`. Where Python's tools
answer a slightly different question from BioLang or Bioconductor, the program
follows the definition chosen in the sample's catalogue entry, and a comment
says so.
