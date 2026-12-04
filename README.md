# Plot Explorer (Shiny)

A point-and-click R Shiny app for exploring tabular data — scatterplots with
correlation stats and a hover readout, plus stacked bar plots. Upload any
CSV/TSV, pick your columns from dropdowns, and the plot updates live. No
coding needed to change variables or datasets.

Built from and heavily extended the
[sivkri/shiny-scatter-plot-app](https://github.com/sivkri/shiny-scatter-plot-app)
template.

---

## Features

### Scatter plot
- Choose **x** and **y** from your numeric columns.
- Optional **regression line** (least-squares fit).
- **Pearson r, r², p-value and n** annotated on the plot and printed below it.
- **Hover readout**: move the cursor over a dot and the panel below the plot
  lists that sample's label, its x and y values, and **every other column**
  for that row.
- **Download PNG** (300 dpi).

### Stacked bar plot
Two flavours, because "stack multiple columns" can mean two things:
- **Counts by category** — pick an x (grouping) column and a fill column; bars
  show counts per group, split by the fill category.
- **Stack numeric columns** — pick an x column and several numeric columns;
  each column becomes a stacked segment per group, aggregated by **mean** or
  **sum**.

> Note: stacking only makes sense when the stacked columns are genuine
> components of a total. Stacking several *alternative estimates of the same
> quantity* into one bar is not meaningful — use the scatter (or a grouped/
> dodged bar) for those comparisons.

---

## Files

| File | Purpose |
|------|---------|
| `ui.R` | User interface: file upload, plot-type switch, dynamic column selectors |
| `server.R` | Server logic: file reading, dropdown population, plots, hover, stats, download |
| `README.md` | This file |

---

## Requirements

R with these packages (only two — no plotly):

```r
install.packages(c("shiny", "ggplot2"))
```

---

## Running the app

```r
# point R at the folder containing ui.R and server.R
setwd("/path/to/this/folder")
shiny::runApp()
```

This opens the app in your browser. Then:

1. **Upload** a CSV or TSV via the *Upload CSV or TSV file* button.
2. Pick a **Plot type** (Scatter or Stacked bar).
3. Choose your columns from the dropdowns — they populate automatically from
   your file (numeric columns for x/y and stacking; all columns for grouping,
   fill and the hover label).
4. Click **Download plot (PNG)** to export.

---

## Data format

- **First row must be column names.**
- Numbers use a **point** decimal separator (`0.34`, not `0,34`).
- Missing values may be blank or `NA`; rows with a missing x or y are skipped
  in the scatter and its statistics.
- Works for any rectangular CSV/TSV — not tied to one dataset.

---

## Troubleshooting

**"Could not read the file"**
Check the file is comma- or tab-separated with a header row. Files ending
`.tsv`/`.txt` are read as tab-separated; `.csv` as comma-separated.

---

## Known limitations / design notes

- **Correlation is Pearson** (matches the linear regression line). Swap
  `method = "pearson"` for `"spearman"` in `server.R` if you need a
  rank-based correlation.

---

## Credits

- Original template: [sivkri/shiny-scatter-plot-app](https://github.com/sivkri/shiny-scatter-plot-app)
- Built with [Shiny](https://shiny.rstudio.com/) and [ggplot2](https://ggplot2.tidyverse.org/).
