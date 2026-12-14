/*
 * What a mass spectrometer measured, from an mzML file: which spectra there
 * are, what was broken into fragments, and the strongest peaks.
 */
#include <stdio.h>
#include <stdlib.h>

#include "sample.h"

int main(void) {
    uint64_t bl = open_session();
    Text path = {0};
    text_string(&path, repo("data/small_spectra.mzML"));

    Json *spectra = callf(bl, "read_mzml", "[%s]", path.data);
    int fragments = 0;
    for (size_t i = 0; i < jlen(spectra); i++) fragments += jint(jcell(spectra, i, "ms_level")) == 2;
    printf("%zu spectra, %d of fragments\n", jlen(spectra), fragments);

    for (size_t i = 0; i < jlen(spectra); i++) {
        const Json *mz = jcell(spectra, i, "mz"), *intensity = jcell(spectra, i, "intensity");
        size_t at = 0;
        for (size_t p = 1; p < jlen(intensity); p++)
            if (jnum(jat(intensity, p)) > jnum(jat(intensity, at))) at = p;
        long long level = jint(jcell(spectra, i, "ms_level"));
        printf("%s level %lld at %.1f s, %zu peaks, strongest %.4f with %.1f\n", jstr(jcell(spectra, i, "id")), level,
               jnum(jcell(spectra, i, "rt")), jlen(mz), jnum(jat(mz, at)), jnum(jat(intensity, at)));
        if (level == 2)
            printf("  fragments of %.4f, charge %lld\n", jnum(jcell(spectra, i, "precursor_mz")),
                   jint(jcell(spectra, i, "precursor_charge")));
    }

    Json *chromatograms = callf(bl, "mzml_chromatograms", "[%s]", path.data);
    const Json *time = jcell(chromatograms, 0, "time"), *ions = jcell(chromatograms, 0, "intensity");
    printf("total ion current");
    for (size_t i = 0; i < jlen(time); i++) printf(" %.1f:%.0f", jnum(jat(time, i)), jnum(jat(ions, i)));
    printf("\n");

    json_free(chromatograms);
    json_free(spectra);
    free(path.data);
    bl_session_close(bl);
    return 0;
}
