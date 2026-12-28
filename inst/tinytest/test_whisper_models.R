## These tests download models: run them only at home or on our own continuous integration, not on CRAN
if(!at_home() && !identical(Sys.getenv("TINYTEST_CI"), "yes")){
  exit_file("Only run at home or if environment variable TINYTEST_CI is 'yes' as this downloads models (0.8GB)")
}
library(audio.tstt)
## Models which are already in TRANSCRIBE_MODEL_DIR are used, otherwise they are downloaded
model_dir <- Sys.getenv("TRANSCRIBE_MODEL_DIR", unset = tempdir())
jfk    <- system.file(package = "audio.tstt", "samples", "jfk.wav")
fleurs <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")

## Multilingual models
for(x in c("whisper-base", "whisper-small")){
  model <- tstt(x, threads = 2, model_dir = model_dir)
  ## English, language given or detected
  trans <- predict(model, newdata = jfk, language = "en", threads = 2)
  expect_true(grepl("ask not what your country can do for you", trans$text, ignore.case = TRUE))
  expect_true(grepl("what you can do for your country", trans$text, ignore.case = TRUE))
  expect_identical(predict(model, newdata = jfk, threads = 2)$text, trans$text)
  expect_identical(predict(model, newdata = jfk, language = "en", threads = 1)$text, trans$text)
  ## Dutch, language given or detected
  trans <- predict(model, newdata = fleurs, language = "nl", threads = 2)
  expect_true(grepl("De eerste", trans$text))
  expect_identical(predict(model, newdata = fleurs, threads = 2)$text, trans$text)
  ## Dutch speech to English text
  english <- predict(model, newdata = fleurs, language = "nl", type = "translate", threads = 2)
  expect_true(grepl("The first", english$text))
  ## In chunks
  trans <- predict(model, newdata = jfk, language = "en", chunk = TRUE, chunk_seconds = 5, threads = 2)
  expect_true(grepl("what you can do for your country", trans$text, ignore.case = TRUE))
}

## English-only models
for(x in c("whisper-tiny.en", "whisper-base.en", "whisper-small.en")){
  model <- tstt(x, threads = 2, model_dir = model_dir)
  expect_false(grepl("multilingual", model$info), info = x)
  trans <- predict(model, newdata = jfk, threads = 2)
  expect_true(grepl("ask not what your country can do for you", trans$text, ignore.case = TRUE), info = x)
  expect_true(grepl("ask what you can do for your country", trans$text, ignore.case = TRUE), info = x)
  expect_identical(predict(model, newdata = jfk, language = "en", threads = 2)$text, trans$text, info = x)
  ## English-only models have no other languages and do not translate
  expect_error(predict(model, newdata = fleurs, language = "nl"), pattern = "Unsupported language", info = x)
  expect_error(predict(model, newdata = fleurs, type = "translate"), pattern = "can not translate", info = x)
}

## Tiny multilingual model
model <- tstt("whisper-tiny", threads = 2, model_dir = model_dir)
trans <- predict(model, newdata = jfk, threads = 2)
expect_true(grepl("ask not what your country can do for you", trans$text, ignore.case = TRUE))
