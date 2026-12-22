# Installs what the project needs and skips what you already have.
# From the project folder: Rscript install_packages.R
needed <- c(
  "tidyverse", "ranger", "ragg", "systemfonts", "scales", "knitr", "rmarkdown", "testthat"
)
missing <- setdiff(needed, rownames(installed.packages()))
repos <- getOption("repos")
if (identical(unname(repos["CRAN"]), "@CRAN@")) repos["CRAN"] <- "https://cloud.r-project.org"
if (length(missing)) install.packages(missing, repos = repos)
