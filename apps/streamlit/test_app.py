# The Streamlit app, run without a browser by Streamlit's AppTest: its counts are
# the ones in expected/visualization/steroid_plots.txt, they follow the
# sliders, and every tab draws without an error.
#
#   python -m pytest apps/streamlit/test_app.py
from pathlib import Path

from streamlit.testing.v1 import AppTest

APP = str(Path(__file__).with_name("app.py"))
EXPECTED = (Path(__file__).resolve().parents[2] / "expected" / "visualization" / "steroid_plots.txt").read_text()


def run(**sliders):
    app = AppTest.from_file(APP, default_timeout=120).run()
    for label, value in sliders.items():
        [slider] = [s for s in app.select_slider if s.label.startswith(label)] or [s for s in app.slider if s.label.startswith(label)]
        slider.set_value(value)
    if sliders:
        app.run()
    assert not app.exception, app.exception
    return app, {m.label: m.value for m in app.metric}


def test_the_counts_are_the_desktop_samples():
    """the number of genes, up and down are the desktop sample's"""
    _, metrics = run()
    assert f"genes {metrics['Genes'].replace(',', '')}" in EXPECTED
    assert f"up {metrics['Up']}, down {metrics['Down']}" in EXPECTED


def test_the_counts_follow_the_sliders():
    """the counts follow the controls"""
    _, strict = run(**{"Adjusted p-value": 0.001, "Change of at least": 2.0})
    _, loose = run()
    assert int(strict["Up"]) < int(loose["Up"]) and int(strict["Down"]) < int(loose["Down"])


def test_every_tab_draws():
    """every tab draws, and the genes that pass, PER1's medians and the reads are the desktop sample's"""
    app, _ = run()
    assert [t.label for t in app.tabs] == ["Volcano plot", "Changes", "Genes that pass", "Top genes", "Reads"]
    assert len(app.get("image")) == 5  # volcano, histogram, heatmap, box plot, read lengths
    assert "568 genes, the surest first." in [m.value for m in app.markdown]
    assert "Median level: untreated 2.98, treated 5.98" in [m.value for m in app.markdown]
    assert {m.label: m.value for m in app.metric}["Reads"] == "200"
