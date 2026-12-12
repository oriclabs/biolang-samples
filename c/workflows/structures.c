/*
 * Protein structures: the backbone angles, disulfide bonds, contacts and
 * surface of crambin, and how closely two crystal structures of it agree.
 *
 * 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13
 * residues of an mmCIF file. Where 3NIR has two positions for an atom, the one
 * labelled A is used. A helix is counted as residues with phi and psi within 30
 * degrees of -60 and -45. The surface is what a 1.4 Angstrom probe can touch
 * (Shrake and Rupley, 960 points an atom).
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

static Json *read_structure(uint64_t bl, const char *file) {
    Text path = {0};
    text_string(&path, repo(file));
    Json *atoms = callf(bl, "read_structure", "[%s]", path.data);
    free(path.data);
    return atoms;
}

/* The atoms of one name, such as CA, as JSON text for another call; free it. */
static char *named(const Json *atoms, const char *name) {
    Text t = {0};
    const Json *table = jget(atoms, "$table");
    int shown = 0;
    text_printf(&t, "{\"$table\": {\"columns\": ");
    text_json(&t, jget(table, "columns"));
    text_printf(&t, ", \"rows\": [");
    for (size_t i = 0; i < jlen(atoms); i++) {
        if (strcmp(jstr(jcell(atoms, i, "atom")), name) != 0) continue;
        if (shown++) text_printf(&t, ", ");
        text_json(&t, jat(jget(table, "rows"), i));
    }
    text_printf(&t, "]}}");
    return t.data;
}

/* Degrees; the first residue has no phi, which is NaN. */
static void print_angle(double angle) {
    if (isnan(angle)) printf(" NA");
    else printf(" %.1f", angle);
}

typedef struct {
    const char *residue;
    long long number;
    double area;
} Surface;

static int by_area(const void *a, const void *b) {
    double x = ((const Surface *)a)->area, y = ((const Surface *)b)->area;
    return (x < y) - (x > y);
}

int main(void) {
    uint64_t bl = open_session();

    Json *atoms = read_structure(bl, "data/crambin_1crn.pdb");
    char *alphas = named(atoms, "CA"), *sulfurs = named(atoms, "SG");
    Json *angles = call_on(bl, "torsion_angles", atoms, "");
    printf("1CRN %zu residues %zu atoms\n", jlen(angles), jlen(atoms));
    printf("residue phi psi\n");
    int helix = 0;
    for (size_t i = 0; i < jlen(angles); i++) {
        double phi = jnum(jcell(angles, i, "phi")), psi = jnum(jcell(angles, i, "psi"));
        helix += fabs(phi + 60) <= 30 && fabs(psi + 45) <= 30;
        if (i >= 8) continue;
        printf("%s%lld", jstr(jcell(angles, i, "resname")), jint(jcell(angles, i, "resseq")));
        print_angle(phi);
        print_angle(psi);
        printf("\n");
    }
    printf("residues with helix angles %d\n", helix);

    /* contact_map() gives each pair as two positions in the table, from 0. */
    Json *sulfur_atoms = json_parse(sulfurs);
    Json *bonds = callf(bl, "contact_map", "[%s, 2.5]", sulfurs);
    for (size_t k = 0; k < jlen(bonds); k++) {
        size_t i = (size_t)jint(jcell(bonds, k, "i")), j = (size_t)jint(jcell(bonds, k, "j"));
        printf("disulfide %lld-%lld %.2f\n", jint(jcell(sulfur_atoms, i, "resseq")),
               jint(jcell(sulfur_atoms, j, "resseq")), jnum(jcell(bonds, k, "distance")));
    }
    Json *contacts = callf(bl, "contact_map", "[%s, 8.0]", alphas);
    int apart = 0;
    for (size_t k = 0; k < jlen(contacts); k++)
        apart += jint(jcell(contacts, k, "j")) - jint(jcell(contacts, k, "i")) >= 4;
    printf("CA pairs within 8 Angstrom, 4 or more residues apart %d\n", apart);

    Json *areas = call_on(bl, "solvent_accessibility", atoms, "");
    size_t n = jlen(areas);
    Surface *surface = malloc(n * sizeof *surface);
    int buried = 0;
    for (size_t i = 0; i < n; i++) {
        surface[i] = (Surface){jstr(jcell(areas, i, "resname")), jint(jcell(areas, i, "resseq")),
                               jnum(jcell(areas, i, "sasa"))};
        buried += surface[i].area == 0;
    }
    qsort(surface, n, sizeof *surface, by_area);
    for (size_t i = 0; i < 3; i++)
        printf("exposed %s%lld %.1f\n", surface[i].residue, surface[i].number, surface[i].area);
    printf("residues with no surface %d\n", buried);

    Json *finer = read_structure(bl, "data/crambin_3nir_part.cif");
    char *finer_alphas = named(finer, "CA");
    Json *fit = callf(bl, "superpose", "[%s, %s, {\"pair\": \"residue\"}]", alphas, finer_alphas);
    printf("1CRN on 3NIR %lld CA atoms RMSD %.3f\n", jint(jget(fit, "pairs")), jnum(jget(fit, "rmsd")));

    json_free(fit);
    free(finer_alphas);
    json_free(finer);
    free(surface);
    json_free(areas);
    json_free(contacts);
    json_free(bonds);
    json_free(sulfur_atoms);
    json_free(angles);
    free(sulfurs);
    free(alphas);
    json_free(atoms);
    bl_session_close(bl);
    return 0;
}
