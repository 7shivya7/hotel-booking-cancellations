# Load the raw bookings, drop rows that can't be real stays, add the columns I need.
library(tidyverse)

raw <- read_csv("data/hotel_bookings.csv", na = c("", "NA"), show_col_types = FALSE)

flagged <- raw |>
  mutate(
    children = replace_na(children, 0),
    guests   = adults + children + babies,
    nights   = stays_in_weekend_nights + stays_in_week_nights,
    problem  = case_when(
      guests == 0                   ~ "No guests on the booking",
      nights == 0                   ~ "Zero nights",
      adr < 0 | adr > 1000          ~ "Impossible daily rate",
      market_segment == "Undefined" ~ "Unknown market segment"
    )
  )

removed <- flagged |> filter(!is.na(problem)) |> count(problem, name = "rows", sort = TRUE)

lead_levels <- c("0-7 days", "8-30 days", "31-90 days", "91-180 days", "181-365 days", "Over a year")

bookings <- flagged |>
  filter(is.na(problem)) |>
  mutate(
    arrival     = make_date(arrival_date_year, match(arrival_date_month, month.name),
                            arrival_date_day_of_month),
    lead_band   = cut(lead_time, c(-1, 7, 30, 90, 180, 365, Inf), labels = lead_levels),
    # what the room was booked for, in euros. Not the same as cash collected.
    value       = adr * nights,
    # days between the cancellation and the planned arrival
    notice_days = if_else(reservation_status == "Canceled",
                          as.numeric(arrival - reservation_status_date), NA_real_)
  ) |>
  select(-problem)

# There is no booking ID, so I can't tell a true duplicate from two identical bookings.
# I keep every row and re-run the main results without repeats as a check.
unique_bookings <- distinct(bookings)
