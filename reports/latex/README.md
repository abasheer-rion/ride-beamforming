# Midterm report LaTeX source (very rough draft)

Build from this folder, with the repository checked out so that ../../experiments exists:

    python3 make_charts.py   # replots the color charts into figs/ from experiments/*.csv
    python3 gen_data.py      # regenerates data.tex, the saved data tables
    pdflatex report.tex && pdflatex report.tex
    pdflatex data_ref.tex && pdflatex data_ref.tex

Needs Python 3 with matplotlib, and a LaTeX install with mathptmx, booktabs, longtable, fancyhdr, titlesec, microtype and enumitem.
`figs/` holds the simulation output images used in the report (copies of files in results/) and the replotted charts.
`data_ref.tex` builds the tagged reference file of saved data tables, which is not part of the report.
