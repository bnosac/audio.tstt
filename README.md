# audio.tstt

This repository contains an R package which is an Rcpp wrapper around the [tstt](https://github.com/spelabs-ai/tstt) library.

- tstt is a dependency-free C99 offline speech-to-text engine
- It runs NVIDIA NeMo Conformer-CTC and FastConformer hybrid TDT/CTC models (English) as well as Cohere Transcribe 2 (14 languages)
- The SIMD kernels (AVX2, AVX-VNNI, NEON, ARMv8.2 dotprod/fp16) are selected at runtime based on your CPU

### Installation

For the *development* version of this package:

```r
remotes::install_github("bnosac/audio.tstt")
```

### Example

**Load the model** either by providing the full path to the model or by specifying the name of a pretrained model which will be downloaded

- The following models are available: tiny (English, 14MB), accurate (English, 117MB), cohere_nano (multilingual, 446MB)
- Models are int8 quantised files in `.tstt` format, downloaded from the [tstt releases](https://github.com/spelabs-ai/tstt/releases)

```r
library(audio.tstt)
model <- tstt("tiny")
model <- tstt("accurate", threads = 4)
model <- tstt("cohere_nano", threads = 4)

path  <- tstt_download_model("tiny")
model <- tstt(path)
```

**Transcribe** a 16 kHz WAV file

```r
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio)
trans
trans$text

## Multilingual model: set the language or let it detect the language
model <- tstt("cohere_nano", threads = 4)
trans <- predict(model, newdata = audio, language = "en", mode = "clean", threads = 4)

## Long audio: split at pauses in chunks
trans <- predict(model, newdata = audio, chunk = TRUE, threads = 4)
```

The audio needs to be a 16 kHz WAV file (PCM16 or float32, mono or stereo) or a numeric vector of 16 kHz mono samples in [-1, 1]. 
If you have audio in another format, use R package [av](https://cran.r-project.org/package=av) to convert it.

```r
library(av)
av_audio_convert("audio.mp3", output = "output.wav", format = "wav", sample_rate = 16000, channels = 1)
trans <- predict(model, newdata = "output.wav")
```

### Licenses

- The R package and the tstt code are MIT licensed, see LICENSE.note
- The models have their own license: CC-BY-4.0 for the NVIDIA models (tiny, accurate), Apache-2.0 for the Cohere model

## Support in text mining

Need support in text mining?
Contact BNOSAC: http://www.bnosac.be
