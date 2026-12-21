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
  lib <- .libPaths()[1L]
  if (file.access(lib, 2L) != 0L) {
    user_lib <- Sys.getenv("R_LIBS_USER", unset = "")
    user_lib <- if (nzchar(user_lib)) {
      strsplit(user_lib, .Platform$path.sep, fixed = TRUE)[[1L]][1L]
    } else {
      file.path(path.expand("~"), "R", "BSGL-library")
    }
    lib <- path.expand(user_lib)
    dir.create(lib, recursive = TRUE, showWarnings = FALSE)
    if (file.access(lib, 2L) != 0L) stop("Cannot write to ", lib)
    .libPaths(c(lib, .libPaths()))
  }
  for (pkg in c("remotes", "knitr", "rmarkdown")) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      install.packages(pkg, lib = lib)
      if (!requireNamespace(pkg, quietly = TRUE))
        stop("Installation failed for ", pkg, ". Check its first installation error.")
    }
  }
  revision <- "dc1ffe299f03fb95eaa17f3a37609d1db602d318"
  installed_sha <- tryCatch(
    utils::packageDescription("BSGL")$RemoteSha,
    error = function(e) NULL
  )
  if (!identical(installed_sha, revision)) {
    if ("BSGL" %in% loadedNamespaces()) {
      stop("Restart R before switching BSGL versions, then rerun this command.")
    }
    remotes::install_github("Qishi7/BSGL", ref = revision, lib = lib,
        dependencies = NA, upgrade = "never", build_vignettes = FALSE,
        force = TRUE)
  }
  if (!requireNamespace("BSGL", quietly = TRUE) ||
      !identical(utils::packageDescription("BSGL")$RemoteSha, revision)) {
    stop("BSGL setup failed. Find the first dependency or installation error above.")
  }
  required <- c("fit_bsgl", "pred_bsgl", "betas_bsgl", "fit_gs", "pred_gs",
                "fit_gam", "pred_gam", "fit_mgwr", "pred_mgwr", "make_basis")
  missing <- setdiff(required, getNamespaceExports("BSGL"))
  if (length(missing)) stop("BSGL is missing: ", paste(missing, collapse = ", "))
  out_dir <- file.path(getwd(), "BSGL_Option_B")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  if (file.access(out_dir, 2L) != 0L) stop("Cannot write to ", out_dir)

  base_url <- "https://raw.githubusercontent.com/Qishi7/BSGL/main/"
  get_tutorial <- function(path, name) {
    target <- file.path(out_dir, name)
    utils::download.file(paste0(base_url, path), target,
                         mode = "wb", quiet = TRUE)
    if (!file.exists(target) || file.info(target)$size == 0L) {
      stop("Could not download ", name, ". Check the internet connection.")
    }
    target
  }

  rmd <- get_tutorial("vignettes/simulation_demo.Rmd", "simulation_demo.Rmd")
  lesson <- new.env(parent = globalenv())
  if (rmarkdown::pandoc_available()) {
    html <- rmarkdown::render(rmd, output_dir = out_dir,
                              envir = lesson, quiet = TRUE)
  } else {
    script <- get_tutorial("scripts/tutorials/BSGL_reviewer.R", "BSGL_reviewer.R")
    html <- get_tutorial("scripts/tutorials/BSGL_reviewer.html",
                         "simulation_demo.html")
    message("Pandoc is unavailable; running the equivalent R tutorial.")
    source(script, local = lesson)
  }
  expected <- c("BSGL", "GSVC", "GGP-GAM", "MGWR")
  if (!is.data.frame(lesson$scores) ||
      !identical(lesson$scores$Method, expected) ||
      !all(lesson$scores$Status == "Success") ||
      !all(is.finite(lesson$scores$Test_MSE)) ||
      !all(is.finite(lesson$scores$Test_MAE))) {
    stop("The four-method tutorial did not finish successfully.")
  }
  csv <- file.path(out_dir, "option_b_method_comparison.csv")
  utils::write.csv(lesson$scores, csv, row.names = FALSE)
  print(lesson$scores, row.names = FALSE)
  message("Option B complete. Tutorial: ", normalizePath(html))
  message("Comparison table: ", normalizePath(csv))
  if (interactive()) utils::browseURL(normalizePath(html))
})
