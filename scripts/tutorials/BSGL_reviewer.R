# Generated from vignettes/simulation_demo.Rmd. Edit that source only.
# Start with the one-time setup in the README. Run top to bottom.
# The final comparison is in scores. Individual predictions are in means.
## ----data---------------------------------------------------------------------
# Step 1. Restart here when changing data. Clear previous tutorial results.
fit <- pred <- gs_mean <- gam_mean <- mgwr_mean <- scores <- NULL
if (!requireNamespace("BSGL", quietly = TRUE)) {
  stop("Restart R, run BSGL_setup.R from the README, then run Step 1.")
}
library(BSGL)

demo_dir <- system.file("extdata", "simulation_demo", "n1000_p5",
                        package = "BSGL", mustWork = TRUE)
demo <- new.env(parent = emptyenv())
load(file.path(demo_dir, "train_data.RData"), envir = demo)
load(file.path(demo_dir, "test_data.RData"), envir = demo)
train <- demo$train_data
test  <- demo$test_data

dimensions <- rbind(training = dim(train$X), test = dim(test$X))
colnames(dimensions) <- c("sites", "predictors")
print(dimensions)
example_rows <- cbind(train$y, train$coords, train$X)[1:3, ]
colnames(example_rows) <- c("y", "u", "v", paste0("X", 1:5))
print(round(example_rows, 3))


## ----check-inputs-------------------------------------------------------------
check_functions <- function(required) {
  available <- function(nm) {
    tryCatch(is.function(getExportedValue("BSGL", nm)),
             error = function(e) FALSE)
  }
  missing <- required[!vapply(required, available, logical(1))]
  if (length(missing)) {
    stop("Unavailable BSGL functions: ", paste(missing, collapse = ", "),
         ". Restart R, run the README setup and repeat Step 1.")
  }
}
check_functions(c("fit_bsgl", "pred_bsgl", "betas_bsgl", "make_basis"))
check_split <- function(d, n) {
  stopifnot(is.numeric(d$y), length(d$y) == n,
            is.numeric(d$X), identical(dim(d$X), c(n, 5L)),
            is.numeric(d$coords), identical(dim(d$coords), c(n, 2L)),
            all(is.finite(c(d$y, d$X, d$coords))))
}
check_split(train, 1000L)
check_split(test, 200L)


## ----fit----------------------------------------------------------------------
# Step 2. Only training data enter the fit.
fit <- pred <- gs_mean <- gam_mean <- mgwr_mean <- scores <- NULL
set.seed(123)
fit <- BSGL::fit_bsgl(
  y = train$y, X = train$X, coords = train$coords,
  L = 25, niter = 1000, nburn = 100,
  a_lam = 15, b_lam = 1, verbose = FALSE
)
seed_for_prediction <- get(".Random.seed", envir = .GlobalEnv)
print(dim(fit$beta))
stopifnot(inherits(fit, "bsgl_fit"),
          identical(dim(fit$beta), c(25L, 5L, 900L)),
          all(is.finite(fit$beta)), all(is.finite(fit$s2)), all(fit$s2 > 0))


## ----predict------------------------------------------------------------------
# Step 3. Restore the same random draws for the predictive intervals.
if (is.null(get0("fit"))) stop("Run Steps 1 and 2 first.")
pred <- gs_mean <- gam_mean <- mgwr_mean <- scores <- NULL
assign(".Random.seed", seed_for_prediction, envir = .GlobalEnv)
pred <- BSGL::pred_bsgl(
  fit = fit, X_new = test$X, coords_new = test$coords
)
seed_for_gs <- get(".Random.seed", envir = .GlobalEnv)


## ----read-predictions---------------------------------------------------------
fields <- c("mean", "lower", "upper", "latent_lower", "latent_upper")
stopifnot(all(vapply(pred[fields], function(x) {
  is.numeric(x) && length(x) == nrow(test$X) && all(is.finite(x))
}, logical(1))), all(pred$latent_lower <= pred$latent_upper))

predictions <- data.frame(
  site = seq_len(nrow(test$X)), observed = test$y,
  predicted = pred$mean, lower = pred$lower, upper = pred$upper
)
stopifnot(nrow(predictions) == 200L, all(is.finite(as.matrix(predictions))),
          all(pred$lower <= pred$upper))
print(round(head(predictions, 4), 3), row.names = FALSE)


## ----explain------------------------------------------------------------------
# Step 4. Each row of beta_site corresponds to one test site.
beta_site <- BSGL::betas_bsgl(fit, coords_or_grid = test$coords)
print(dim(beta_site))

parts <- data.frame(
  predictor = paste0("X", seq_len(ncol(test$X))),
  value = test$X[1, ], coefficient = beta_site[1, ],
  contribution = test$X[1, ] * beta_site[1, ]
)
print(parts, digits = 4, row.names = FALSE)
print(round(c(sum_of_contributions = sum(parts$contribution),
        predicted_mean = pred$mean[1]), 4))

# The same identity holds at every test site.
stopifnot(isTRUE(all.equal(as.numeric(rowSums(test$X * beta_site)),
                           as.numeric(pred$mean), tolerance = 1e-8)))


## ----plot-predictions, fig.height=3.4, fig.alt="Test response versus prediction with a reference line, and predictive intervals for the first twelve sites."----
local({
  old <- par(mfrow = c(1, 2), cex.main = 1, mar = c(3.5, 3.7, 2, 0.8), mgp = c(2, .6, 0))
  on.exit(par(old))
  lim <- range(test$y, pred$mean)
  plot(pred$mean, test$y, xlim = lim, ylim = lim, pch = 16, cex = .65,
       col = "#176B87AA", xlab = "Predicted mean", ylab = "Observed response",
       main = "All 200 sites", las = 1)
  abline(0, 1, col = "#283642", lty = 2)
  i <- 1:12
  left <- pred$lower[i] - pred$mean[i]
  right <- pred$upper[i] - pred$mean[i]
  delta <- test$y[i] - pred$mean[i]
  plot(delta, i, xlim = range(left, right, delta), ylim = c(12.5, 0.5),
       xlab = "Response minus predicted mean", ylab = "Site", las = 1,
       main = "95% predictive intervals", type = "n", yaxt = "n")
  axis(2, i, las = 1, cex.axis = .8)
  abline(v = 0, col = "gray65", lty = 2)
  segments(left, i, right, i, col = "#176B87", lwd = 2)
  points(delta, i, col = "#B6491B", pch = 16)
})


## ----coefficients-------------------------------------------------------------
# Step 5. No predictor matrix or second fit is needed for a coefficient map.
check_functions("calc_true_beta")
u <- seq(min(train$coords[, 1]), max(train$coords[, 1]), length.out = 60)
v <- seq(min(train$coords[, 2]), max(train$coords[, 2]), length.out = 60)
xy <- as.matrix(expand.grid(u = u, v = v))
estimate <- BSGL::betas_bsgl(fit, coords_or_grid = xy)
truth <- BSGL::calc_true_beta(xy, ncol(train$X))
stopifnot(identical(dim(estimate), dim(truth)), all(is.finite(estimate)))

# Inspect the range of the estimated coefficients on the grid.
ranges <- rbind(X1 = range(estimate[, 1]), X5 = range(estimate[, 5]))
colnames(ranges) <- c("minimum", "maximum")
print(round(ranges, 3))


## ----map, fig.height=3.15, fig.alt="True and fitted X1 surfaces and the fitted X5 surface on a common color scale."----
local({
  old <- par(no.readonly = TRUE)
  on.exit(par(old))
  layout(matrix(c(1, 2, 3, 4, 4, 4), 2, byrow = TRUE), heights = c(5, 1))
  par(mar = c(1.5, 1.8, 2, 0.5), mgp = c(1, .3, 0), tcl = -.2,
      cex.axis = .8, cex.main = 1, las = 1)
  palette <- colorRampPalette(c("#21628E", "#FAF9F4", "#B3431F"))(101)
  limit <- ceiling(max(abs(c(truth[, 1], estimate[, c(1, 5)]))))
  surface <- function(z, title) {
    image(u, v, matrix(z, nrow = length(u)), col = palette,
          zlim = c(-limit, limit), asp = 1, axes = FALSE,
          xlab = "", ylab = "", main = title, useRaster = TRUE)
    axis(1, at = c(0, .5, 1))
    axis(2, at = c(0, .5, 1))
    box(col = "#8A9DA5")
  }
  surface(truth[, 1], "True X1")
  surface(estimate[, 1], "Estimated X1")
  surface(estimate[, 5], "Estimated X5")
  par(mar = c(1.8, 8, .2, 8))
  key <- seq(-limit, limit, length.out = length(palette) + 1)
  image(key, c(0, 1), matrix(seq_along(palette), ncol = 1),
        col = palette, axes = FALSE, xlab = "", ylab = "")
  axis(1, at = seq(-limit, limit, length.out = 5))
})


## ----check-comparators--------------------------------------------------------
if (is.null(get0("pred"))) stop("Run Steps 1 to 3 before comparing methods.")
check_functions(c("fit_gs", "pred_gs", "fit_gam", "pred_gam",
                  "fit_mgwr", "pred_mgwr"))


## ----gsvc---------------------------------------------------------------------
gs_mean <- scores <- NULL
assign(".Random.seed", seed_for_gs, envir = .GlobalEnv)
gs_fit <- BSGL::fit_gs(
  y = train$y, X = train$X, coords = train$coords,
  L = 25, niter = 1000, nburn = 100, verbose = FALSE
)
gs_mean <- BSGL::pred_gs(gs_fit, X_new = test$X,
                         coords_new = test$coords)$mean


## ----gam----------------------------------------------------------------------
gam_mean <- scores <- NULL
gam_fit <- BSGL::fit_gam(X = train$X, y = train$y, coords = train$coords)
gam_mean <- BSGL::pred_gam(gam_fit, X_new = test$X,
                           coords_new = test$coords)


## ----mgwr---------------------------------------------------------------------
mgwr_mean <- scores <- NULL
terms_mgwr <- ncol(train$X) + 1L
mgwr_log <- capture.output({
  mgwr_fit <- BSGL::fit_mgwr(
    X = train$X, y = train$y, coords = train$coords,
    bws0 = rep(nrow(train$X) - 1L, terms_mgwr),
    bw.seled = rep(TRUE, terms_mgwr), hatmatrix = FALSE
  )
})
mgwr_mean <- BSGL::pred_mgwr(mgwr_fit, X_new = test$X,
                             coords_new = test$coords)


## ----scores-------------------------------------------------------------------
scores <- NULL
means <- list(BSGL = pred$mean, GSVC = gs_mean,
              `GGP-GAM` = gam_mean, MGWR = mgwr_mean)
valid <- function(x) is.numeric(x) && length(x) == length(test$y) &&
  all(is.finite(x))
bad <- names(means)[!vapply(means, valid, logical(1))]
if (length(bad)) {
  stop("Missing or invalid predictions for ", paste(bad, collapse = ", "),
       ". Rerun the corresponding fit and prediction before Step 7.")
}
errors <- vapply(means, function(x) test$y - as.numeric(x),
                 numeric(length(test$y)))
scores <- data.frame(
  Method = names(means), Status = "Success",
  Test_MSE = round(colMeans(errors^2), 6),
  Test_MAE = round(colMeans(abs(errors)), 6),
  row.names = NULL
)
stopifnot(all(is.finite(scores$Test_MSE)), all(is.finite(scores$Test_MAE)))
print(scores, row.names = FALSE, digits = 6)
