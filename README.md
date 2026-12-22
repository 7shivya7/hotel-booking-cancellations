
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

## How it works

`run.R` reads the raw file and rebuilds the figures, the slides and this README, so every number comes from the data.

| File | What's in it |
|---|---|
| `R/data.R` | Reading, checking and cleaning the bookings |
| `R/metrics.R` | Rates with bootstrap intervals, notice given, test sizing |
| `R/model.R` | Three models compared, trained on 2015-2016 and tested on 2017 |
| `R/plots.R` | One function per chart, with a shared theme |
| `R/analysis.R` | Puts the results together |
| `R/export.R` | Prints the slides to PDF |
| `tests/` | Tests for the cleaning, metrics and model functions, run on every push |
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

The fonts in `fonts/` are Young Serif and Hind, both under the SIL Open Font License.
