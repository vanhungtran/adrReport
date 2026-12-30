# Geographic / regional reporting distribution plot

Horizontal stacked percentage bar chart of reporting regions
(`Americas`, `Europe`, `Asia`, `Other`, `Unknown`) per drug or database.

## Usage

``` r
phv_region_ggplot(data, drugs = NULL, drug_col = "drugname", title = NULL)
```

## Arguments

- data:

  Case-level `data.frame` containing a `region` column.

- drugs:

  Optional character vector of drugs to include.

- drug_col:

  Column name for drug (default `"drugname"`).

- title:

  Optional plot title.

## Value

A `ggplot` object.
