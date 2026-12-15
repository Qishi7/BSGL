# Run once in a fresh R session. Skip if Step 1 of the tutorial passes.
# The package is installed only on this explicit setup run, never during Knit.
local({
  if (getRversion() < "4.1.0") stop("Use R 4.1 or later.")
  if ("BSGL" %in% loadedNamespaces()) {
    stop("Restart R before installing BSGL. Then rerun this setup block.")
  }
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
    user_lib <- strsplit(Sys.getenv("R_LIBS_USER"), .Platform$path.sep,
                         fixed = TRUE)[[1L]][1L]
    if (is.na(user_lib) || !nzchar(user_lib)) {
      stop("Use a writable R library. Check .libPaths() and R_LIBS_USER.")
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
  remotes::install_github("Qishi7/BSGL", ref = revision, lib = lib,
      dependencies = NA, upgrade = "never", build_vignettes = FALSE, force = TRUE)
  if (!requireNamespace("BSGL", quietly = TRUE) ||
      !identical(utils::packageDescription("BSGL")$RemoteSha, revision)) {
    stop("BSGL setup failed. Find the first dependency or installation error above.")
  }
  message("BSGL is ready. Open the tutorial and run Step 1.")
})
