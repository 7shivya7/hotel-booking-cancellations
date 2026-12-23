
# Half of early online hotel bookings never happen

[![Rebuild and test](https://github.com/7shivya7/hotel-booking-cancellations/actions/workflows/tests.yml/badge.svg?event=push)](https://github.com/7shivya7/hotel-booking-cancellations/actions/workflows/tests.yml)

I analyzed 119,390 bookings at two hotels in Portugal to find out which ones fall through, and when it's worth a hotel stepping in.

**[See the slides (PDF)](deck/slides.pdf)**

<img src="figures/tile-wall.png" width="620" alt="A calendar with one tile per arrival date. Darker tiles are days when more bookings were cancelled.">

Each tile is one day of arrivals. The darker it is, the more bookings were cancelled.

## What I found

**Booking early is a much bigger risk online.** Online travel agents go from 10% cancelled for bookings made in the last week to 54% for those made more than six months ahead. Direct bookings go from 8% to 26%. Both hotels show the same gap.

<img src="figures/lead-time.png" width="760" alt="Line charts of cancellation rate by lead time for online and direct bookings, one per hotel.">

**Four weeks out, the pattern flips.** Early online bookings do most of their cancelling early. Of the ones still booked four weeks before arrival, only 12% fall through, against 19% for bookings made one to three months ahead.

<img src="figures/four-weeks.png" width="620" alt="Line chart of cancellation risk by lead time, when booked and among bookings still live at four weeks.">

**At that point, a simple sort nearly matches the model.** Contacting the most valuable 20% of live bookings reaches 43% of the value that will be cancelled. Adding my risk model lifts that to 46%, so I'd start with the sort. The slides include the experiment I'd run to check that contacting guests works.

**One result didn't hold up.** Groups look like the worst channel at 61% cancelled, but that drops to 27% once I remove repeated rows. I report both and don't draw conclusions about groups.

## Built with

| | |
|---|---|
| **Type of project** | Exploratory analysis, predictive model and slide deck |
| **Language** | R, with some HTML and CSS for the slides |
| **Data work** | tidyverse (dplyr, tidyr, readr, purrr, lubridate) |
| **Charts** | ggplot2, ragg |
| **Models** | Logistic regression (base R `glm`), random forest (ranger) |
| **Statistics** | Bootstrap intervals, AUC, calibration, power calculation |
| **Report** | R Markdown and knitr, printed to PDF with Chrome |
| **Testing** | testthat, run by GitHub Actions |
| **Platform** | Runs from the command line or RStudio |

## How it works

`run.R` reads the raw file and rebuilds the figures, the slides and this README, so every number comes from the data.

**You can check the results.** The main numbers are listed in [`results/headline-numbers.csv`](results/headline-numbers.csv) and calculated in `headline_numbers()` in `R/analysis.R`. On every push, a test reruns the analysis from the raw file and fails if any of them no longer match.

| File | What's in it |
|---|---|
| `R/data.R` | Reading, checking and cleaning the bookings |
| `R/metrics.R` | Rates with bootstrap intervals, notice given, test sizing |
| `R/model.R` | Three models compared, trained on 2015-2016 and tested on 2017 |
| `R/plots.R` | One function per chart, with a shared theme |
| `R/analysis.R` | Puts the results together |
| `install_packages.R`, `run.R` | Set-up, and the full rebuild |
| `R/export.R` | Prints the slides to PDF |
| `results/` | The main numbers in one file |
| `tests/` | Tests for the functions, plus the rerun of the published numbers |
| `deck/` | The slides as R Markdown, HTML and PDF |

## Rebuild it yourself

Everything you need is in this repository, including the data. There's no account, key or approval to ask for, and nothing depends on my computer. GitHub rebuilds the whole project on Windows and Linux after every change, and on a Mac when I start that check myself.

1. Install [R](https://cran.r-project.org) 4.3 or newer and [pandoc](https://pandoc.org/installing.html) (it comes with RStudio). Chrome is only needed for the PDF.
2. Download the project:

   ~~~
   git clone https://github.com/7shivya7/hotel-booking-cancellations
   cd hotel-booking-cancellations
   ~~~

3. Install the packages, rebuild everything, and check the numbers:

   ~~~
   Rscript install_packages.R
   Rscript run.R
   Rscript tests/testthat.R
   ~~~

The rebuild takes about a minute once the packages are installed. This version was built with R version 4.3.3 (2024-02-29) and tidyverse 2.0.0, ggplot2 3.4.4, ranger 0.16.0, rmarkdown 2.25.

## Data

The data is public and needs no permission. The full file is in `data/hotel_bookings.csv`, so you don't have to download it separately.

It's the [Hotel booking demand](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand) dataset from Kaggle. The file here is the [TidyTuesday copy](https://github.com/rfordatascience/tidytuesday/tree/main/data/2020/2020-02-11) of the same dataset. Original source: Antonio, Almeida and Nunes, "Hotel booking demand datasets", [Data in Brief, 2019](https://www.sciencedirect.com/science/article/pii/S2352340918315191).

## Limits

- The data covers one resort hotel in the Algarve and one city hotel in Lisbon, from July 2015 to August 2017.
- It shows what goes along with cancelling, not what causes it. My recommendations are ideas to test, not proven fixes.
- Room value is what was booked. The data doesn't show which rooms were sold again, so I can't say how much money was lost.
- The file records each booking as it stood the day before arrival, so some details may have changed since it was made. On bookings that were never edited, the model's AUC is the same to two decimals (0.75).
- 31,926 rows are exact copies of another row, and there's no booking ID to tell whether they're errors.

## Can this be reused?

- **The results: not for other hotels.** The percentages and the model describe these two hotels in those years. Don't use them as industry benchmarks or to make decisions about another hotel. The method can be rerun on another hotel's bookings.
- **The data: yes, with credit.** It was published with an [open access article under CC BY 4.0](https://pmc.ncbi.nlm.nih.gov/articles/PMC6297060/). Please credit Antonio, Almeida and Nunes, and check the source's terms for your own use.
- **The code and slides: credit me.** See below.
- **The fonts: yes.** Young Serif and Hind are under the SIL Open Font License, included in `fonts/`.

## Credit

If you use or refer to this code, the slides or the findings, you need to credit me and link back here:

> Shivya Kalra (7shivya7). *Hotel booking cancellations: which bookings fall through, and when to step in*. 2026. https://github.com/7shivya7/hotel-booking-cancellations

You can also use **Cite this repository** at the top of the GitHub page. This covers my own work. The data belongs to its authors, so credit them separately.
