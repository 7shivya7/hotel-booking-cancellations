# Printing the slides to PDF with whichever Chrome is installed.

find_chrome <- function() {
  on_path  <- Sys.which(c("google-chrome", "chromium", "chromium-browser", "chrome"))
  mac_path <- "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  found <- c(on_path[nzchar(on_path)], mac_path[file.exists(mac_path)])
  if (length(found)) unname(found[1]) else NULL
}

print_to_pdf <- function(html, pdf) {
  chrome <- find_chrome()
  if (is.null(chrome)) {
    message("Chrome not found, so I skipped the PDF. The HTML slides are ready.")
    return(invisible(NULL))
  }
  # Chrome refuses to run as root with its sandbox on, which is common in containers
  as_root <- identical(Sys.info()[["effective_user"]], "root")
  system2(chrome, c(
    "--headless", if (as_root) "--no-sandbox", "--no-pdf-header-footer",
    paste0("--print-to-pdf=", shQuote(normalizePath(pdf, mustWork = FALSE))),
    shQuote(paste0("file://", normalizePath(html)))
  ), stdout = FALSE, stderr = FALSE)
  invisible(pdf)
}
