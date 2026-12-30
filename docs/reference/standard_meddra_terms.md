# Standard MedDRA preferred terms / reaction terms for the demo dataset

A small, curated lookup of common adverse-event preferred terms that can
be used to select the "disease" of interest in the dashboard and
reports.

## Usage

``` r
standard_meddra_terms()
```

## Value

A character vector of standard MedDRA PT-style reaction terms.

## Examples

``` r
standard_meddra_terms()[1:5]
#> [1] "Nausea"         "Vomiting"       "Diarrhoea"      "Constipation"  
#> [5] "Abdominal pain"
```
