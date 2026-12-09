library(audio)
download.file("https://github.com/jwijffels/example/raw/main/example.wav", "example.wav", mode = "wb")
model <- tstt("cohere_nano")
trans <- predict(model, newdata = "example.wav", language = "en")
trans
