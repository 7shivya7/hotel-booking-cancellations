# Hotel booking cancellations

Which hotel bookings fall through, what were they worth, and what could a hotel do about it? I used R to answer that with about 119,000 real bookings from two hotels in Portugal.

**Read the report:** open `output/report.html` in a browser.

## What I found

- 37% of bookings were cancelled or didn't show up.
- The earlier someone books, the more likely they are to cancel. At the city hotel it goes from 12% for bookings in the last week to 71% for bookings over a year ahead.
- Online travel agents account for 61% of the cancelled room value, and still most of it when I remove repeated rows.
- Groups look like the worst channel at first (61% cancelled), but that drops to 27% without repeated rows, so I don't rely on it.
- A logistic regression tested on 2017 arrivals puts 37% of cancellations in its riskiest fifth of bookings (AUC 0.75).

## Run it

You need R 4.1 or newer and pandoc (it comes with RStudio).

```r
install.packages(c("tidyverse", "scales", "rmarkdown", "knitr"))
```

Then, from the project folder:

```
Rscript run_all.R
```

## Files

| File | What it does |
|---|---|
| `data/hotel_bookings.csv` | The raw data, unchanged |
| `R/01_clean.R` | Removes impossible rows and adds columns |
| `R/02_analysis.R` | Cancellation rates, room value, notice given, check without repeated rows |
| `R/03_model.R` | Logistic regression, trained on 2015-2016 and tested on 2017 |
| `R/04_charts.R` | The five charts |
| `R/05_checks.R` | Stops the run if the numbers don't add up |
| `report.Rmd`, `report.css` | The report |
| `run_all.R` | Runs everything |

## Data

[Hotel booking demand](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand) on Kaggle. The file here is the [TidyTuesday copy](https://github.com/rfordatascience/tidytuesday/tree/main/data/2020/2020-02-11) of the same dataset. Original source: Antonio, Almeida and Nunes, "Hotel booking demand datasets", [Data in Brief, 2019](https://www.sciencedirect.com/science/article/pii/S2352340918315191).
