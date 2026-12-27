## Parakeet TDT 0.6B architecture, offline: tinyparakeet.q8.tstt is a tiny model with random weights, 128 mel bins,
## a 2-layer prediction LSTM and no CTC head, generated with tests/mk_tiny_model.py of tstt v0.5.0 (tinytdt2.q8.tstt).
## The transcripts are meaningless, these tests check that the model loads and that results are reproducible
library(audio.tstt)
model <- tstt("tinyparakeet.q8.tstt", threads = 1)
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
expect_inherits(model, "tstt")
expect_true(grepl("^fastconformer ", model$info))
expect_true(grepl("head=tdt(pred=2x", model$info, fixed = TRUE))

trans <- predict(model, newdata = audio)
expect_inherits(trans, "tstt_transcription")
expect_true(nchar(trans$text, type = "bytes") > 0)
expect_true(validUTF8(trans$text))
expect_equal(trans$duration, 11, tolerance = 0.1)

## Same transcript for 1 and 2 threads, also in chunks
expect_identical(predict(model, newdata = audio, threads = 2)$text, trans$text)
chunk1 <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 5, threads = 1)
chunk2 <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 5, threads = 2)
expect_identical(chunk2$text, chunk1$text)

## The type is only used by Whisper models
expect_identical(predict(model, newdata = audio, type = "translate")$text, trans$text)

## A truncated model file gives an error
broken <- tempfile(fileext = ".tstt")
size   <- file.size("tinyparakeet.q8.tstt")
writeBin(readBin("tinyparakeet.q8.tstt", what = "raw", n = size %/% 2), broken)
expect_error(tstt(broken), pattern = "Failed to load tstt model")
file.remove(broken)
