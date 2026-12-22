# run_demo.R
# Standalone reviewer-facing example for the BSGL paper.
#
# This script does NOT require the BSGL GitHub repository to be cloned locally.
# It:
#   1. installs the BSGL package directly from GitHub if needed,
#   2. installs the package's required R dependencies automatically,
#   3. loads the prepared simulation demo data,
#   4. fits BSGL, GSVC, GGP-GAM, and MGWR,
#   5. writes a common test-set comparison table.
#
# Preferred long-term package layout:
#   inst/extdata/simulation_demo/n1000_p5/
# containing train_data.RData and test_data.RData.
#
# Until those files are installed with the package, this script falls back to
# downloading ONLY the two required demo-data files from the GitHub repository.

cat("===============================================\n")
cat("BSGL Package Example\n")
cat("===============================================\n\n")

expected_sha <- "2fac50395920b6682e992c29acc7940dd6f12b35"
methods <- c("BSGL", "GSVC", "GGP-GAM", "MGWR")
out_dir <- "results"
out_file <- file.path(out_dir, "demo_method_comparison.csv")
pred_file <- file.path(out_dir, "demo_predictions.csv")
if (!dir.exists(out_dir) && !dir.create(out_dir, recursive = TRUE)) {
    stop("Cannot create output directory: ", normalizePath(getwd()))
}
if (file.access(out_dir, 2L) != 0L) {
    stop("Output directory is not writable: ", normalizePath(out_dir))
}
for (path in c(out_file, pred_file)) {
    if (file.exists(path) && !file.remove(path)) {
        stop("Cannot replace previous demo output: ", path)
    }
}

# -------------------------------------------------------------------------
# 1. Install/load BSGL and required dependencies
# -------------------------------------------------------------------------
cat("1. PACKAGE: Installing/loading BSGL\n")
cat("   -------------------------------\n")

repos <- getOption("repos")
cran_repo <- unname(repos["CRAN"])
if (length(cran_repo) != 1L || is.na(cran_repo) ||
    !nzchar(cran_repo) || identical(cran_repo, "@CRAN@")) {
    repos["CRAN"] <- "https://cloud.r-project.org"
    options(repos = repos)
}
cat("   CRAN repository:", getOption("repos")[["CRAN"]], "\n")
options(timeout = max(getOption("timeout"), 600))

user_lib <- Sys.getenv("R_LIBS_USER", unset = "")
if (nzchar(user_lib)) {
    user_lib <- strsplit(user_lib, .Platform$path.sep, fixed = TRUE)[[1L]][1L]
} else {
    user_lib <- file.path(path.expand("~"), "R", "BSGL-library")
}
user_lib <- path.expand(user_lib)
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(user_lib) || file.access(user_lib, 2L) != 0L) {
    stop("No writable R package library at: ", user_lib)
}
.libPaths(c(user_lib, .libPaths()))

# Install 'remotes' only if it is not already available.
if (!requireNamespace("remotes", quietly = TRUE)) {
    cat("   Installing installer package: remotes\n")
    install.packages("remotes", lib = user_lib)
    if (!requireNamespace("remotes", quietly = TRUE))
        stop("Cannot install remotes. Check the first installation error above.")
}

# By default, install BSGL only when it is not already available.
# Set BSGL_DEMO_INSTALL=true to force a fresh GitHub installation.
force_install <- tolower(
    Sys.getenv("BSGL_DEMO_INSTALL", unset = "false")
) %in% c("1", "true", "yes")

# Treat a missing or broken local installation as unavailable rather than
# allowing namespace-load errors to abort the bootstrap before reinstalling.
bsgl_available <- function() {
    tryCatch(
        {
            installed_sha <- tryCatch(
                suppressWarnings(utils::packageDescription("BSGL")$RemoteSha),
                error = function(e) NULL
            )
            if (!identical(installed_sha, expected_sha)) return(FALSE)
            if (!requireNamespace("BSGL", quietly = TRUE)) return(FALSE)
            needed <- c("fit_bsgl", "pred_bsgl", "fit_gs", "pred_gs",
                        "fit_gam", "pred_gam", "fit_mgwr", "pred_mgwr",
                        "betas_bsgl", "calc_true_beta", "make_basis")
            missing <- setdiff(needed, getNamespaceExports("BSGL"))
            if (length(missing)) {
                cat("   Installed BSGL is missing demo functions: ",
                    paste(missing, collapse = ", "), "\n", sep = "")
            }
            sha <- utils::packageDescription("BSGL")$RemoteSha
            if (!identical(sha, expected_sha)) {
                cat("   Installed BSGL revision differs from the tutorial revision.\n")
            }
            !length(missing) && identical(sha, expected_sha)
        },
        error = function(e) {
            cat(
                "   Existing BSGL installation is not usable: ",
                conditionMessage(e), "\n",
                sep = ""
            )
            FALSE
        }
    )
}

if ("BSGL" %in% loadedNamespaces() && !bsgl_available()) {
    stop("A different BSGL revision is loaded. Restart R and rerun this script.")
}

if (force_install && "BSGL" %in% loadedNamespaces()) {
    stop("Restart R before forcing a BSGL reinstall.")
}
if (force_install || !bsgl_available()) {
    cat("   Installing BSGL directly from GitHub...\n")
    cat("   Repository: Qishi7/BSGL\n")

    # We are already in the branch where BSGL is unavailable or the user
    # explicitly requested reinstallation, so force a real GitHub install.
    remotes::install_github(
        "Qishi7/BSGL",
        ref = expected_sha,
        dependencies = NA,
        upgrade = "never",
        build_vignettes = FALSE,
        lib = user_lib,
        force = TRUE
    )
}

if (!bsgl_available()) {
    stop(
        "BSGL could not be installed or loaded from GitHub. ",
        "Check the installation messages above and .libPaths()."
    )
}

suppressPackageStartupMessages(library(BSGL))
bsgl_version <- tryCatch(
    as.character(utils::packageVersion("BSGL")),
    error = function(e) "unknown"
)
cat("   Loaded package: BSGL", bsgl_version, "\n")
cat("   Package revision:", utils::packageDescription("BSGL")$RemoteSha, "\n")

predictions <- new.env(parent = emptyenv())

metric_row <- function(method, observed, predicted) {
    if (!is.numeric(predicted)) {
        stop("Predictions are not numeric.")
    }
    if (length(predicted) != length(observed)) {
        stop(
            "Prediction length (", length(predicted),
            ") does not match observed length (", length(observed), ")."
        )
    }
    if (any(!is.finite(predicted))) {
        stop("Predictions contain NA, NaN, or infinite values.")
    }
    
    data.frame(
        Method = method,
        Status = "Success",
        Test_MSE = mean((observed - predicted)^2),
        Test_MAE = mean(abs(observed - predicted)),
        Message = "",
        row.names = NULL,
        stringsAsFactors = FALSE
    )
}

status_row <- function(method, status, message = "") {
    data.frame(
        Method = method,
        Status = status,
        Test_MSE = NA_real_,
        Test_MAE = NA_real_,
        Message = as.character(message),
        row.names = NULL,
        stringsAsFactors = FALSE
    )
}

run_method <- function(method, observed, fit_and_predict) {
    cat("   Fitting ", method, "...\n", sep = "")
    
    tryCatch(
        {
            predicted <- fit_and_predict()
            ans <- metric_row(method, observed, predicted)
            assign(method, as.numeric(predicted), envir = predictions)
            cat("   ", method, " completed successfully.\n", sep = "")
            ans
        },
        error = function(e) {
            msg <- conditionMessage(e)
            cat("   ", method, " failed: ", msg, "\n", sep = "")
            status_row(method, "Failed", msg)
        }
    )
}

# -------------------------------------------------------------------------
# 2. Load prepared simulation data
# -------------------------------------------------------------------------
cat("\n2. DATA: Loading prepared simulation subset\n")
cat("   ---------------------------------------\n")

# Preferred route: data installed inside the package under inst/extdata/.
pkg_demo_dir <- system.file(
    "extdata", "simulation_demo", "n1000_p5",
    package = "BSGL"
)

if (nzchar(pkg_demo_dir)) {
    train_file <- file.path(pkg_demo_dir, "train_data.RData")
    test_file  <- file.path(pkg_demo_dir, "test_data.RData")
    cat("   Using demo data installed with BSGL.\n")
} else {
    # Transitional fallback:
    # download only the two files needed by this demo, not the whole repository.
    cat("   Installed package does not yet contain extdata demo files.\n")
    cat("   Downloading the two required demo-data files only...\n")
    
    demo_dir <- file.path(tempdir(), "BSGL_simulation_demo_n1000_p5")
    dir.create(demo_dir, recursive = TRUE, showWarnings = FALSE)
    
    train_file <- file.path(demo_dir, "train_data.RData")
    test_file  <- file.path(demo_dir, "test_data.RData")
    
    base_url <- paste0(
        "https://raw.githubusercontent.com/Qishi7/BSGL/",
        expected_sha, "/inst/extdata/simulation_demo/n1000_p5/"
    )
    
    if (!file.exists(train_file)) {
        utils::download.file(
            paste0(base_url, "train_data.RData"),
            train_file,
            mode = "wb",
            quiet = FALSE
        )
    }
    
    if (!file.exists(test_file)) {
        utils::download.file(
            paste0(base_url, "test_data.RData"),
            test_file,
            mode = "wb",
            quiet = FALSE
        )
    }
}

if (!file.exists(train_file) || !file.exists(test_file)) {
    stop("Prepared simulation train/test data could not be located.")
}

data_box <- new.env(parent = emptyenv())
load(train_file, envir = data_box)
load(test_file, envir = data_box)
train_data <- data_box$train_data
test_data <- data_box$test_data

if (is.null(train_data) || is.null(test_data)) {
    stop(
        "Demo files were found, but expected objects 'train_data' and ",
        "'test_data' were not created."
    )
}

valid_split <- function(x, n) {
    is.list(x) && is.numeric(x$y) && length(x$y) == n &&
        is.matrix(x$X) && is.numeric(x$X) && identical(dim(x$X), c(n, 5L)) &&
        is.matrix(x$coords) && is.numeric(x$coords) &&
        identical(dim(x$coords), c(n, 2L)) &&
        all(is.finite(c(x$y, x$X, x$coords)))
}
if (!valid_split(train_data, 1000L) || !valid_split(test_data, 200L)) {
    stop("The prepared demo data have unexpected dimensions or non-finite values.")
}

cat("   Training data: n =", length(train_data$y),
    ", m =", ncol(train_data$X), "\n")
cat("   Test data: n =", length(test_data$y), "\n")

# -------------------------------------------------------------------------
# 3. Fit methods
# -------------------------------------------------------------------------
cat("\n3. MODELS: Fitting package methods\n")
cat("   -------------------------------\n")

L <- as.integer(Sys.getenv("DEMO_L", "25"))
niter <- as.integer(Sys.getenv("DEMO_NITER", "1000"))
nburn <- as.integer(Sys.getenv("DEMO_NBURN", "100"))
a_lam <- as.numeric(Sys.getenv("DEMO_A_LAM", "15"))
b_lam <- as.numeric(Sys.getenv("DEMO_B_LAM", "1"))
mgwr_option <- tolower(Sys.getenv("DEMO_RUN_MGWR", unset = "true"))
if (!mgwr_option %in% c("1", "true", "yes", "0", "false", "no")) {
    stop("DEMO_RUN_MGWR must be true or false.")
}
run_mgwr <- mgwr_option %in% c("1", "true", "yes")
if (any(!is.finite(c(L, niter, nburn, a_lam, b_lam))) ||
    L < 4L || niter < 2L || nburn < 0L || nburn >= niter ||
    a_lam <= 0 || b_lam <= 0) {
    stop("Invalid demo settings: require L >= 4, niter > nburn >= 0, a_lam > 0, b_lam > 0.")
}

cat("   L =", L,
    "| niter =", niter,
    "| nburn =", nburn,
    "| a_lam =", a_lam,
    "| b_lam =", b_lam, "\n")
cat("   Run MGWR =", run_mgwr, "\n\n")

set.seed(123)

bsgl_row <- run_method(
    "BSGL",
    test_data$y,
    function() {
        bsgl_fit <- fit_bsgl(
            y = train_data$y,
            X = train_data$X,
            coords = train_data$coords,
            L = L,
            niter = niter,
            nburn = nburn,
            a_lam = a_lam,
            b_lam = b_lam,
            verbose = FALSE
        )
        pred_bsgl(
            bsgl_fit,
            test_data$X,
            test_data$coords
        )$mean
    }
)

gsvc_row <- run_method(
    "GSVC",
    test_data$y,
    function() {
        gsvc_fit <- fit_gs(
            y = train_data$y,
            X = train_data$X,
            coords = train_data$coords,
            L = L,
            niter = niter,
            nburn = nburn,
            verbose = FALSE
        )
        pred_gs(
            gsvc_fit,
            test_data$X,
            test_data$coords
        )$mean
    }
)

gam_row <- run_method(
    "GGP-GAM",
    test_data$y,
    function() {
        gam_fit <- fit_gam(
            train_data$X,
            train_data$y,
            train_data$coords
        )
        pred_gam(
            gam_fit,
            test_data$X,
            test_data$coords
        )
    }
)

if (run_mgwr) {
    mgwr_row <- run_method(
        "MGWR",
        test_data$y,
        function() {
            mgwr_var_n <- ncol(train_data$X) + 1L
            mgwr_fit <- fit_mgwr(
                train_data$X,
                train_data$y,
                train_data$coords,
                bws0 = rep(max(length(train_data$y) - 1L, 2L), mgwr_var_n),
                bw.seled = rep(TRUE, mgwr_var_n),
                hatmatrix = FALSE
            )
            pred_mgwr(
                mgwr_fit,
                test_data$X,
                test_data$coords
            )
        }
    )
} else {
    mgwr_message <- paste(
        "MGWR was not run by configuration.",
        "Set DEMO_RUN_MGWR=true to run it."
    )
    cat("   MGWR not run: ", mgwr_message, "\n", sep = "")
    mgwr_row <- status_row("MGWR", "Not run", mgwr_message)
}

# -------------------------------------------------------------------------
# 4. Compare and save results
# -------------------------------------------------------------------------
cat("\n4. RESULTS: Test-set comparison\n")
cat("   ----------------------------\n")

comparison <- rbind(
    bsgl_row,
    gsvc_row,
    gam_row,
    mgwr_row
)

comparison$Test_MSE <- round(comparison$Test_MSE, 6)
comparison$Test_MAE <- round(comparison$Test_MAE, 6)

print(comparison[c("Method", "Status", "Test_MSE", "Test_MAE")],
      row.names = FALSE, na.print = "")

tmp_file <- tempfile("demo_method_comparison_", tmpdir = out_dir, fileext = ".csv")
write.csv(
    comparison,
    tmp_file,
    row.names = FALSE,
    na = ""
)
if (!file.rename(tmp_file, out_file)) stop("Could not finalize ", out_file)

if (tolower(Sys.getenv("DEMO_SAVE_PREDICTIONS", "false")) %in% c("1", "true", "yes") &&
    all(comparison$Status == "Success")) {
    site_predictions <- data.frame(Site = seq_along(test_data$y),
                                   Observed = as.numeric(test_data$y))
    for (method in methods) {
        site_predictions[[method]] <- get(method, envir = predictions)
    }
    tmp_pred <- tempfile("demo_predictions_", tmpdir = out_dir, fileext = ".csv")
    write.csv(site_predictions, tmp_pred, row.names = FALSE)
    if (!file.rename(tmp_pred, pred_file)) stop("Could not finalize ", pred_file)
    cat("   Saved site predictions to:", pred_file, "\n")
}

cat("\n   Saved comparison table to:", out_file, "\n")

failed_methods <- comparison$Method[comparison$Status == "Failed"]
not_run_methods <- comparison$Method[comparison$Status == "Not run"]

cat("\n===============================================\n")
if (length(failed_methods) > 0L || length(not_run_methods) > 0L) {
    cat("DEMO COMPARISON INCOMPLETE\n")
    if (length(failed_methods) > 0L) {
        cat("Failed:", paste(failed_methods, collapse = ", "), "\n")
    }
} else {
    cat("DEMO COMPLETED SUCCESSFULLY\n")
}
if (length(not_run_methods) > 0L) {
    cat("Not run:", paste(not_run_methods, collapse = ", "), "\n")
}
cat("See the comparison table for method status and messages.\n")
cat("===============================================\n")
if (length(failed_methods) > 0L || length(not_run_methods) > 0L) {
    stop("Incomplete four-method comparison; inspect status and Message in ", out_file,
         call. = FALSE)
}
