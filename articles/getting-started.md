# Getting started

VARcheck visualises the fit of vector autoregressive (VAR) models
through a multi-panel diagnostic grid. The package does not fit models.
Instead, it takes the outputs of your existing workflow and turns them
into a structured plot.

## Setup

``` r

library(VARcheck)
set.seed(35032)
```

## Creating a `var_data` object

[`new_var_data()`](https://bsiepe.github.io/VARcheck/reference/new_var_data.md)
takes three required inputs (empirical data, model predictions, and
residuals), each as a `T × p` numeric matrix (time points × variables).
Simulated data for posterior predictive checks is optional but enables
the rightmost column of the diagnostic grid. If observations are
unequally spaced, pass their measurement times via the optional `time`
argument to show them on the x-axis.

The example below simulates a simple four-variable VAR(1) process
directly, without any modelling package.

``` r

# Simulate a VAR(1) process
T  <- 150
p  <- 4
phi <- matrix(c(0.5, 0.1, 0.0, 0.0,
                0.2, 0.4, 0.0, 0.1,
                0.0, 0.0, 0.6, 0.0,
                0.1, 0.0, 0.2, 0.3), nrow = p, byrow = TRUE)

emp <- matrix(0, T, p)
for (t in 2:T) {
  emp[t, ] <- phi %*% emp[t - 1, ] + rnorm(p, sd = 0.5)
}

# Fit a simple lag-1 linear model per variable (stand-in for a real VAR fit)
pred <- matrix(NA, T, p)
res  <- matrix(NA, T, p)
for (j in seq_len(p)) {
  fit        <- lm(emp[-1, j] ~ emp[-T, j])
  pred[-1, j] <- predict(fit)
  res[-1, j]  <- residuals(fit)
}

# Simulate from the fitted model for the posterior predictive check
sim <- matrix(0, T, p)
for (t in 2:T) {
  sim[t, ] <- phi %*% sim[t - 1, ] + rnorm(p, sd = 0.5)
}
```

``` r

vd <- new_var_data(
  empirical  = emp,
  predicted  = pred,
  residuals  = res,
  simulated  = sim,
  var_names  = c("Mood", "Energy", "Fatigue", "Anxiety")
)

vd
#> <var_data>
#>   Subjects  : 1 
#>   Variables : 4 ( Mood, Energy, Fatigue, Anxiety )
#>   Timepoints  : 150 
#>   Components: empirical, predicted, residuals, simulated
```

## The diagnostic grid

[`plot_var_check()`](https://bsiepe.github.io/VARcheck/reference/plot_var_check.md)
returns a [patchwork](https://patchwork.data-imaginist.com/) object, so
it can be printed, saved with
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html),
or combined with other plots.

``` r

plot_var_check(vd)
```

![](getting-started_files/figure-html/basic-plot-1.png)

Each row shows one variable. The columns are:

- **Empirical & Predicted**: observed values (black) against predictions
  (orange), with R² and RMSE in the bottom right. The small panel to the
  right is a marginal histogram with a Gaussian overlay.
- **Residuals**: residuals over time, annotated with the AR(1)
  coefficient and 95% CI to flag autocorrelation.
- **Residuals vs. Predicted**: scatter of residuals against predictions.
  A clear pattern here signals model misspecification.
- **Simulated**: data simulated from the fitted model, for visual
  comparison with the empirical series.

## Selecting variables and panels

Show only a subset of variables by name or index:

``` r

plot_var_check(vd, vars = c("Mood", "Fatigue"))
```

![](getting-started_files/figure-html/vars-1.png)

Drop columns you do not need. The layout adjusts automatically:

``` r

plot_var_check(vd, panels = c("data", "residuals"))
```

![](getting-started_files/figure-html/panels-1.png)

## Multiple subjects

When data comes from multiple people, pass a list of matrices (one per
subject) to
[`new_var_data()`](https://bsiepe.github.io/VARcheck/reference/new_var_data.md).
Use the `subject` argument to choose which one to plot.

``` r

emp2  <- emp + matrix(rnorm(T * p, sd = 0.2), T, p)
pred2 <- pred + matrix(rnorm(T * p, sd = 0.1), T, p)
res2  <- emp2 - pred2

vd_multi <- new_var_data(
  empirical = list(emp, emp2),
  predicted = list(pred, pred2),
  residuals = list(res, res2),
  simulated = list(sim, sim),
  var_names = c("Mood", "Energy", "Fatigue", "Anxiety")
)

plot_var_check(vd_multi, subject = 2)
```

![](getting-started_files/figure-html/multi-subject-1.png)

## Customisation

**Colours**: pass a named list with `empirical` and/or `predicted` keys.
Unspecified keys retain their defaults.

``` r

plot_var_check(vd, colors = list(predicted = "steelblue4"))
```

![](getting-started_files/figure-html/colours-1.png)

**Theme**: the default is
[`theme_varcheck()`](https://bsiepe.github.io/VARcheck/reference/theme_varcheck.md).
Add any
[`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html)
call on top of it via the `theme` argument.

``` r

plot_var_check(
  vd,
  theme = ggplot2::theme(
    text      = ggplot2::element_text(size = 9, family = "sans"),
    panel.grid.minor = ggplot2::element_blank()
  )
)
```

![](getting-started_files/figure-html/theme-1.png)

**Shared y-limits**: by default, limits are computed across all selected
variables. Override them when comparing across subjects or model
variants.

``` r

plot_var_check(vd, ylim_data = c(-3, 3), ylim_res = c(-2, 2))
```

![](getting-started_files/figure-html/ylim-1.png)

## Using mlVAR outputs

If you fit a model with
[mlVAR](https://cran.r-project.org/package=mlVAR), the
[`residuals()`](https://rdrr.io/r/stats/residuals.html) and
[`predict()`](https://rdrr.io/r/stats/predict.html) methods return
per-subject data frames. The code below shows how to assemble them into
a `var_data` object.
[`new_var_data()`](https://bsiepe.github.io/VARcheck/reference/new_var_data.md)
requires numeric matrices, so call
[`as.matrix()`](https://rdrr.io/r/base/matrix.html) on each data frame.

Assume you have already run:

``` r

library(mlVAR)

vars <- c("A", "B", "C", "D")

mlVAR_out <- mlVAR(data, vars = c("A", "B", "C", "D"),
                   idvar = "id", lags = 1,
                   dayvar = "day", beepvar = "beep")

pred_df <- predict(mlVAR_out)
res_df  <- residuals(mlVAR_out)
sim_out <- mlVAR:::resimulate(mlVAR_out, keep_missing = TRUE,
                              variance = "empirical")
```

**Single subject**

``` r

i <- 1  # subject index
unique_ids <- unique(data$id)

check_df <- new_var_data(
  empirical = as.matrix(data[data$id == unique_ids[i], vars]),
  predicted = as.matrix(pred_df[pred_df$id == unique_ids[i], vars]),
  residuals = as.matrix(res_df[res_df$id == unique_ids[i], vars]),
  simulated = as.matrix(sim_out[sim_out$id == unique_ids[i], vars])
)

plot_var_check(check_df)
```

**All subjects**

Pass a list of matrices (one per subject) to plot any individual later
with `subject = i`.

``` r

n_subj   <- length(unique_ids)

check_df_all <- new_var_data(
  empirical = lapply(unique_ids, \(id) as.matrix(data[data$id == id, vars])),
  predicted = lapply(unique_ids, \(id) as.matrix(pred_df[pred_df$id == id, vars])),
  residuals = lapply(unique_ids, \(id) as.matrix(res_df[res_df$id == id, vars])),
  simulated = lapply(unique_ids, \(id) as.matrix(sim_out[sim_out$id == id, vars]))
)

plot_var_check(check_df_all, subject = 3)
```

## Using ctsem outputs

If you fit a continuous-time model with
[ctsem](https://cran.r-project.org/package=ctsem), `ctPredict()` returns
the observed values, one-step-ahead predictions, and residuals in one
long data frame. The code below reshapes them into one matrix per
subject. Set `subjects` explicitly, because `ctPredict()` only returns
the first subject by default. With `timestep = "asdata"`, it returns
estimates only at the observed time points instead of adding
interpolated ones.

This section is based on ctsem version 3.11.1. Other versions may
require small changes to the code.

Assume you have a fitted ctsem model called `fit`:

``` r

library(ctsem)

idmap <- fit$setup$idmap
ids   <- as.character(idmap$original)
k     <- ctPredict(fit, subjects = ids, timestep = "asdata")
sim   <- ctGenerateFromFit(fit, nsamples = 1)$generated$Y
vars  <- unique(k$Row[k$Element == "y"])
```

Three short helpers extract the matrices and measurement times for a
single subject:

``` r

to_matrix <- function(id, element) {
  d <- k[k$Element == element & k$Subject == id, ]
  tapply(d$value, list(d$Obs, factor(d$Row, vars)), identity)
}

sim_matrix <- function(id) {
  subject <- idmap$new[match(id, idmap$original)]
  rows <- which(fit$standata$subject == subject)
  matrix(sim[1, rows, ], ncol = length(vars))
}

obs_time <- function(id) {
  k$Time[k$Element == "y" & k$Row == vars[1] & k$Subject == id]
}
```

Apply them to all subjects and plot any individual with `subject = i`,
where `i` is the position in `ids`:

``` r

check_df_ct <- new_var_data(
  empirical = lapply(ids, to_matrix, "y"),
  predicted = lapply(ids, to_matrix, "yprior"),
  residuals = lapply(ids, to_matrix, "errprior"),
  simulated = lapply(ids, sim_matrix),
  var_names = vars,
  time = lapply(ids, obs_time)
)

plot_var_check(check_df_ct, subject = 1)
```

Keep the following in mind when reading the plots for a ctsem model:

- **Residuals.** The uncertainty of a prediction depends on the time
  since the last observation, and is usually largest for a subject’s
  first observation. The spread of the residuals can therefore vary over
  time even if the model is correctly specified.
- **Simulated data.** For models with individual differences fitted with
  ctsem’s default optimization, `ctGenerateFromFit()` draws new values
  for the random effects. The simulated panel then shows a new person
  from the estimated population, so a difference in mean level from the
  observed series does not by itself indicate misfit.

## Reference

Haslbeck, J. M. B., Jongerling, J., Siepe, B. S., Epskamp, S., &
Waldorp, L. (2026). *Model Checking for Vector Autoregressive Models*
<https://doi.org/10.31234/osf.io/k6uz4_v3>
