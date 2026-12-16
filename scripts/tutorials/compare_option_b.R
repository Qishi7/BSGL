# Maintainer test. From a clean folder containing fresh Option A outputs run
# Rscript --vanilla /path/to/BSGL/scripts/tutorials/compare_option_b.R /path/to/BSGL
# Use the default options and DEMO_SAVE_PREDICTIONS=true when producing A.
# To test the generated script instead of the Rmd, append the argument script.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% 1:2)
root <- normalizePath(args[1], mustWork = TRUE)
mode <- if (length(args) == 1L) "vignette" else match.arg(args[2], c("vignette", "script"))
reference <- read.csv("results/demo_predictions.csv", check.names = FALSE)
target <- read.csv("results/demo_method_comparison.csv")
expected <- c("BSGL", "GSVC", "GGP-GAM", "MGWR")
stopifnot(nrow(reference) == 200L, identical(reference$Site, 1:200),
          all(target$Status == "Success"), identical(target$Method, expected))
sandbox <- tempfile("BSGL-demo-")
dir.create(sandbox)
setwd(sandbox)
if (mode == "vignette") {
  path <- file.path(root, "vignettes", "simulation_demo.Rmd")
  stopifnot(file.copy(path, "."))
  rmarkdown::render(basename(path), envir = .GlobalEnv, quiet = TRUE)
} else {
  source(file.path(root, "scripts", "tutorials", "BSGL_reviewer.R"))
}
stopifnot(identical(names(means), expected), identical(scores$Method, expected),
          max(abs(reference$Observed - test$y)) < 1e-8,
          all(scores$Status == "Success"),
          all(scores$Test_MSE == round(target$Test_MSE, 6)),
          all(scores$Test_MAE == round(target$Test_MAE, 6)))
diffs <- vapply(expected, function(m) {
  stopifnot(length(means[[m]]) == 200L, is.numeric(reference[[m]]))
  max(abs(as.numeric(means[[m]]) - reference[[m]]))
}, numeric(1))
stopifnot(all(diffs < 1e-8))
one <- BSGL::pred_bsgl(fit, test$X[1, , drop = FALSE],
                       test$coords[1, , drop = FALSE], return_samples = TRUE)
stopifnot(abs(one$mean - pred$mean[1]) < 1e-8,
          identical(dim(one$mu_samples), c(1L, 900L)))
cat("Maximum absolute prediction differences\n")
print(diffs)
cat("Passed", mode, "for 800 predictions, eight scores and one new site.\n")
