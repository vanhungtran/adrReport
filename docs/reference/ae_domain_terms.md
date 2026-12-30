# Retrieve preferred terms for one, several, or all adverse event domains

Returns a named list mapping each requested adverse event domain to its
MedDRA preferred terms, ready to pass directly as `event_groups` to
[`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md),
[`active_comparator_signals`](https://vanhungtran.github.io/adrReport/reference/active_comparator_signals.md),
or
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

## Usage

``` r
ae_domain_terms(domains = "all")
```

## Arguments

- domains:

  Character vector of domain keys (from
  [`ae_domains`](https://vanhungtran.github.io/adrReport/reference/ae_domains.md)),
  or `"all"`/`NULL` for every domain.

## Value

A named list of character vectors (domain -\> preferred terms).

## Examples

``` r
ae_domain_terms(c("ocular", "herpesvirus"))
#> $ocular
#> [1] "Conjunctivitis"    "Dry eye"           "Blepharitis"      
#> [4] "Keratitis"         "Eye pruritus"      "Ocular hyperaemia"
#> [7] "Eye irritation"   
#> 
#> $herpesvirus
#> [1] "Herpes zoster"                  "Herpes simplex"                
#> [3] "Eczema herpeticum"              "Herpes virus infection"        
#> [5] "Disseminated herpes zoster"     "Herpes zoster ophthalmicus"    
#> [7] "Herpes simplex ophthalmic"      "Herpes simplex virus infection"
#> 
```
