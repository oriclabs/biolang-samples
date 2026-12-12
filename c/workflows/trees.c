/*
 * Trees: root a primate tree on its outgroup, remove a species, measure
 * distances between species, then build a neighbour-joining tree from the
 * cytochrome b genes and compare its groups with those of the first tree.
 *
 * The branch lengths of data/primates.nwk are ages in millions of years. The
 * new root goes half way along the macaque's branch. Distances between the
 * genes are Kimura's (1980), and the Robinson-Foulds distance is the number of
 * groups that only one of the two trees has. The tree calls take Newick text,
 * or the table of nodes that nw_parse() and the other tree calls return.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sample.h"

/* A tree with its root on the macaque's branch, and the smaller branch first
 * at each node; free the result. */
static Json *rooted(uint64_t bl, const Json *tree) {
    Json *rerooted = call_on(bl, "tree_reroot", tree, ", \"macaque\"");
    Json *result = call_on(bl, "tree_ladderize", rerooted, "");
    json_free(rerooted);
    return result;
}

static void print_newick(uint64_t bl, const char *label, const Json *tree) {
    Json *newick = call_on(bl, "to_newick", tree, "");
    printf("%s %s\n", label, jstr(newick));
    json_free(newick);
}

/* Compares a tree with another, given as JSON text. */
static void compare(uint64_t bl, const Json *tree, const char *name, const char *other) {
    Text more = {0};
    text_printf(&more, ", %s", other);
    Json *rf = call_on(bl, "robinson_foulds", tree, more.data);
    printf("groups shared with %s %lld Robinson-Foulds %lld\n", name, jint(jget(rf, "shared")),
           jint(jget(rf, "distance")));
    json_free(rf);
    free(more.data);
}

int main(void) {
    uint64_t bl = open_session();

    char *text = read_file(repo("data/primates.nwk"));
    text[strcspn(text, "\r\n")] = '\0';
    Text newick = {0};
    text_string(&newick, text);
    Json *primates = callf(bl, "nw_parse", "[%s]", newick.data);
    Json *tips = call_on(bl, "tree_leaves", primates, "");
    printf("tips ");
    for (size_t i = 0; i < jlen(tips); i++) printf("%s%s", i ? ", " : "", jstr(jat(tips, i)));
    Json *apart = call_on(bl, "patristic_distance", primates, ", \"human\", \"gibbon\"");
    printf("\nhuman to gibbon %.1f\n", jnum(apart));
    Json *tree = rooted(bl, primates);
    print_newick(bl, "rooted on the macaque", tree);
    Json *pruned = call_on(bl, "tree_prune", tree, ", \"gibbon\"");
    print_newick(bl, "without the gibbon", pruned);

    Text path = {0};
    text_string(&path, repo("data/primate_cytb.fa"));
    Json *genes = callf(bl, "read_alignment", "[%s]", path.data);
    printf("genes %lld of %lld bases\n", jint(jget(genes, "n_seqs")), jint(jget(genes, "length")));
    /* A matrix is {"$matrix": {nrow, ncol, data, ...}}, row by row: the first
     * row holds the distances from the human. */
    Json *distances = call_on(bl, "distance_matrix", genes, ", {\"model\": \"k80\"}");
    const Json *names = jget(genes, "names"), *data = jget(jget(distances, "$matrix"), "data");
    for (size_t i = 1; i < jlen(names); i++) printf("human to %s %.4f\n", jstr(jat(names, i)), jnum(jat(data, i)));
    Json *joined = call_on(bl, "neighbor_joining", distances, "");
    Json *joined_tree = rooted(bl, joined);
    print_newick(bl, "neighbour joining", joined_tree);

    compare(bl, joined, "the primate tree", newick.data);
    compare(bl, joined, "human beside gorilla", "\"(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));\"");

    json_free(joined_tree);
    json_free(joined);
    json_free(distances);
    json_free(genes);
    json_free(pruned);
    json_free(tree);
    json_free(apart);
    json_free(tips);
    json_free(primates);
    free(path.data);
    free(newick.data);
    free(text);
    bl_session_close(bl);
    return 0;
}
