# BSGL: Bayesian Spatial Group Lasso

<p align="center">
  <img src="man/figures/logo.png" alt="BSGL hex logo" width="180">
</p>

R code and prepared examples for *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.

## Simulation: two ways to run

Both options refit BSGL, GSVC, GGP-GAM, and MGWR on the same prepared
simulation: 1,000 training sites, 200 held-out sites, and five predictors.
No prior fit or repository clone is needed.

**Option A: one command.** In a fresh R session, run:

```r
source("https://raw.githubusercontent.com/Qishi7/BSGL/main/run_demo.R")
```

This installs the tested package revision and required dependencies if needed.
The result is `results/demo_method_comparison.csv` in your current working
directory. Completion means four `Success` rows with finite `Test_MSE` and
`Test_MAE`. A failed or omitted method is reported in `Status` and `Message`,
and the script stops with an error. Set `DEMO_SAVE_PREDICTIONS=true` before
running to also write all 200 held-out predictions per method to
`results/demo_predictions.csv`.

**Option B: guided vignette.** In a fresh R session, run:

```r
source("https://raw.githubusercontent.com/Qishi7/BSGL/main/scripts/tutorials/BSGL_setup.R")
```

This installs BSGL if needed, runs the [step-by-step package vignette](vignettes/simulation_demo.Rmd),
and saves the tutorial HTML and four-method comparison CSV in `BSGL_Option_B/`.
In an interactive R session, the HTML opens automatically. The downloaded
`.Rmd` can also be opened in RStudio to run one chunk at a time. If Pandoc is
unavailable, the launcher runs the equivalent R tutorial and opens its
pre-rendered HTML. Option B is independent of Option A.

From a cloned repository, Option A is `Rscript run_demo.R`. Option B is:

```sh
Rscript scripts/tutorials/BSGL_setup.R
```

## MODIS EVI example

In a fresh R session, run:

```r
source("https://raw.githubusercontent.com/Qishi7/BSGL/main/run_real_demo.R")
```

This separate local example refits the four methods on a 200-observation
MODIS subset and writes `results/real_demo_method_comparison.csv`. It is not
the 10,000-site manuscript analysis. MGWR can take substantially longer with
larger samples; set `REAL_DEMO_RUN_MGWR=false` to omit its local fit.

| Example | Methods run by default | Output |
| --- | --- | --- |
| Simulation, `n = 1000`, `m = 5` | BSGL, GSVC, GGP-GAM, MGWR | `results/demo_method_comparison.csv` |
| MODIS EVI, 200-observation local sample | BSGL, GSVC, GGP-GAM, MGWR | `results/real_demo_method_comparison.csv` |

Each CSV reports `Method`, `Status`, `Test_MSE`, `Test_MAE`, and `Message`.
To install from a clone, use `R CMD INSTALL .` and then `library(BSGL)` in R.

## Results and documentation

The demos refit models locally. Their example CSVs are
`results/demo_method_comparison.csv` and
`results/real_demo_method_comparison.csv`; manuscript-reference analyses are
retained separately under `results/simulation/` and `results/real_data/`.
The simulation 10-replicate tables are:

- `results/simulation/rep10_metrics_by_replicate.csv`
- `results/simulation/rep10_scp_by_replicate.csv`
- `results/simulation/rep10_metrics_summary.csv`
- `results/simulation/rep10_scp_summary.csv`

Real-data results, including the four-method comparison, are under `results/real_data/`. Figures are under `figures/`; reproduction code is under `scripts/`. Worked examples are in `vignettes/simulation_demo.Rmd` and `vignettes/modis_real_data_demo.Rmd`.

Core functions include `fit_bsgl()`, `pred_bsgl()`, `fit_gs()`, `pred_gs()`, `fit_gam()`, `pred_gam()`, `fit_mgwr()`, and `pred_mgwr()`. R >= 4.1.0 is required; package dependencies are listed in `DESCRIPTION`.

## Resources

For a fresh installation and both default demos, allow roughly 2 GB of free
disk space and at least 2 GB of RAM. The prepared real-data file is about
40 MB; installation of R packages is the larger download. Runtime varies by
platform and whether prebuilt package binaries are available. More memory may
be needed when `GWmodel` must be compiled from source.

The `vignettes/` folder contains the simulation tutorial and an optional
MODIS application.

**Windows:** If package loading fails with “An Application Control policy has blocked this file,” try turning off Smart App Control in Windows Security, then restart R and rerun the command.

## Citation

Q. Zhan, C.-H. Yu, Y. Chen, Z. Dong, and R. Guhaniyogi, *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.
