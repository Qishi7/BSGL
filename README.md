# BSGL: Bayesian Spatial Group Lasso

<p align="center">
  <img src="man/figures/logo.png" alt="BSGL hex logo" width="180">
</p>

R code and prepared examples for *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.

## Simulation: two ways to run

Both options refit BSGL, GSVC, GGP-GAM, and MGWR on the same prepared
simulation: 1,000 training sites, 200 held-out sites, and five predictors.
No prior fit or repository clone is needed. The simulation launchers use the same
[BSGL source snapshot](https://github.com/Qishi7/BSGL/tree/2fac50395920b6682e992c29acc7940dd6f12b35).
All four fits run on your computer.

**Before you start**

1. Use a current R release with the recommended packages. You need internet
   access to GitHub, raw.githubusercontent.com and a compatible R package
   repository. First setup downloads the repository and its dependencies.
2. Start a fresh R session in a new, empty, writable directory. Use `getwd()`
   to check its location. Keep earlier results elsewhere. Repeating a demo
   can replace its output. Use a writable personal package library.
3. Choose either option. Leave the default settings in place for the
   four-method comparison. Restart R before switching installed versions.
   See [Resources](#resources) for installation help.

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
and writes a four-method comparison CSV in `BSGL_Option_B/`.
In an interactive session, the launcher opens the HTML when available. The downloaded
`.Rmd` can also be opened in RStudio to run one chunk at a time. When Pandoc,
knitr or rmarkdown is unavailable, the launcher runs the same
steps as an R script. The HTML in that case is a pre-rendered reference if
available. Your local results are in
`BSGL_Option_B/option_b_method_comparison.csv`. Check for these four rows
and finite values in both error columns. A failed fit stops the tutorial.

| Method | Status | Test_MSE | Test_MAE |
| --- | --- | ---: | ---: |
| BSGL | Success | 0.120972 | 0.284452 |
| GSVC | Success | 0.123608 | 0.287859 |
| GGP-GAM | Success | 0.114941 | 0.277929 |
| MGWR | Success | 0.445861 | 0.539048 |

These are reference values for the prepared simulation only. Results can
vary with software and platform. Both options use the same split and seeds.
For the guided route, Steps 1–3 load the data, fit `fit_bsgl()` and predict
with `pred_bsgl()`. Steps 4–5 use `betas_bsgl()` to explain the predictions.
Steps 6–7 fit the other three methods and compute the comparison on the
same 200 test sites. The held-out responses are used only for evaluation.

### Using a local copy

The launchers check the GitHub revision and can reinstall the package even
when run from a clone. A local `R CMD INSTALL` has no GitHub revision stamp.
To use a local copy without the launchers, first install all required
packages in `DESCRIPTION`. From the repository root in a terminal run

```sh
R CMD INSTALL .
```

With knitr, rmarkdown and Pandoc installed, you can open
`vignettes/simulation_demo.Rmd` in RStudio and run the chunks in order.
To run the same analysis as an R script using the installed package and
its bundled data, start a new R session in the repository root and run

```r
source("scripts/tutorials/BSGL_reviewer.R")
print(scores)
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

The two CSVs above include a `Message` column for diagnostics. The Option B
table has the four columns shown in the simulation reference table.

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

Core functions include `fit_bsgl()`, `pred_bsgl()`, `fit_gs()`, `pred_gs()`, `fit_gam()`, `pred_gam()`, `fit_mgwr()`, and `pred_mgwr()`. BSGL declares R >= 4.1.0. Current dependencies in `DESCRIPTION` can require newer R versions.

## Resources

For a fresh installation and both default demos, allow roughly 2 GB of free
disk space and at least 2 GB of RAM. The prepared real-data file is about
40 MB; installation of R packages is the larger download. Runtime varies by
platform and whether prebuilt package binaries are available. More memory may
be needed when `GWmodel` must be compiled from source.

The `vignettes/` folder contains the simulation tutorial and an optional
MODIS application.

**Troubleshooting**

- Prefer prebuilt binaries matching your R version and platform where
  available. When installing from source, R dependencies such as `sf`,
  `units`, `terra` and `GWmodel` may need compilers and development files
  for GDAL, GEOS, PROJ and UDUNITS2. Check the first installation error.
  The optional HTML toolchain can also need libuv when building `fs`.
- On Windows, keep application protection enabled. If a policy blocks a
  package, ask your IT team for an approved R distribution and binaries.
- If installation or a download fails, retain the first error, check
  connectivity and permissions, restart R and retry. When GitHub downloads
  are restricted, use the local-copy instructions with an approved copy.
- For a missing function, provide the command, first error and output of
  `sessionInfo()`, `find.package("BSGL")` and `getNamespaceExports("BSGL")`
  if the package is installed. Use the fresh CSV produced by a completed run.

## Citation

Q. Zhan, C.-H. Yu, Y. Chen, Z. Dong, and R. Guhaniyogi, *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.
