## These tests download models: run them only at home or on our own continuous integration, not on CRAN
if(!at_home() && !identical(Sys.getenv("TINYTEST_CI"), "yes")){
  exit_file("Only run at home or if environment variable TINYTEST_CI is 'yes' as this downloads models (1.3GB)")
}
library(audio.tstt)
## Models which are already in TRANSCRIBE_MODEL_DIR are used, otherwise they are downloaded
model_dir <- Sys.getenv("TRANSCRIBE_MODEL_DIR", unset = tempdir())
jfk    <- system.file(package = "audio.tstt", "samples", "jfk.wav")
fleurs <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")

for(x in c("parakeet-tdt-0.6b-v2", "parakeet-tdt-0.6b-v3")){
  model <- tstt(x, threads = 2, model_dir = model_dir)
  expect_true(grepl("head=tdt(pred=2x640", model$info, fixed = TRUE), info = x)
  ## English
  trans <- predict(model, newdata = jfk, threads = 2)
  expect_true(grepl("my fellow Americans, ask not what your country can do for you, ask what you can do for your country", trans$text), info = x)
  ## Same transcript for 1 thread
  expect_identical(predict(model, newdata = jfk, threads = 1)$text, trans$text, info = x)
  ## In chunks
  trans <- predict(model, newdata = jfk, chunk = TRUE, chunk_seconds = 5, threads = 2)
  expect_true(grepl("what you can do for your country", trans$text, ignore.case = TRUE), info = x)
}

## Dutch, only parakeet-tdt-0.6b-v3 is multilingual
trans <- predict(model, newdata = fleurs, threads = 2)
expect_true(grepl("van Japan werden georganiseerd door de keizer en waren alleen bedoeld voor hemzelf", trans$text))
expect_true(grepl("aan het keizerlijke hof", trans$text))
expect_identical(predict(model, newdata = fleurs, threads = 1)$text, trans$text)
