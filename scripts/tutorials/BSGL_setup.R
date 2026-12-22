# One-command launcher for the simulation vignette.
# Installation happens here, never during vignette rendering.
local({
  if (getRversion() < "4.1.0") stop("Use R 4.1 or later.")
  old <- options(timeout = max(600, getOption("timeout", 60)))
  on.exit(options(old))
  repos <- getOption("repos")
  mirror <- unname(repos["CRAN"])
  if (length(mirror) != 1L || is.na(mirror) || !nzchar(mirror) ||
      identical(mirror, "@CRAN@")) {
    repos["CRAN"] <- "https://cloud.r-project.org"
  }
  old_repos <- options(repos = repos)
  on.exit(options(old_repos), add = TRUE)
  out_dir <- file.path(getwd(), "BSGL_Option_B")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(out_dir) || file.access(out_dir, 2L) != 0L)
    stop("Cannot write to ", out_dir)
  csv <- file.path(out_dir, "option_b_method_comparison.csv")
  if (file.exists(csv) && !file.rename(csv, tempfile("previous-scores-", out_dir, ".csv")))
    stop("Close the previous comparison file and try again.")
  lib <- Sys.getenv("R_LIBS_USER", unset = "")
  lib <- if (nzchar(lib)) {
    path.expand(strsplit(lib, .Platform$path.sep, fixed = TRUE)[[1L]][1L])
  } else {
    file.path(path.expand("~"), "R", "BSGL-library")
  }
  dir.create(lib, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(lib) || file.access(lib, 2L) != 0L)
    stop("No writable R package library at: ", lib)
  .libPaths(c(lib, .libPaths()))
  ensure_package <- function(pkg) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      utils::install.packages(pkg, lib = lib)
      if (!requireNamespace(pkg, quietly = TRUE))
        stop("Installation failed for ", pkg, ". See the first error above.")
    }
  }
  revision <- "2fac50395920b6682e992c29acc7940dd6f12b35"
  installed_sha <- tryCatch(
    suppressWarnings(utils::packageDescription("BSGL")$RemoteSha),
    error = function(e) NULL
  )
  if (!identical(installed_sha, revision) || !requireNamespace("BSGL", quietly = TRUE)) {
    if ("BSGL" %in% loadedNamespaces()) {
      stop("Restart R before switching BSGL versions, then rerun this command.")
    }
    ensure_package("remotes")
    remotes::install_github("Qishi7/BSGL", ref = revision, lib = lib,
        dependencies = NA, upgrade = "never", build_vignettes = FALSE,
        force = TRUE)
  }
  if (!requireNamespace("BSGL", quietly = TRUE) ||
      !identical(utils::packageDescription("BSGL")$RemoteSha, revision)) {
    stop("BSGL setup failed. Find the first dependency or installation error above.")
  }
  required <- c("fit_bsgl", "pred_bsgl", "betas_bsgl", "fit_gs", "pred_gs",
                "fit_gam", "pred_gam", "fit_mgwr", "pred_mgwr", "make_basis",
                "calc_true_beta")
  missing <- setdiff(required, getNamespaceExports("BSGL"))
  if (length(missing)) stop("BSGL is missing: ", paste(missing, collapse = ", "))
  base_url <- paste0("https://raw.githubusercontent.com/Qishi7/BSGL/", revision, "/")
  get_tutorial <- function(path, name) {
    target <- file.path(out_dir, name)
    tmp <- tempfile(tmpdir = out_dir)
    on.exit(unlink(tmp))
    for (attempt in 1:3) {
      ok <- tryCatch({
        status <- utils::download.file(paste0(base_url, path), tmp,
                                       mode = "wb", quiet = TRUE)
        isTRUE(status == 0L && file.size(tmp) > 0)
      }, error = function(e) FALSE)
      if (ok) {
        if (!file.copy(tmp, target, overwrite = TRUE)) stop("Cannot write ", target)
        return(target)
      }
      if (attempt < 3L) Sys.sleep(attempt)
    }
    stop("Could not download ", name, ". See the local tutorial in the README.")
  }

  rmd <- get_tutorial("vignettes/simulation_demo.Rmd", "simulation_demo.Rmd")
  lesson <- new.env(parent = globalenv())
  render_here <- tryCatch({
    ensure_package("knitr")
    ensure_package("rmarkdown")
    rmarkdown::pandoc_available()
  }, error = function(e) {
    message("HTML setup unavailable. ", conditionMessage(e))
    FALSE
  })
  if (render_here) {
    html <- rmarkdown::render(rmd, output_dir = out_dir,
                              envir = lesson, quiet = TRUE)
  } else {
    script <- get_tutorial("scripts/tutorials/BSGL_reviewer.R", "BSGL_reviewer.R")
    message("Running the R tutorial. The CSV contains your local results.")
    source(script, local = lesson)
    html <- tryCatch(
      get_tutorial("scripts/tutorials/BSGL_reviewer.html", "simulation_demo.html"),
      error = function(e) { message(conditionMessage(e)); NULL }
    )
    if (!is.null(html)) message("The HTML is a pre-rendered reference.")
  }
  expected <- c("BSGL", "GSVC", "GGP-GAM", "MGWR")
  if (!is.data.frame(lesson$scores) ||
      !identical(lesson$scores$Method, expected) ||
      !all(lesson$scores$Status == "Success") ||
      !all(is.finite(lesson$scores$Test_MSE)) ||
      !all(is.finite(lesson$scores$Test_MAE))) {
    stop("The four-method tutorial did not finish successfully.")
  }
  utils::write.csv(lesson$scores, csv, row.names = FALSE)
  print(lesson$scores, row.names = FALSE)
  message("Option B complete. Tutorial: ", normalizePath(if (is.null(html)) rmd else html))
  message("Comparison table: ", normalizePath(csv))
  if (interactive() && !is.null(html)) try(utils::browseURL(normalizePath(html)), silent = TRUE)
})
