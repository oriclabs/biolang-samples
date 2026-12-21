# Streamlit on BioLang

A Streamlit app on the Python package `biolang`: what a steroid does to each
gene, see [../README.md](../README.md). `app.py` is the whole app.

```sh
python -m pip install -r apps/streamlit/requirements.txt
streamlit run apps/streamlit/app.py   # from the repository root
```

`test_app.py` runs the app with Streamlit's `AppTest`:
`python -m pytest apps/streamlit`.

Each plot is BioLang's SVG, shown with `st.image`; the tables are BioLang
tables, filtered with `filter_by`, joined with `concat` and sorted with
`arrange`, and shown with `st.dataframe`. BioLang reads files by name, so an
upload is saved to a temporary file first.
