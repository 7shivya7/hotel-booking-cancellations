# Loading and cleaning the bookings.

LEAD_BREAKS <- c(-Inf, 7, 30, 90, 180, Inf)
LEAD_LABELS <- c("0-7", "8-30", "31-90", "91-180", "Over 180")

CHANNELS <- c(
  "Online TA"     = "Online travel agents",
  "Offline TA/TO" = "Offline agents",
  "Groups"        = "Groups",
  "Direct"        = "Direct",
  "Corporate"     = "Corporate"
)

#' Read the raw file with explicit types, so a changed column fails loudly.
read_bookings <- function(path) {
  readr::read_csv(
    path,
    na = c("", "NA"),
    col_types = readr::cols(
      .default = readr::col_double(),
      hotel = "c", arrival_date_month = "c", meal = "c", country = "c",
      market_segment = "c", distribution_channel = "c",
      reserved_room_type = "c", assigned_room_type = "c",
      deposit_type = "c", agent = "c", company = "c", customer_type = "c",
      reservation_status = "c", reservation_status_date = "D"
    )
  )
}

#' Label every row that can't be a real stay. Real stays get NA.
flag_problems <- function(raw) {
  raw |>
    mutate(
      children = coalesce(children, 0),
      guests   = adults + children + babies,
      nights   = stays_in_weekend_nights + stays_in_week_nights,
      problem  = case_when(
        guests == 0                   ~ "No guests",
        nights == 0                   ~ "Zero nights",
        adr < 0 | adr > 1000          ~ "Impossible daily rate",
        market_segment == "Undefined" ~ "Unknown channel"
      )
    )
}

#' Keep the real stays and add the columns the analysis needs.
#'
#' `value` is the room value as booked, not cash collected.
#' `notice_days` is only set for cancellations, because no-shows give none.
clean_bookings <- function(flagged) {
  flagged |>
    filter(is.na(problem)) |>
    transmute(
      across(everything()),
      cancelled   = is_canceled == 1,
      channel     = unname(CHANNELS[market_segment]),
      arrival     = make_date(
        arrival_date_year, match(arrival_date_month, month.name), arrival_date_day_of_month
      ),
      lead_band   = cut(lead_time, LEAD_BREAKS, LEAD_LABELS),
      value       = adr * nights,
      notice_days = if_else(
        reservation_status == "Canceled",
        as.numeric(arrival - reservation_status_date),
        NA_real_
      )
    ) |>
    select(-problem, -is_canceled)
}
