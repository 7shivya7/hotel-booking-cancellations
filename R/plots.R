# Charts. Each function takes a summary table and returns a ggplot.

COBALT <- "#1b4fa8"
YELLOW <- "#f5bd2e"
OCHRE  <- "#e09a00"
INK    <- "#14213d"
MUTED  <- "#5b6478"
PALE   <- "#c9d4e8"
TILES  <- c("#dfe8f7", "#a9c1e8", "#6b93d3", "#2f62b8", "#12336f")

label_pct  <- scales::label_percent(accuracy = 1)
label_euro <- function(x) sprintf("\u20ac%.1fM", x / 1e6)

#' Make the fonts in fonts/ available to ragg, so nobody has to install them.
register_fonts <- function(dir = "fonts") {
  if (!"Deck" %in% systemfonts::registry_fonts()$family) {
    systemfonts::register_font(
      "Deck",
      plain = file.path(dir, "Hind-Regular.ttf"),
      bold  = file.path(dir, "Hind-SemiBold.ttf")
    )
  }
}

#' Bold label in the deck font, used for the values printed on the charts.
label_text <- function(..., size = 5.8, fontface = "bold") {
  geom_text(..., family = "Deck", fontface = fontface, size = size, colour = INK)
}

theme_deck <- function(grid = c("y", "x", "none")) {
  grid <- match.arg(grid)
  line <- element_line(colour = "#e4e8f0", linewidth = 0.4)
  theme_minimal(base_size = 17, base_family = "Deck") +
    theme(
      text               = element_text(colour = INK),
      axis.text          = element_text(colour = MUTED, size = rel(0.9)),
      axis.title         = element_text(colour = MUTED, size = rel(0.9)),
      axis.title.x       = element_text(margin = margin(t = 8)),
      panel.grid.minor   = element_blank(),
      panel.grid.major.x = if (grid == "x") line else element_blank(),
      panel.grid.major.y = if (grid == "y") line else element_blank(),
      legend.position    = "none",
      plot.margin        = margin(12, 16, 8, 8)
    )
}

#' One tile per day of arrivals: months down, days across.
plot_tile_wall <- function(daily) {
  daily |>
    mutate(
      month = fct_rev(factor(floor_date(arrival, "month"))),
      shade = cut(rate, c(-Inf, .2, .3, .4, .5, Inf),
                  c("Under 20%", "20-30%", "30-40%", "40-50%", "Over 50%"))
    ) |>
    ggplot(aes(day(arrival), month, fill = shade)) +
    geom_tile(width = 0.88, height = 0.88) +
    scale_fill_manual(values = TILES, name = "Cancelled, by arrival date") +
    scale_x_continuous(breaks = c(1, 10, 20, 31), position = "top", expand = c(0.01, 0)) +
    scale_y_discrete(labels = \(x) {
      date <- as.Date(x)
      if_else(month(date) == 1 | date == min(date), format(date, "%b %Y"), format(date, "%b"))
    }) +
    coord_fixed() +
    labs(x = NULL, y = NULL) +
    theme_deck("none") +
    theme(
      axis.text       = element_text(colour = INK, size = 11),
      legend.position = "bottom",
      legend.title    = element_text(size = 12),
      legend.text     = element_text(size = 11),
      legend.key.size = unit(12, "pt"),
      plot.background = element_rect(fill = YELLOW, colour = NA)
    ) +
    guides(fill = guide_legend(title.position = "top", nrow = 1))
}

#' Cancellation rate by lead time and channel, one panel per hotel.
plot_lead_time <- function(rates) {
  data <- mutate(rates, name = if_else(channel == "Direct", "Direct", "Online"))
  ends <- filter(data, lead_band == last(LEAD_LABELS))

  ggplot(data, aes(lead_band, rate, colour = name, fill = name, group = name)) +
    geom_ribbon(aes(ymin = low, ymax = high), alpha = 0.16, colour = NA) +
    geom_line(linewidth = 1.4, lineend = "round") +
    geom_point(size = 3.6) +
    label_text(aes(label = paste(name, label_pct(rate))), data = ends, hjust = 0, nudge_x = 0.18) +
    facet_wrap(vars(hotel)) +
    scale_colour_manual(values = c(Online = COBALT, Direct = OCHRE),
                        aesthetics = c("colour", "fill")) +
    scale_x_discrete(expand = expansion(add = c(0.3, 1.9))) +
    scale_y_continuous(labels = label_pct, limits = c(0, NA), expand = expansion(c(0, 0.05))) +
    labs(x = "Days between booking and arrival", y = "Cancelled") +
    theme_deck() +
    theme(strip.text = element_text(face = "bold", hjust = 0, size = rel(1.05)),
          axis.text.x = element_text(size = rel(0.8)),
          panel.spacing = unit(18, "pt"))
}

#' Booked room value by channel, split into kept and cancelled.
plot_value <- function(by_channel) {
  data <- mutate(by_channel, channel = fct_reorder(channel, value))
  ggplot(data, aes(y = channel)) +
    geom_col(aes(value), fill = PALE, width = 0.56) +
    geom_col(aes(cancelled_value), fill = COBALT, width = 0.56) +
    label_text(aes(value, label = label_euro(cancelled_value)), hjust = -0.15) +
    scale_x_continuous(labels = \(x) paste0("\u20ac", x / 1e6, "M"),
                       expand = expansion(c(0, 0.24))) +
    labs(x = "Room value as booked", y = NULL) +
    theme_deck("x") +
    theme(axis.text.y = element_text(colour = INK, size = rel(1.05)))
}

#' Weeks of notice, with the last four weeks picked out.
plot_notice <- function(notice) {
  capped <- max(notice$week)
  ggplot(notice, aes(week, share, fill = week < LATE_DAYS / 7)) +
    geom_col(width = 0.8) +
    scale_fill_manual(values = c("TRUE" = COBALT, "FALSE" = PALE)) +
    scale_x_reverse(breaks = c(capped, seq(24, 0, -4)),
                    labels = \(x) if_else(x == capped, paste0(x, "+"), as.character(x)),
                    expand = expansion(add = 0.3)) +
    scale_y_continuous(labels = label_pct, expand = expansion(c(0, 0.08))) +
    labs(x = "Full weeks between cancelling and arrival", y = "Share of cancellations") +
    theme_deck()
}

#' The same online bookings when made, and once four weeks are left.
plot_moments <- function(moments) {
  ends <- filter(moments, lead_band == last(LEAD_LABELS))
  ggplot(moments, aes(lead_band, rate, group = moment)) +
    geom_errorbar(aes(ymin = low, ymax = high), width = 0.06, colour = INK, linewidth = 0.5) +
    geom_line(aes(linetype = moment), colour = INK, linewidth = 1.4) +
    geom_point(size = 4.5, colour = INK) +
    label_text(aes(label = label_pct(rate)), vjust = -1.5, hjust = 1.1) +
    label_text(aes(label = str_wrap(moment, 14)), data = ends, hjust = 0, nudge_x = 0.12,
               fontface = "plain", lineheight = 0.9) +
    scale_linetype_manual(
      values = c("When booked" = "solid", "Still booked at four weeks" = "22")
    ) +
    scale_x_discrete(expand = expansion(add = c(0.4, 0.95))) +
    scale_y_continuous(labels = label_pct, limits = c(0, 0.65), expand = expansion(0)) +
    labs(x = "Days between booking and arrival", y = "Went on to cancel") +
    theme_deck() +
    theme(plot.background    = element_rect(fill = YELLOW, colour = NA),
          axis.text          = element_text(colour = INK),
          axis.title         = element_text(colour = INK),
          panel.grid.major.y = element_line(colour = "#dba21c", linewidth = 0.4))
}

#' Predicted against actual. A perfect model sits on the diagonal.
plot_calibration <- function(calibration) {
  ggplot(calibration, aes(predicted, actual)) +
    geom_abline(colour = MUTED, linetype = "44", linewidth = 0.6) +
    geom_point(size = 5, colour = COBALT) +
    annotate("text", x = 0.62, y = 0.55, label = "Perfect prediction", hjust = 0,
             family = "Deck", colour = MUTED, size = 5) +
    scale_x_continuous(labels = label_pct, breaks = seq(0, 1, 0.25)) +
    scale_y_continuous(labels = label_pct, breaks = seq(0, 1, 0.25)) +
    coord_cartesian(xlim = c(0, 0.95), ylim = c(0, 1)) +
    labs(x = "Predicted chance of cancelling", y = "Actually cancelled") +
    theme_deck()
}

#' How much cancelled value each way of ordering the call list reaches.
plot_capture <- function(curves, share) {
  at_share <- curves |>
    summarise(captured = captured_at(pick(contacted, captured), share), .by = order) |>
    mutate(order = fct_reorder(order, captured))

  ggplot(at_share, aes(captured, order, fill = order == "Room value")) +
    geom_col(width = 0.5) +
    geom_vline(xintercept = share, linetype = "42", colour = MUTED, linewidth = 0.7) +
    label_text(aes(label = label_pct(captured)), hjust = -0.25) +
    annotate("text", x = share, y = nlevels(at_share$order) + 0.5, label = "Picking at random",
             hjust = -0.04, family = "Deck", colour = MUTED, size = 5) +
    scale_fill_manual(values = c("TRUE" = COBALT, "FALSE" = PALE)) +
    scale_x_continuous(labels = label_pct, expand = expansion(c(0, 0.16))) +
    labs(x = "Cancelled room value reached", y = NULL) +
    theme_deck("x") +
    theme(axis.text.y = element_text(colour = INK, size = rel(1.05)))
}

#' Cancellation rate per channel with and without repeated rows.
plot_repeats <- function(comparison) {
  data <- mutate(comparison, channel = fct_reorder(channel, rate, max))
  ggplot(data, aes(rate, channel)) +
    geom_line(aes(group = channel), colour = PALE, linewidth = 2) +
    geom_point(aes(colour = rows), size = 5.5) +
    scale_colour_manual(values = c("All rows" = COBALT, "Without repeats" = OCHRE), name = NULL) +
    scale_x_continuous(labels = label_pct, limits = c(0, 0.65), breaks = seq(0, 0.6, 0.2)) +
    labs(x = "Cancelled", y = NULL) +
    theme_deck("x") +
    theme(legend.position = "top", legend.justification = "left",
          legend.text = element_text(size = rel(0.95)),
          axis.text.y = element_text(colour = INK, size = rel(1.05)))
}

save_figure <- function(plot, name, width = 7.4, height = 5, bg = "white", dir = "figures") {
  path <- file.path(dir, paste0(name, ".png"))
  ggsave(path, plot, device = ragg::agg_png, width = width, height = height, dpi = 220, bg = bg)
  path
}
