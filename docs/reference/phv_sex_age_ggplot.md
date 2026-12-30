# Age-group x sex population pyramid by drug

Diverging horizontal bar chart (Female left, Male right) across age
groups, faceted by drug when multiple drugs are selected.

## Usage

``` r
phv_sex_age_ggplot(data, drugs = NULL, drug_col = "drugname", title = NULL)
```

## Arguments

- data:

  Case-level `data.frame` with `age_group` and `sex`.

- drugs:

  Optional character vector of drugs to include.

- drug_col:

  Column name holding drug names (default `"drugname"`).

- title:

  Optional plot title.

## Value

A `ggplot` object.
