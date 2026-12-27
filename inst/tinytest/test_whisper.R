## Whisper models, offline: tinywhisper.q8.tstt is a 100 KB Whisper model with random weights, a window of 2 seconds
## and languages en/ja, generated with tests/mk_tiny_model.py of tstt v0.4.0.
## The transcripts are meaningless, these tests check the options, the errors and that results are reproducible
library(audio.tstt)
model <- tstt("tinywhisper.q8.tstt", threads = 1)
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
expect_inherits(model, "tstt")
expect_true(grepl("^whisper ", model$info))
expect_true(grepl("multilingual", model$info))

## Audio longer than the window of the model
trans <- predict(model, newdata = audio)
expect_inherits(trans, "tstt_transcription")
expect_true(is.character(trans$text) && length(trans$text) == 1)
expect_true(nchar(trans$text, type = "bytes") > 0)
expect_equal(trans$duration, 11, tolerance = 0.1)

## Same transcript for any number of threads, also in chunks
expect_identical(predict(model, newdata = audio, threads = 2)$text, trans$text)
expect_identical(predict(model, newdata = audio, threads = 4)$text, trans$text)
chunk1 <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 1, threads = 1)
chunk4 <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 1, threads = 4)
expect_identical(chunk4$text, chunk1$text)
## Chunks are never longer than the window of the model
expect_identical(predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 60)$text, trans$text)

## A numeric vector of samples gives the same transcript as the WAV file
wav     <- readBin(audio, what = "raw", n = file.size(audio))
start   <- grepRaw("data", wav) + 8
samples <- readBin(wav[start:length(wav)], what = "integer", size = 2,
                   n = (length(wav) - start + 1) / 2, endian = "little") / 32768
expect_identical(predict(model, newdata = samples)$text, trans$text)

## Language: one of the model or auto
expect_inherits(predict(model, newdata = audio, language = "en"), "tstt_transcription")
expect_inherits(predict(model, newdata = audio, language = "ja"), "tstt_transcription")
expect_error(predict(model, newdata = audio, language = "nl"), pattern = "Unsupported language")
expect_error(predict(model, newdata = audio, language = "english"), pattern = "Unsupported language")

## Type: language and type of a call are not kept for the next call
expect_inherits(predict(model, newdata = audio, language = "ja", type = "translate"), "tstt_transcription")
expect_identical(predict(model, newdata = audio)$text, trans$text)
expect_identical(predict(model, newdata = audio, type = "transcribe")$text, trans$text)
expect_error(predict(model, newdata = audio, type = "summarise"))

## The mode is only used by Cohere models
expect_identical(predict(model, newdata = audio, mode = "clean")$text, trans$text)

## No audio or less than 25 ms gives an empty transcript, missing values are an error
expect_identical(predict(model, newdata = numeric(0))$text, "")
expect_identical(predict(model, newdata = rep(0, 100))$text, "")
expect_error(predict(model, newdata = c(NA, rep(0, 16000))), pattern = "Transcription failed")

## A truncated model file gives an error
broken <- tempfile(fileext = ".tstt")
writeBin(readBin("tinywhisper.q8.tstt", what = "raw", n = 50000), broken)
expect_error(tstt(broken), pattern = "Failed to load tstt model")
file.remove(broken)

## A model name still works if the working directory has a folder with that name, e.g. a clone of the Hugging Face repository
folder <- tempfile()
dir.create(file.path(folder, "whisper-tiny"), recursive = TRUE)
invisible(file.copy("tinywhisper.q8.tstt", file.path(folder, "whisper-tiny.q8.tstt")))
oldwd <- setwd(folder)
model <- tstt("whisper-tiny", model_dir = folder)
setwd(oldwd)
expect_inherits(model, "tstt")
expect_equal(basename(model$file), "whisper-tiny.q8.tstt")
