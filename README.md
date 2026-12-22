
# Half of early online hotel bookings never happen

I analyzed 119,390 bookings at two hotels in Portugal to find out which ones fall through, what they were worth, and who a hotel should call first.

**[See the slides (PDF)](deck/slides.pdf)**

<img src="figures/tile-wall.png" width="620" alt="A calendar with one tile per arrival date. Darker tiles are days when more bookings were cancelled.">

Each tile is one day of arrivals. The darker it is, the more bookings were cancelled.

## What I found

**Booking early is a much bigger risk online.** Online travel agents go from 10% cancelled for bookings made in the last week to 54% for those made more than six months ahead. Direct bookings go from 8% to 26%.

<img src="figures/lead-time.png" width="620" alt="Line chart of cancellation rate by lead time for online travel agents and direct bookings.">

**Sort the call list by risk times room value.** If the hotel contacts 20% of its bookings, that order reaches 55% of the cancelled room value. Sorting by risk alone reaches 31%, and by value alone 50%.

<img src="figures/call-list.png" width="620" alt="Line chart of cancelled room value reached by share of bookings contacted.">

**One result didn't hold up.** Groups look like the worst channel at 61% cancelled, but that drops to 27% once I remove repeated rows. I report both and don't draw conclusions about groups.

## How it works

`run.R` reads the raw file and rebuilds the figures, the slides and this README, so every number comes from the data.

| File | What's in it |
|---|---|
| `R/data.R` | Reading, checking and cleaning the bookings |
| `R/metrics.R` | Cancellation rates, room value, notice given |
| `R/model.R` | Three models compared, trained on 2015-2016 and tested on 2017 |
| `R/plots.R` | One function per chart, with a shared theme |
| `R/analysis.R` | Puts the results together |
| `R/export.R` | Prints the slides to PDF |
| `tests/` | Tests for the cleaning, metrics and model functions |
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
