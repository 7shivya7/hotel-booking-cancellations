# A small raw file to test on: one normal booking, with any column overridden.
raw_booking <- function(...) {
  booking <- tibble(
    hotel = "City Hotel", is_canceled = 0, lead_time = 10,
    arrival_date_year = 2016, arrival_date_month = "March", arrival_date_day_of_month = 20,
    stays_in_weekend_nights = 1, stays_in_week_nights = 2,
    adults = 2, children = 0, babies = 0,
    market_segment = "Direct", adr = 100,
    reservation_status = "Check-Out", reservation_status_date = as.Date("2016-03-23")
  )
  mutate(booking, ...)
}
