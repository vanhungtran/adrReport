# Flag clinical event groups (safety domains) on a FAERS dataset

Adds one logical column per clinical event group to `data`, indicating
whether each case (`primaryid`, or row if `primaryid` is absent)
reported any preferred term belonging to that group.

## Usage

``` r
flag_event_groups(data, event_groups, event_col = "pt", prefix = "")
```

## Arguments

- data:

  FAERS `data.frame` with an event column.

- event_groups:

  Named list, `data.frame`, or dictionary path accepted by
  [`read_event_dictionary`](https://vanhungtran.github.io/faersReport/reference/read_event_dictionary.md).

- event_col:

  Column name holding preferred terms. Default `"pt"`.

- prefix:

  Optional prefix for added group columns (default `""`).

## Value

`data` with one logical column per event group added.

## Examples

``` r
d <- data.frame(
  primaryid = c("1", "1", "2"),
  pt = c("Conjunctivitis", "Headache", "Herpes zoster"),
  stringsAsFactors = FALSE
)
flag_event_groups(d, list(ocular = c("Conjunctivitis", "Dry eye"),
                          herpes = "Herpes zoster"))
#>   primaryid             pt ocular herpes
#> 1         1 Conjunctivitis   TRUE  FALSE
#> 2         1       Headache   TRUE  FALSE
#> 3         2  Herpes zoster  FALSE   TRUE
```
