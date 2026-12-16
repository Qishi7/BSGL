# Maintainer tool. Run from the repository root in a clean R session.
# Rscript --vanilla scripts/tutorials/build_option_b.R
# This script replaces only the two derived reading/running companions.
local({
  src <- "vignettes/simulation_demo.Rmd"
  dest <- "scripts/tutorials"
  if (!file.exists(src) || !dir.exists(dest)) stop("Start in the BSGL source root.")
  for (pkg in c("BSGL", "knitr", "rmarkdown")) {
    if (!requireNamespace(pkg, quietly = TRUE)) stop("Install ", pkg, " before building.")
  }
  if (!rmarkdown::pandoc_available()) stop("Install Pandoc or use RStudio.")
  tmp <- tempfile("vignette-")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE))
  stopifnot(file.copy(src, tmp))
  input <- file.path(tmp, basename(src))
  html <- file.path(tmp, "BSGL_reviewer.html")
  script <- file.path(tmp, "BSGL_reviewer.R")
  knitr::purl(input, output = script, documentation = 1, quiet = TRUE)
  code <- readLines(script, warn = FALSE)
  writeLines(c(
    "# Generated from vignettes/simulation_demo.Rmd. Edit that source only.",
    "# Start with the one-time setup in the README. Run top to bottom.",
    "# The final comparison is in scores. Individual predictions are in means.",
    code), script)
  invisible(parse(file = script))
  lesson <- new.env(parent = globalenv())
  rmarkdown::render(input, output_file = basename(html), output_dir = tmp,
                    envir = lesson, quiet = TRUE)
  stopifnot(file.exists(html), nrow(lesson$scores) == 4L,
            all(lesson$scores$Status == "Success"),
            all(file.copy(c(html, script), dest, overwrite = TRUE)))
  print(lesson$scores)
})
