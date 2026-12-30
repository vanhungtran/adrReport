# Build a 2x2 contingency table for a drug-event pair

From case-level FAERS data (one row per drug-event), counts:

- `a`: cases with the drug and the event

- `b`: cases with the drug but not the event

- `c`: cases without the drug but with the event

- `d`: cases with neither

## Usage

``` r
contingency_table(
  data,
  drug,
  event,
  drug_col = "drugname",
  event_col = "pt",
  background = NULL
)
```

## Arguments

- data:

  Case-level data.frame with columns `drugname` and `pt`.

- drug:

  Character; the drug of interest.

- event:

  Character; the adverse event / preferred term of interest.

- drug_col, event_col:

  Column names for drug and event. Defaults to `"drugname"` and `"pt"`.

- background:

  Optional logical vector the length of `nrow(data)` restricting all
  four cells to a background population (e.g. an active comparator
  group). `NULL` (default) uses the whole of `data`, reproducing today's
  behavior exactly.

## Value

A named numeric vector `c(a = , b = , c = , d = )`.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
contingency_table(d, "aspirin", "Gastrointestinal haemorrhage")
#>    a    b    c    d 
#>   13   45  240 7804 
```
