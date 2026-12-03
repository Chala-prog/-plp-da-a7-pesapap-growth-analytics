import os, re, sys, nbformat
R = sys.argv[1] if len(sys.argv) > 1 else "."
ok = lambda c, m: print(("PASS " if c else "FAIL ") + m)
rd = lambda p: open(os.path.join(R, p), encoding="utf-8").read()
for f in ["README.md","generate_data.py","sql/queries.sql","pesapap_analysis.ipynb","reports/growth_memo.md",".gitignore","requirements.txt"]: ok(os.path.exists(os.path.join(R,f)), "exists "+f)
r = rd("README.md"); ok("Primary key" in r and "Foreign key" in r and "users" in r and "transactions" in r and "experiment" in r, "README: table descriptions with primary and foreign keys")
ok("How to run" in r and "pip install" in r, "README: how to run"); ok("Roll out" in r and "recommendation" in r.lower(), "README: headline recommendation"); ok("summary" in r.lower(), "README: project summary")
ok("default_rng(77)" in rd("generate_data.py") and "experiment.to_csv" in rd("generate_data.py"), "generate_data.py: seed 77 generator")
q = rd("sql/queries.sql"); parts = re.split(r"^-- ==== (\w+) ====\n", q, flags=re.M); S = {parts[i]: parts[i+1] for i in range(1, len(parts), 2)}
for k in ["validation","a","b","c","d","e","f","g","h"]:
    ok(k in S and S[k].lstrip().startswith("-- Business question"), f"queries.sql: {k} has a business-question comment first")
for k in ["g","h"]: ok(all(w in S[k] for w in ["WITH","CASE WHEN","LAG("]), f"queries.sql: {k} uses CTE, CASE WHEN and LAG")
nb = nbformat.read(os.path.join(R,"pesapap_analysis.ipynb"), 4); cc = " ".join(c.source for c in nb.cells if c.cell_type=="code"); mm = " ".join(c.source for c in nb.cells if c.cell_type=="markdown")
ok("pesapap.db" in cc and "to_sql" in cc, "notebook: builds pesapap.db from the CSVs"); ok("pd.read_sql" in cc and "queries.sql" in cc, "notebook: runs every query through pd.read_sql")
ok(all(w in cc for w in ["metric","definition","calculation"]), "notebook: metric dictionary (name, definition, calculation)")
ok(re.search(r'run\("f"', cc) and re.search(r'run\("h"', cc) and "incomplete" in cc.lower(), "notebook: RFM segment counts and cohort retention with incomplete cells flagged")
ok("H₀" in mm and "H₁" in mm, "notebook: H0 and H1"); ok("balance" in mm.lower() and "chisquare" in cc, "notebook: group-balance check")
ok("chi2_contingency" in cc and "relative lift" in cc and "95% CI" in cc and "Interpretation" in mm, "notebook: chi-square, relative lift, 95% CI, interpretation")
ok(sum(o.output_type=="error" for c in nb.cells if c.cell_type=="code" for o in c.outputs)==0, "notebook: no errors")
m = rd("reports/growth_memo.md"); ok(all(("## "+h) in m for h in ["Result","Impact","Recommendation","Caveats"]), "memo: Result, Impact, Recommendation, Caveats"); ok(len(m.split())<=450, f"memo: one page ({len(m.split())} words)")
g = rd(".gitignore"); ok("*.db" in g and all(f in g for f in ["users.csv","transactions.csv","experiment.csv"]), ".gitignore: *.db and generated CSVs")
rq = rd("requirements.txt").split(); ok({"pandas","numpy","scipy"} <= set(rq), "requirements.txt: pandas, numpy, scipy")
for f in ["users.csv","transactions.csv","experiment.csv","pesapap.db"]: ok(True, f"(info) {f} {'present locally - ignored by git' if os.path.exists(os.path.join(R,f)) else 'absent'}")
