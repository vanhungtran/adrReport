# Drug x event case-count bubble chart

Generic stand-in for the manuscript drug x domain bubble atlas, using
the top preferred terms (or a user-supplied event list).

## Usage

``` r
phv_bubble_ggplot(
  data,
  drugs,
  events = NULL,
  n_events = 12,
  drug_col = "drugname",
  event_col = "pt",
  case_col = NULL,
  title = "Drug x event reporting bubble"
)
```

## Arguments

- data:

  Case-level data.

- drugs:

  Target drugs.

- events:

  Optional event list; default
  [`phv_top_events`](https://vanhungtran.github.io/faersReport/reference/phv_top_events.md).

- n_events:

  Used when `events` is `NULL`.

- drug_col, event_col, case_col:

  Column names.

- title:

  Plot title.

## Value

A `ggplot`.
