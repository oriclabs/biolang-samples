# A Streamlit app on BioLang: explore what a steroid does to 14,981 genes.
#
# The results of a differential expression study (the airway study, Himes et
# al. 2014, GEO GSE52778), or a table of your own with gene, log2fc and padj
# columns: pick how sure and how large a change must be, then look at the
# volcano plot, the spread of the changes, the genes that pass, the top genes
# in each sample, and the reads of a FASTQ file. BioLang reads the files,
# filters the tables and draws every plot as SVG; Streamlit lays them out.
#
#   pip install -r apps/streamlit/requirements.txt
#   streamlit run apps/streamlit/app.py
from pathlib import Path
import tempfile

import biolang as bl
import streamlit as st

DATA = Path(__file__).resolve().parents[2] / "data"

st.set_page_config(page_title="Steroid explorer: BioLang in Streamlit", layout="wide")


@st.cache_data
def read_results(path: str):
    """The results table, as rows (Streamlit caches what it can copy)."""
    return bl.read_csv(path).to_dicts()


@st.cache_data
def read_levels(path: str):
    return bl.read_csv(path).to_dicts()


def uploaded_path(upload, suffix: str) -> str:
    """BioLang reads files by name, so an upload is saved to a temporary file first."""
    folder = Path(tempfile.gettempdir()) / "biolang-streamlit"
    folder.mkdir(exist_ok=True)
    path = folder / f"upload-{upload.file_id}{suffix}"
    if not path.exists():
        path.write_bytes(upload.getvalue())
    return str(path)


def csv_text(table) -> str:
    """The table as CSV, written by BioLang's write_csv."""
    with tempfile.TemporaryDirectory() as folder:
        path = str(Path(folder) / "table.csv")
        bl.write_csv(table, path)
        return Path(path).read_text()


def show(svg: str):
    st.image(svg, width="stretch")


# The sidebar: which table, and what counts as a change.
with st.sidebar:
    st.header("Results")
    upload = st.file_uploader("A table of your own (CSV with gene, log2fc and padj)", type="csv")
    source = uploaded_path(upload, ".csv") if upload else str(DATA / "steroid_results.csv")
    st.caption(upload.name if upload else "The airway study: airway smooth muscle cells with and without dexamethasone.")
    padj = st.select_slider("Adjusted p-value below", options=[0.001, 0.005, 0.01, 0.05, 0.1], value=0.05)
    fold = st.slider("Change of at least (log2 fold)", min_value=0.0, max_value=3.0, value=1.0, step=0.25)

rows = read_results(source)
results = bl.table(rows)
certain = bl.filter_by(results, "padj", "<", padj)
up = bl.filter_by(certain, "log2fc", ">=", fold)
down = bl.filter_by(certain, "log2fc", "<=", -fold)

st.title("What a steroid does to each gene")
genes, more, less = st.columns(3)
genes.metric("Genes", f"{bl.nrow(results):,}")
more.metric("Up", f"{bl.nrow(up):,}")
less.metric("Down", f"{bl.nrow(down):,}")

volcano, spread, passing, top, reads = st.tabs(["Volcano plot", "Changes", "Genes that pass", "Top genes", "Reads"])

with volcano:
    show(bl.volcano(results, {"p": "padj", "fc_threshold": fold, "p_threshold": padj, "width": 1000, "height": 560,
                              "title": f"padj < {padj}, |log2 fold| >= {fold}"}))

with spread:
    small = bl.filter_by(bl.filter_by(results, "log2fc", ">", -1), "log2fc", "<", 1)
    st.write(f"{bl.nrow(small):,} of {bl.nrow(results):,} genes less than doubled or halved.")
    show(bl.histogram(bl.col(results, "log2fc"), {"bins": 20, "bin_rule": "span", "title": "Most genes hardly change"}))

with passing:
    changed = bl.arrange(bl.concat(up, down), "padj")
    st.write(f"{bl.nrow(changed):,} genes, the surest first.")
    st.dataframe(changed.to_dicts(), width="stretch", hide_index=True)
    st.download_button("Download them as CSV", csv_text(changed), file_name="changed_genes.csv", mime="text/csv")

with top:
    if upload:
        st.info("The levels in each sample come with the airway study only.")
    else:
        levels = bl.table(read_levels(str(DATA / "steroid_levels.csv")))
        names = bl.col(levels, "gene")
        samples = bl.columns(levels)[1:]
        scores = [bl.normalize([row[s] for s in samples], "zscore") for row in levels.to_dicts()]
        left, right = st.columns(2)
        with left:
            show(bl.heatmap(scores, {"row_labels": names, "col_labels": samples, "title": "The top 20 genes"}))
        with right:
            gene = st.selectbox("One gene", names, index=names.index("PER1"))
            [row] = bl.filter_by(levels, "gene", "==", gene).to_dicts()
            one = bl.table({"group": [s.split("_")[0] for s in samples], "level": [row[s] for s in samples]})
            medians = [f"{g} {bl.median(bl.col(bl.filter_by(one, 'group', '==', g), 'level')):.2f}" for g in ["untreated", "treated"]]
            st.write("Median level: " + ", ".join(medians))
            show(bl.layered_plot(one, {"x": "group", "y": "level", "x_levels": ["untreated", "treated"], "title": gene,
                                       "layers": [{"geom": "boxplot"}, {"geom": "point"}]}))

with reads:
    fastq = st.file_uploader("A FASTQ file of your own", type=["fastq", "fq"])
    path = uploaded_path(fastq, ".fastq") if fastq else str(DATA / "reads.fastq")
    st.caption(fastq.name if fastq else "200 short reads that come with the samples.")
    stats = bl.fastq_stats(path)
    cells = st.columns(4)
    for cell, (label, key, form) in zip(cells, [("Reads", "n_reads", "{:,}"), ("Bases", "total_bases", "{:,}"),
                                                 ("Mean length", "mean_length", "{:.1f}"), ("Mean quality", "mean_quality", "{:.1f}")]):
        cell.metric(label, form.format(stats[key]))
    lengths = bl.col(bl.read_fastq(path), "length")
    show(bl.histogram(lengths, {"bins": 20, "title": "Read lengths"}))
