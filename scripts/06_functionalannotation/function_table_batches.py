
# setup
import glob, io, os
import pandas as pd

OUT = "../../output/06_functionalannotation"
ANN_GLOB = f"{OUT}/annotation_batch*/eggnog_annotations_export/**/*"
MAP = f"{OUT}/mapping"

# although primary focus set on COG (for high-level overview), may extend analysis to other annotation systems later
FUNCS = {"KEGG_ko": "ko", "CAZy": "cazy", "COG_category": "cog", "KEGG_Pathway": "pathway"}


def read_emapper(path):
    with open(path) as f:
        lines = [l for l in f if not l.startswith("##")]      
    lines[0] = lines[0].lstrip("#")                           
    return pd.read_csv(io.StringIO("".join(lines)), sep="\t", dtype=str,
                       usecols=["query"] + list(FUNCS))


# 1) annotate contigs
files = [f for f in glob.glob(ANN_GLOB, recursive=True)
         if os.path.isfile(f) and "annotations" in os.path.basename(f)]
print("annotation files:", len(files))
pairs = {c: [] for c in FUNCS}
annotated_contigs = set()
for f in files:
    a = read_emapper(f)
    a["contig"] = a["query"].str.rsplit("_", n=1).str[0]
    annotated_contigs |= set(a["contig"])
    for col in FUNCS:
        p = a[["contig", col]].dropna()
        p = p[p[col] != "-"].copy()
        p[col] = p[col].str.split(",")
        if col == "COG_category":
            p[col] = p[col].apply(lambda x: list("".join(x)))     # 'KT' -> ['K','T']
        p = p.explode(col).drop_duplicates()
        p[col] = p[col].str.replace("ko:", "", regex=False).str.replace("path:", "", regex=False)
        pairs[col].append(p)

        
# 2) summarize read counts per contig and sample
parts = []
for f in glob.glob(f"{MAP}/*.idxstats.tsv"):
    s = os.path.basename(f).removesuffix(".idxstats.tsv")
    d = pd.read_csv(f, sep="\t", header=None, names=["contig", "length", "mapped", "unmapped"])
    total = d["mapped"].sum() + d["unmapped"].sum()          # includes the '*' line
    d = d[d["contig"] != "*"].assign(sample=s, total=total)
    parts.append(d[["contig", "sample", "mapped", "total"]])
cnt = pd.concat(parts)
done = [d for d in glob.glob(f"{OUT}/annotation_batch*") if os.path.isdir(f"{d}/eggnog_annotations_export")]
annotated_samples = {os.path.basename(l.strip()).replace("_contigs.fa", "")
                     for d in done for l in open(f"{d}/contig_files.txt")}
cnt = cnt[cnt["sample"].isin(annotated_samples)]
samples = cnt["sample"].unique()


# 3) create one table for each annotation system
for col, name in FUNCS.items():
    a = pd.concat(pairs[col]).drop_duplicates()
    m = a.merge(cnt, on="contig")
    m["rpm"] = m["mapped"] / m["total"] * 1e6
    tab = (m.pivot_table(index="sample", columns=col, values="rpm", aggfunc="sum", fill_value=0)
             .reindex(samples, fill_value=0))
    tab.to_csv(f"{OUT}/function_table_{name}.tsv", sep="\t")
    print(name, tab.shape)

# sanity check (reads on annotated contigs per sample)
frac = (cnt.assign(a=cnt["contig"].isin(annotated_contigs))
           .groupby("sample")[["mapped", "total", "a"]]
           .apply(lambda g: g.loc[g["a"], "mapped"].sum() / g["total"].iloc[0]))
print(frac.describe())
