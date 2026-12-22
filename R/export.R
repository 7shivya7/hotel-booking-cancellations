# Printing the slides to PDF with whichever Chrome is installed.

find_chrome <- function() {
  on_path  <- Sys.which(c("google-chrome", "chromium", "chromium-browser", "chrome"))
  usual    <- c(
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    file.path(Sys.getenv(c("ProgramFiles", "ProgramFiles(x86)")),
              "Google/Chrome/Application/chrome.exe")
  )
  found <- c(on_path[nzchar(on_path)], usual[file.exists(usual)])
  if (length(found)) unname(found[1]) else NULL
}

print_to_pdf <- function(html, pdf) {
  chrome <- find_chrome()
  if (is.null(chrome)) {
    message("Chrome not found, so I skipped the PDF. The HTML slides are ready.")
    return(invisible(NULL))
  }
  # Chrome refuses to run as root with its sandbox on, which is common in containers
  as_root   <- identical(Sys.info()[["effective_user"]], "root")
  quote_arg <- \(x) shQuote(x, type = if (.Platform$OS.type == "windows") "cmd" else "sh")
  full_path <- \(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  # Windows paths start with a drive letter, so the address needs its own slash
  address <- paste0("file://", sub("^([A-Za-z]:)", "/\\1", full_path(html)))

  started <- Sys.time()
  system2(chrome, c(
    "--headless", if (as_root) "--no-sandbox", "--no-pdf-header-footer",
    quote_arg(paste0("--print-to-pdf=", full_path(pdf))),
    quote_arg(address)
  ), stdout = FALSE, stderr = FALSE)

  # Chrome can fail without an error, which would leave the old PDF in place
  if (!file.exists(pdf) || file.mtime(pdf) < started - 1) stop("Chrome didn't write ", pdf)
  invisible(pdf)
}
