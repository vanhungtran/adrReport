# Curated adverse event domain / category catalog

Maps MedDRA-style preferred terms to clinically grouped adverse event
domains (including the safety domains used in atopic dermatitis
pharmacovigilance as well as general organ-system domains). Used by
[`ae_domains`](https://vanhungtran.github.io/adrReport/reference/ae_domains.md),
[`ae_domain_terms`](https://vanhungtran.github.io/adrReport/reference/ae_domain_terms.md),
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md),
and
[`generate_report`](https://vanhungtran.github.io/adrReport/reference/generate_report.md).

## Usage

``` r
ae_domain_catalog()
```

## Value

A `data.frame` with columns `domain`, `domain_label`, and `pt`.

## Examples

``` r
head(ae_domain_catalog())
#>        domain                  domain_label                         pt
#> 1 herpesvirus Herpesvirus / viral infection              Herpes zoster
#> 2 herpesvirus Herpesvirus / viral infection             Herpes simplex
#> 3 herpesvirus Herpesvirus / viral infection          Eczema herpeticum
#> 4 herpesvirus Herpesvirus / viral infection     Herpes virus infection
#> 5 herpesvirus Herpesvirus / viral infection Disseminated herpes zoster
#> 6 herpesvirus Herpesvirus / viral infection Herpes zoster ophthalmicus
```
