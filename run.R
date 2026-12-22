# Builds everything from the raw data: figures, results, README, slides.
# From the project folder: Rscript run.R

suppressPackageStartupMessages(library(tidyverse))
walk(list.files("R", full.names = TRUE), source)

# Without a UTF-8 locale R can't write the euro sign
if (!l10n_info()[["UTF-8"]]) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))

results <- analyse("data/hotel_bookings.csv")
invisible(save_figures(results))
write_csv(headline_numbers(results), "results/headline-numbers.csv")

# Both documents read `results`, so their numbers always match the data
knitr::knit("README.Rmd", "README.md", quiet = TRUE)
rmarkdown::render("deck/slides.Rmd", output_file = "slides.html", quiet = TRUE)
print_to_pdf("deck/slides.html", "deck/slides.pdf")
