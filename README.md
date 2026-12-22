
# Half of early online hotel bookings never happen

[![Tests](https://github.com/7shivya7/hotel-booking-cancellations/actions/workflows/tests.yml/badge.svg)](https://github.com/7shivya7/hotel-booking-cancellations/actions/workflows/tests.yml)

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
| **Language** | R, with some CSS for the slides |
| **Data work** | tidyverse (dplyr, tidyr, readr, purrr, lubridate) |
| **Charts** | ggplot2, ragg |
| **Models** | Logistic regression (base R `glm`), random forest (ranger) |
| **Statistics** | Bootstrap intervals, AUC, calibration, power calculation |
| **Report** | R Markdown and knitr, printed to PDF with Chrome |
| **Testing** | testthat, run by GitHub Actions on Ubuntu |
| **Platform** | Runs from the command line or RStudio |

## How it works

`run.R` reads the raw file and rebuilds the figures, the slides and this README, so every number comes from the data.

**You can check the results.** The main numbers are listed in [`results/headline-numbers.csv`](results/headline-numbers.csv), each with the function that produces it. On every push, a test reruns the analysis from the raw file and fails if any of them no longer match.

| File | What's in it |
|---|---|
| `R/data.R` | Reading, checking and cleaning the bookings |
| `R/metrics.R` | Rates with bootstrap intervals, notice given, test sizing |
| `R/model.R` | Three models compared, trained on 2015-2016 and tested on 2017 |
| `R/plots.R` | One function per chart, with a shared theme |
| `R/analysis.R` | Puts the results together |
| `R/export.R` | Prints the slides to PDF |
| `results/` | The main numbers, and where each one comes from |
| `tests/` | Tests for the functions, plus the rerun of the published numbers |
| `deck/` | The slides as R Markdown, HTML and PDF |

## Run it

You need R 4.3 or newer, pandoc (it comes with RStudio), and Chrome for the PDF.

~~~r
install.packages(c("tidyverse", "ranger", "ragg", "systemfonts", "scales",
                   "knitr", "rmarkdown", "testthat"))
~~~

~~~
Rscript run.R
Rscript tests/testthat.R
~~~

## Data

[Hotel booking demand](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand) on Kaggle. The file here is the [TidyTuesday copy](https://github.com/rfordatascience/tidytuesday/tree/main/data/2020/2020-02-11) of the same dataset. Original source: Antonio, Almeida and Nunes, "Hotel booking demand datasets", [Data in Brief, 2019](https://www.sciencedirect.com/science/article/pii/S2352340918315191).

## Limits

- The data covers one resort hotel in the Algarve and one city hotel in Lisbon, from July 2015 to August 2017.
- It shows what goes along with cancelling, not what causes it. My recommendations are ideas to test, not proven fixes.
- Room value is what was booked. The data doesn't show which rooms were sold again, so I can't say how much money was lost.
- The file records each booking as it stood the day before arrival, so some details may have changed since it was made. On bookings that were never edited, the model's AUC is the same to two decimals (0.75).
- 31,926 rows are exact copies of another row, and there's no booking ID to tell whether they're errors.

## Can this be reused?

- **The results: not for other hotels.** The percentages and the model describe these two hotels in those years. Don't use them as industry benchmarks or to make decisions about another hotel. The method can be rerun on another hotel's bookings.
- **The data: yes, with credit.** It was published with an [open access article under CC BY 4.0](https://pmc.ncbi.nlm.nih.gov/articles/PMC6297060/). Please credit Antonio, Almeida and Nunes, and check the source's terms for your own use.
- **The code: please ask me first.** I haven't added a licence yet.
- **The fonts: yes.** Young Serif and Hind are under the SIL Open Font License, included in `fonts/`.
