# Top adverse events (preferred terms) horizontal bar chart

Displays the most frequently reported MedDRA preferred terms by unique
case count across the screened drugs, stacked by drug.

## Usage

``` r
phv_top_events_bar_ggplot(
  data,
  drugs = NULL,
  n = 12,
  drug_col = "drugname",
  event_col = "pt",
  title = NULL
)
```

## Arguments

- data:

  Case-level `data.frame`.

- drugs:

  Optional character vector of drugs to include.

- n:

  Number of top preferred terms to show (default `12`).

- drug_col, event_col:

  Column names for drug and event.

- title:

  Optional plot title.

## Value

A `ggplot` object.
