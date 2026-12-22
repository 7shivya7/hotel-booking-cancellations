# Runs the whole project: clean, analyse, model, check, then build the report.
# From the project folder: Rscript run_all.R
needed  <- c("tidyverse", "scales", "rmarkdown", "knitr")
missing <- setdiff(needed, rownames(installed.packages()))
if (length(missing)) stop("Install these packages first: ", paste(missing, collapse = ", "))

# Linux without a UTF-8 locale garbles the euro sign
if (!l10n_info()[["UTF-8"]]) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))

rmarkdown::render("report.Rmd", output_file = "report.html", output_dir = "output",
                  knit_root_dir = getwd(), quiet = TRUE)
message("Report saved to output/report.html")
