# Render a persisted example report into the package folder
suppressMessages(pkgload::load_all("."))

demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo)

html <- generate_report(
  disease = "Gastrointestinal haemorrhage",
  drugs = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  data = d,
  output_dir = ".",
  output_file = "example_report.html",
  author = "adrReport demo",
  quiet = TRUE
)
cat("REPORT:", html, "\n")
cat("EXISTS:", file.exists(html), "SIZE:", file.info(html)$size, "\n")
