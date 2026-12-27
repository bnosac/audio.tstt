if(!at_home()){
  exit_file("Only run at home as this downloads models (7.1GB)")
}
library(audio.tstt)
## Bigger Whisper models: whisper-medium and whisper-medium.en (777MB), whisper-large-v3-turbo (823MB)
## and whisper-large-v1, whisper-large-v2 and whisper-large-v3 (1.6GB)
## Models which are already in TRANSCRIBE_MODEL_DIR are used, otherwise they are downloaded
model_dir <- Sys.getenv("TRANSCRIBE_MODEL_DIR", unset = tempdir())
jfk    <- system.file(package = "audio.tstt", "samples", "jfk.wav")
fleurs <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")

## Multilingual models
for(x in c("whisper-medium", "whisper-large-v3-turbo", "whisper-large-v1", "whisper-large-v2", "whisper-large-v3")){
  model <- tstt(x, threads = 4, model_dir = model_dir)
  expect_true(grepl("multilingual", model$info), info = x)
  ## English, language given or detected
  trans <- predict(model, newdata = jfk, language = "en", threads = 4)
  expect_true(grepl("my fellow Americans, ask not what your country can do for you, ask what you can do for your country", trans$text), info = x)
  expect_identical(predict(model, newdata = jfk, threads = 4)$text, trans$text, info = x)
  ## Dutch, language given or detected
  trans <- predict(model, newdata = fleurs, language = "nl", threads = 4)
  expect_true(grepl("De eerste kerst.*feesten van Japan werden georganiseerd door de keizer", trans$text), info = x)
  expect_true(grepl("alleen bedoeld voor hemzelf", trans$text), info = x)
  expect_identical(predict(model, newdata = fleurs, threads = 4)$text, trans$text, info = x)
  ## Same transcript for another number of threads
  expect_identical(predict(model, newdata = fleurs, language = "nl", threads = 2)$text, trans$text, info = x)
  ## Dutch speech to English text, whisper-large-v3-turbo was not trained to translate
  if(x != "whisper-large-v3-turbo"){
    english <- predict(model, newdata = fleurs, language = "nl", type = "translate", threads = 4)
    expect_true(grepl("The first Christmas", english$text), info = x)
    expect_true(grepl("emperor", english$text, ignore.case = TRUE), info = x)
    expect_true(grepl("at the imperial court", english$text, ignore.case = TRUE), info = x)
  }
  ## In chunks
  trans <- predict(model, newdata = jfk, language = "en", chunk = TRUE, chunk_seconds = 5, threads = 4)
  expect_true(grepl("what you can do for your country", trans$text, ignore.case = TRUE), info = x)
  rm(model)
  invisible(gc())
}

## English-only model
model <- tstt("whisper-medium.en", threads = 4, model_dir = model_dir)
expect_false(grepl("multilingual", model$info))
trans <- predict(model, newdata = jfk, threads = 4)
expect_true(grepl("my fellow Americans, ask not what your country can do for you, ask what you can do for your country", trans$text))
expect_identical(predict(model, newdata = jfk, language = "en", threads = 4)$text, trans$text)
expect_error(predict(model, newdata = fleurs, language = "nl"), pattern = "Unsupported language")
expect_error(predict(model, newdata = fleurs, type = "translate"), pattern = "can not translate")
