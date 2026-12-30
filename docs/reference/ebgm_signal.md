# Empirical Bayes Geometric Mean (EBGM) signal

A pragmatic, self-contained implementation using a Gamma-Poisson
shrinkage that approximates the Multi-Item Gamma Poisson Shrinker used
by FDA. The prior is estimated from the full data marginals.

## Usage

``` r
ebgm_signal(a, e, prior_alpha = 0.5, prior_beta = 1, a_prior = 1)
```

## Arguments

- a:

  Observed count for the drug-event pair.

- e:

  Expected count under independence (see `expected_count`).

- prior_alpha, prior_beta:

  Shape/rate of the Gamma prior on the relative rate. Defaults to an
  approximately non-informative Gamma(0.5, 1).

- a_prior:

  Weight of the prior (pseudo-count). Default 1 (standard formulation
  where the expected count enters the posterior rate directly).

## Value

Named list with `ebgm`, `eb05` and `eb95`.
