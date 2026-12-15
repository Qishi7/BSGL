# BSGL guided simulation. Run BSGL_setup.R only if BSGL is unavailable.
# Start a fresh R session. Source this file or run whole sections in order.
# The two graphics sections are optional. Each comparison may be retried.
# Repeating Step 1 clears all fits. Results live in bs_demo$scores.
# In a noninteractive Rscript run, figures go to a new PDF in this directory.

# Step 1. A new run starts with no saved fits. ----
bs_demo <- NULL
bs_demo <- local({
  if (getRversion() < "4.1.0") stop("Use R 4.1 or later.")
  tryCatch(loadNamespace("BSGL"), error = function(e) {
    stop("Step 1 could not load BSGL. ", conditionMessage(e),
         "\nRestart R, run the installation block, then repeat Step 1.", call. = FALSE)
  })
  needed <- c("fit_bsgl", "pred_bsgl", "fit_gs", "pred_gs",
              "fit_gam", "pred_gam", "fit_mgwr", "pred_mgwr",
              "betas_bsgl", "calc_true_beta", "make_basis")
  has_function <- function(nm) {
    tryCatch(is.function(getExportedValue("BSGL", nm)), error = function(e) FALSE)
  }
  missing <- needed[!vapply(needed, has_function, logical(1))]
  if (length(missing)) {
    stop("Unavailable BSGL functions: ", paste(missing, collapse = ", "),
         ". Restart R, run the installation block and repeat Step 1.")
  }

  # Read each file in an isolated environment and check its contents.
  read_split <- function(name, n) {
    file <- system.file("extdata", "simulation_demo", "n1000_p5",
                        paste0(name, ".RData"), package = "BSGL")
    if (!nzchar(file)) stop("Missing ", name, ".RData. Reinstall BSGL and repeat Step 1.")
    box <- new.env(parent = emptyenv())
    load(file, envir = box)
    x <- box[[name]]
    if (!is.list(x) || !is.numeric(x$y) || length(x$y) != n ||
        !is.numeric(x$X) || !identical(dim(x$X), c(n, 5L)) ||
        !is.numeric(x$coords) || !identical(dim(x$coords), c(n, 2L)) ||
        !all(is.finite(c(x$X, x$coords, x$y)))) {
      stop("Unexpected contents in ", name, ".RData. Reinstall BSGL and repeat Step 1.")
    }
    x
  }
  d <- new.env(parent = emptyenv())
  d$train <- read_split("train_data", 1000L)
  d$test <- read_split("test_data", 200L)
  d$pkg <- utils::packageDescription("BSGL")

  # Record errors for one alternative without losing the other fits.
  d$compare <- function(method, fit_and_predict) {
    d$scores <- NULL
    d$results[[method]] <- NULL
    message("Fitting ", method, " ...")
    d$results[[method]] <- tryCatch({
      ans <- fit_and_predict(d$train, d$test)
      if (!is.numeric(ans$mean) || length(ans$mean) != length(d$test$y) ||
          !all(is.finite(ans$mean))) stop("Expected one finite prediction per test site.")
      message(method, " completed.")
      ans
    }, error = function(e) {
      message(method, " failed. ", conditionMessage(e),
              "\nRerun this method after correcting the error, then run Step 7.")
      list(error = conditionMessage(e))
    })
    invisible(NULL)
  }
  d
})
if (!identical(bs_demo$pkg$RemoteSha, "dc1ffe299f03fb95eaa17f3a37609d1db602d318")) {
  stop("BSGL revision differs or is unknown. Restart R, run BSGL_setup.R, then repeat Step 1.")
}
cat("Ready | BSGL", bs_demo$pkg$Version, "| 11 functions |",
    nrow(bs_demo$train$X), "training sites |", nrow(bs_demo$test$X), "test sites\n")

# Step 2. Reset downstream results before attempting a new fit. ----
if (is.null(get0("bs_demo")$train)) stop("Run Step 1 first.")
bs_demo$fit <- bs_demo$pr <- bs_demo$results <- bs_demo$scores <- NULL
tr <- bs_demo$train
set.seed(123)
bs_demo$fit <- BSGL::fit_bsgl(
  y = tr$y, X = tr$X, coords = tr$coords,
  L = 25, niter = 1000, nburn = 100,
  a_lam = 15, b_lam = 1, verbose = FALSE
)
bs_demo$prediction_seed <- get(".Random.seed", envir = .GlobalEnv)
if (!identical(dim(bs_demo$fit$beta), c(25L, 5L, 900L)) ||
    !all(is.finite(bs_demo$fit$beta))) {
  bs_demo$fit <- NULL
  stop("Unexpected BSGL draws. Check the Step 2 settings and rerun that chunk.")
}
print(dim(bs_demo$fit$beta))

# Step 3. Resume the random stream at the end of Step 2. ----
if (is.null(get0("bs_demo")$fit)) stop("Run Step 2 first. Start at Step 1 in a new session.")
bs_demo$pr <- bs_demo$scores <- NULL
te <- bs_demo$test
assign(".Random.seed", bs_demo$prediction_seed, envir = .GlobalEnv)
pr <- BSGL::pred_bsgl(bs_demo$fit, X_new = te$X, coords_new = te$coords)
bs_demo$gsvc_seed <- get(".Random.seed", envir = .GlobalEnv)

fields <- c("mean", "lower", "upper", "latent_lower", "latent_upper")
if (!all(vapply(pr[fields], function(x) {
  is.numeric(x) && length(x) == length(te$y) && all(is.finite(x))
}, logical(1))) || any(pr$lower > pr$upper) || any(pr$latent_lower > pr$latent_upper)) {
  stop("Invalid prediction length, values or interval limits. Check Steps 2 and 3.")
}
bs_demo$pr <- pr
predictions <- data.frame(
  Site = seq_along(te$y), Observed = te$y, Predicted = pr$mean,
  Lower = pr$lower, Upper = pr$upper
)
print(round(head(predictions, 6), 3), row.names = FALSE)

if (!interactive()) {
  plot_file <- tempfile("BSGL_figures_", tmpdir = getwd(), fileext = ".pdf")
  grDevices::pdf(plot_file, width = 8, height = 4.2)
  message("Figures: ", plot_file)
}
# Step 4. Use the checked predictions from Step 3. ----
if (is.null(get0("bs_demo")$pr)) stop("Run Step 3 before plotting predictions.")
pr <- bs_demo$pr
te <- bs_demo$test
inside <- te$y >= pr$lower & te$y <= pr$upper
local({
  original <- par(no.readonly = TRUE)
  on.exit(par(original))
  par(mfrow = c(1, 2), mar = c(4.1, 4.1, 2, 0.8),
            mgp = c(2.4, 0.7, 0), las = 1, bty = "l", cex = 0.93)
  lim <- range(te$y, pr$mean)
  plot(pr$mean, te$y, xlim = lim, ylim = lim, asp = 1,
       pch = 16, col = "#126961A0", xlab = "Predicted mean",
       ylab = "Observed response", main = "All 200 sites")
  abline(a = 0, b = 1, col = "#293F52", lty = 2)

  i <- 1:15
  err <- te$y - pr$mean
  lo <- pr$lower - pr$mean
  hi <- pr$upper - pr$mean
  plot(err[i], i, type = "n", xlim = range(lo[i], hi[i], err[i]),
       ylim = c(15.5, 0.5), xlab = "Response minus predicted mean",
       ylab = "Test site", main = "95% predictive intervals", yaxt = "n")
  axis(2, at = i, cex.axis = 0.8)
  abline(v = 0, col = "#293F52", lty = 2)
  segments(lo[i], i, hi[i], i, col = "#88ADB7", lwd = 2.5)
  points(err[i], i, pch = 16, col = ifelse(inside[i], "#126961", "#B64416"))
})
cat(sum(inside), "of", length(inside), "test responses inside their intervals.\n")

# Step 5. Rebuild the grid locally so rerunning this step is safe. ----
if (is.null(get0("bs_demo")$fit)) stop("Run Step 2 before mapping the coefficients.")
tr <- bs_demo$train
u <- seq(min(tr$coords[, 1]), max(tr$coords[, 1]), length.out = 75)
v <- seq(min(tr$coords[, 2]), max(tr$coords[, 2]), length.out = 75)
xy <- as.matrix(expand.grid(u = u, v = v))
estimate <- BSGL::betas_bsgl(bs_demo$fit, xy)
truth <- BSGL::calc_true_beta(xy, ncol(tr$X))
if (!identical(dim(estimate), dim(truth)) || !all(is.finite(estimate))) {
  stop("Invalid coefficient grid. Check the Step 2 fit and repeat Step 5.")
}
local({
  original <- par(no.readonly = TRUE)
  on.exit(par(original))
  layout(matrix(c(1, 2, 3, 4, 4, 4), nrow = 2, byrow = TRUE),
         heights = c(5, 1))
  par(mar = c(1.8, 2, 2.1, 0.5), mgp = c(1.2, 0.3, 0), tcl = -0.2,
      cex.axis = 0.8, cex.main = 0.98, las = 1)
  pal <- colorRampPalette(c("#21628E", "#F5F5EF", "#B3431F"))(101)
  bound <- ceiling(max(abs(c(truth[, 1], estimate[, c(1, 5)]))))
  draw_map <- function(z, title) {
    image(u, v, matrix(z, nrow = length(u)), col = pal,
          zlim = c(-bound, bound), asp = 1, axes = FALSE,
          xlab = "", ylab = "", main = title, useRaster = TRUE)
    axis(1, at = c(0, 0.5, 1))
    axis(2, at = c(0, 0.5, 1))
    box(col = "#87979D")
  }
  draw_map(truth[, 1], "True X1")
  draw_map(estimate[, 1], "BSGL for X1")
  draw_map(estimate[, 5], "BSGL for X5")
  par(mar = c(1.8, 9, 0.2, 9))
  key <- seq(-bound, bound, length.out = length(pal) + 1)
  image(key, c(0, 1), matrix(seq_along(pal), ncol = 1),
        col = pal, axes = FALSE, xlab = "", ylab = "")
  axis(1, at = c(-bound, -bound / 2, 0, bound / 2, bound))
})
j <- c(1, 5)
ranges <- data.frame(
  Predictor = paste0("X", j),
  Minimum = round(apply(estimate[, j], 2, min), 3),
  Maximum = round(apply(estimate[, j], 2, max), 3),
  Grid_MAE = round(colMeans(abs(estimate[, j] - truth[, j])), 3)
)
print(ranges, row.names = FALSE)
if (!interactive() && exists("plot_file")) invisible(grDevices::dev.off())

# Step 6A. Gaussian-prior spatially varying coefficients ----
if (is.null(get0("bs_demo")$pr)) stop("Run Steps 1 to 3 first.")
bs_demo$compare("GSVC", function(tr, te) {
  assign(".Random.seed", bs_demo$gsvc_seed, envir = .GlobalEnv)
  gs <- BSGL::fit_gs(y = tr$y, X = tr$X, coords = tr$coords,
                     L = 25, niter = 1000, nburn = 100, verbose = FALSE)
  pred <- BSGL::pred_gs(gs, X_new = te$X, coords_new = te$coords)
  list(fit = gs, mean = pred$mean)
})

# Step 6B. Gaussian process smooths ----
if (is.null(get0("bs_demo")$pr)) stop("Run Steps 1 to 3 first.")
bs_demo$compare("GGP-GAM", function(tr, te) {
  gam <- BSGL::fit_gam(X = tr$X, y = tr$y, coords = tr$coords)
  pred <- BSGL::pred_gam(gam, X_new = te$X, coords_new = te$coords)
  list(fit = gam, mean = pred)
})

# Step 6C. Multiscale geographically weighted regression ----
if (is.null(get0("bs_demo")$pr)) stop("Run Steps 1 to 3 first.")
bs_demo$compare("MGWR", function(tr, te) {
  p <- ncol(tr$X) + 1L
  progress <- utils::capture.output({
    mgwr <- BSGL::fit_mgwr(
      X = tr$X, y = tr$y, coords = tr$coords,
      bws0 = rep(max(length(tr$y) - 1L, 2L), p),
      bw.seled = rep(TRUE, p), hatmatrix = FALSE
    )
  })
  pred <- BSGL::pred_mgwr(mgwr, X_new = te$X, coords_new = te$coords)
  list(fit = mgwr, mean = pred, progress = progress)
})

# Step 7. Never substitute a stored score for an unfinished fit. ----
if (is.null(get0("bs_demo")$pr)) stop("Run Steps 1 to 3 before Step 7.")
bs_demo$scores <- NULL
methods <- c("BSGL", "GSVC", "GGP-GAM", "MGWR")
out <- data.frame(Method = methods, Status = "Not run", Test_MSE = NA_real_,
                  Test_MAE = NA_real_, Message = c("", "Run 6A", "Run 6B", "Run 6C"))
for (i in seq_along(methods)) {
  result <- if (i == 1L) bs_demo$pr else bs_demo$results[[methods[i]]]
  if (is.null(result)) next
  if (!is.null(result$error)) {
    out$Status[i] <- "Failed"
    out$Message[i] <- result$error
    next
  }
  y <- bs_demo$test$y
  if (!is.numeric(result$mean) || length(result$mean) != length(y) ||
      !all(is.finite(result$mean))) stop("Invalid predictions for ", methods[i])
  e <- as.numeric(result$mean) - as.numeric(y)
  out$Test_MSE[i] <- round(mean(e^2), 6)
  out$Test_MAE[i] <- round(mean(abs(e)), 6)
  out$Status[i] <- "Success"
  out$Message[i] <- ""
}
bs_demo$scores <- out
if (all(out$Status == "Success")) {
  print(out[1:4], row.names = FALSE)
  cat("Complete | All four methods predicted the same 200 responses.\n")
} else {
  print(out, row.names = FALSE)
  bad <- out$Status != "Success"
  note <- paste("Incomplete comparison.", paste(out$Method[bad], out$Message[bad],
                collapse = " / "), "Repeat the affected chunk, then Step 7.")
  if (isTRUE(getOption("knitr.in.progress"))) stop(note, call. = FALSE)
  message(note)
}
if (!interactive() && any(out$Status != "Success")) stop("Incomplete comparison.")

# Session information ----
cat(R.version.string, "\n")
if (!is.null(get0("bs_demo")$pkg)) {
  cat("BSGL", bs_demo$pkg$Version, "\n")
  if (!is.null(bs_demo$pkg$RemoteSha)) cat("Commit", bs_demo$pkg$RemoteSha, "\n")
}
sessionInfo()
