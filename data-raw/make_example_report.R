# Render a persisted example report into the package folder
suppressMessages(pkgload::load_all("C:/Users/lucas/OneDrive/faersReport"))

demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)

html <- generate_report(
  disease = "Gastrointestinal haemorrhage",
  drugs = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  data = d,
  output_dir = "C:/Users/lucas/OneDrive/faersReport",
  output_file = "example_report.html",
  author = "faersReport demo",
  quiet = TRUE
)
cat("REPORT:", html, "\n")
cat("EXISTS:", file.exists(html), "SIZE:", file.info(html)$size, "\n")
