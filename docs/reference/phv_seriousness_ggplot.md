# Seriousness and clinical outcome composition stacked bar chart

Case-level 100 (`Death`, `Life-threatening`, `Hospitalization`,
`Disability`, `Other serious`, `Non-serious`) per drug.

## Usage

``` r
phv_seriousness_ggplot(data, drugs = NULL, drug_col = "drugname", title = NULL)
```

## Arguments

- data:

  Case-level `data.frame` with `severity` and/or `outcome`.

- drugs:

  Optional character vector of drugs to include.

- drug_col:

  Column name holding drug names (default `"drugname"`).

- title:

  Optional plot title.

## Value

A `ggplot` object.
