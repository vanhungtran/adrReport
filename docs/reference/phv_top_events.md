# Top preferred terms among screened drugs

Top preferred terms among screened drugs

## Usage

``` r
phv_top_events(
  data,
  drugs,
  n = 12,
  drug_col = "drugname",
  event_col = "pt",
  case_col = NULL
)
```

## Arguments

- data:

  Case-level FAERS data.

- drugs:

  Target drugs.

- n:

  Maximum number of events to return.

- drug_col, event_col, case_col:

  Column names.

## Value

Character vector of preferred terms (original casing from data).
