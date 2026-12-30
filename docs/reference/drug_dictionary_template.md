# Empty skeleton for a long-form drug dictionary

Returns a correctly-shaped, empty data.frame for the long-form
dictionary input accepted by
[`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md) -
no drug content, just the expected column names, ready to be filled in
and written to a `.csv`.

## Usage

``` r
drug_dictionary_template()
```

## Value

A zero-row data.frame with columns `generic`, `variant`, `match_type`.

## Examples

``` r
drug_dictionary_template()
#> [1] generic    variant    match_type
#> <0 rows> (or 0-length row.names)
```
