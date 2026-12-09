if(!at_home()){
  exit_file("Only run at home as this downloads a model")
}
library(audio.tstt)
path  <- tstt_download_model("tiny", model_dir = tempdir())
expect_false(path$download_failed)
model <- tstt(path)
expect_inherits(model, "tstt")

audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio)
expect_inherits(trans, "tstt_transcription")
expect_true(grepl("ask not what your country can do for you", trans$text))
