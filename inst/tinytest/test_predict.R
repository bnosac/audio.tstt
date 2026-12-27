if(!at_home()){
  exit_file("Only run at home as this downloads a model")
}
library(audio.tstt)
path  <- tstt_download_model("tiny", model_dir = tempdir())
expect_false(path$download_failed)
model <- tstt(path, threads = 2)
expect_inherits(model, "tstt")

## Transcribe a WAV file using several threads
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio, threads = 2)
expect_inherits(trans, "tstt_transcription")
expect_true(grepl("ask not what your country can do for you", trans$text))
expect_equal(trans$duration, 11, tolerance = 0.1)

## The transcript is the same for any number of threads
trans1 <- predict(model, newdata = audio, threads = 1)
trans4 <- predict(model, newdata = audio, threads = 4)
expect_identical(trans1$text, trans$text)
expect_identical(trans4$text, trans$text)

## Chunked transcription using several threads
trans <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 5, threads = 4)
expect_inherits(trans, "tstt_transcription")
expect_true(grepl("what you can do for your country", trans$text))

## A numeric vector of 16 kHz mono samples gives the same transcript as the WAV file
wav     <- readBin(audio, what = "raw", n = file.size(audio))
start   <- grepRaw("data", wav) + 8
samples <- readBin(wav[start:length(wav)], what = "integer", size = 2,
                   n = (length(wav) - start + 1) / 2, endian = "little")
samples <- samples / 32768
trans   <- predict(model, newdata = samples, threads = 2)
expect_identical(trans$text, trans1$text)
expect_equal(trans$n_samples, length(samples))

## The task is only used by Whisper models
trans   <- predict(model, newdata = audio, task = "translate")
expect_identical(trans$text, trans1$text)
expect_error(predict(model, newdata = audio, task = "unknown"))

## Errors
expect_error(predict(model, newdata = tempfile(fileext = ".wav")))
expect_error(predict(model, newdata = list(1, 2)))
file.remove(path$file_model)

## Dutch with the multilingual Cohere model using several threads
model <- tstt("cohere_nano", threads = 4, model_dir = tempdir())
expect_inherits(model, "tstt")
audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
trans <- predict(model, newdata = audio, language = "nl", threads = 4)
expect_inherits(trans, "tstt_transcription")
expect_true(grepl("georganiseerd door de keizer", trans$text))
expect_true(grepl("keizerlijke hof", trans$text))
file.remove(model$file)
