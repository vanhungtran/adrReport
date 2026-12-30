# Available adverse event domains / categories

Lists all adverse event domains present in
[`ae_domain_catalog`](https://vanhungtran.github.io/adrReport/reference/ae_domain_catalog.md).

## Usage

``` r
ae_domains(labeled = FALSE)
```

## Arguments

- labeled:

  Logical; if `TRUE`, return a named vector (`label = domain_key`)
  suitable for UI dropdowns. Default `FALSE` returns a character vector
  of domain keys.

## Value

A character vector of adverse event domain keys (optionally named with
human-readable labels).

## Examples

``` r
ae_domains()
#>  [1] "acne"                   "cardiovascular"         "dermatologic"          
#>  [4] "gastrointestinal"       "hematologic"            "hepatic"               
#>  [7] "herpesvirus"            "hypersensitivity"       "injection_site"        
#> [10] "laboratory_abnormality" "malignancy"             "neurologic"            
#> [13] "ocular"                 "psychiatric"            "renal"                 
#> [16] "respiratory"            "serious_infection"      "thromboembolism"       
ae_domains(labeled = TRUE)
#>                Acne / folliculitis                     Cardiovascular 
#>                             "acne"                   "cardiovascular" 
#>                       Dermatologic                   Gastrointestinal 
#>                     "dermatologic"                 "gastrointestinal" 
#>                        Hematologic                     Hepatic injury 
#>                      "hematologic"                          "hepatic" 
#>      Herpesvirus / viral infection     Hypersensitivity / anaphylaxis 
#>                      "herpesvirus"                 "hypersensitivity" 
#>            Injection site reaction Metabolic / laboratory abnormality 
#>                   "injection_site"           "laboratory_abnormality" 
#>                         Malignancy                         Neurologic 
#>                       "malignancy"                       "neurologic" 
#>                Ocular inflammation                        Psychiatric 
#>                           "ocular"                      "psychiatric" 
#>                       Renal injury                        Respiratory 
#>                            "renal"                      "respiratory" 
#>                  Serious infection                    Thromboembolism 
#>                "serious_infection"                  "thromboembolism" 
```
