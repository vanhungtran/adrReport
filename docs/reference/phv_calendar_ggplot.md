# Calendar-year disproportionality trajectory plot

Plots year-by-year signal estimates with 95
[`calendar_year_signals`](https://vanhungtran.github.io/faersReport/reference/calendar_year_signals.md),
with an optional vertical reference line marking a regulatory warning
date.

## Usage

``` r
phv_calendar_ggplot(
  cal_signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  warning_date = NULL,
  title = NULL
)
```

## Arguments

- cal_signals:

  Output of
  [`calendar_year_signals`](https://vanhungtran.github.io/faersReport/reference/calendar_year_signals.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- warning_date:

  Optional Date or `"YYYY-MM-DD"` string drawn as a dashed vertical
  reference line.

- title:

  Optional plot title.

## Value

A `ggplot` object.
