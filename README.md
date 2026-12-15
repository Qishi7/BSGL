# BSGL: Bayesian Spatial Group Lasso

<p align="center">
  <img src="man/figures/logo.png" alt="BSGL hex logo" width="180">
</p>

R code and prepared examples for *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.

## Run the demos

In a new R session, run either or both commands (no repository clone needed):

```r
source("https://raw.githubusercontent.com/Qishi7/BSGL/main/run_demo.R")
source("https://raw.githubusercontent.com/Qishi7/BSGL/main/run_real_demo.R")
```

The scripts install BSGL and required R packages if needed, refit the models, and write test-set prediction comparisons in the current working directory:

| Example | Methods run by default | Output |
| --- | --- | --- |
| Simulation, `n = 1000`, `m = 5` | BSGL, GSVC, GGP-GAM, MGWR | `results/demo_method_comparison.csv` |
| MODIS EVI, 200-observation local sample | BSGL, GSVC, GGP-GAM, MGWR | `results/real_demo_method_comparison.csv` |

Each CSV reports `Method`, `Status`, `Test_MSE`, `Test_MAE`, and `Message`. The real-data demo runs all four methods by default. MGWR can take substantially longer with larger samples; set `REAL_DEMO_SAMPLE_SIZE=1000` to use a larger real-data sample, or `REAL_DEMO_RUN_MGWR=false` to skip its local fit.

From a cloned repository, the same workflows can be run with `Rscript run_demo.R` and `Rscript run_real_demo.R`. To install and load the package directly from the repository root, use `R CMD INSTALL .` and then `library(BSGL)` in R.

## Results and documentation

The demos refit models locally; the manuscript-reference results are retained under `results/`. The simulation 10-replicate tables are:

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

The `vignettes/` folder includes ready-to-view PDFs. To run a vignette's code,
clone the repository and open its `.Rmd` file.

## Citation

Q. Zhan, C.-H. Yu, Y. Chen, Z. Dong, and R. Guhaniyogi, *Mapping Drivers of Greenness: Spatial Variable Selection for MODIS Vegetation Indices*.
