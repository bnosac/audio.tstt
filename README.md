# audio.tstt

**Offline speech-to-text in R**, using [tstt](https://github.com/spelabs-ai/tstt).

This repository contains an R package which is an Rcpp wrapper around the tstt library.

- :microphone: Transcribe 16 kHz WAV files or numeric audio vectors, fully offline
- :globe_with_meridians: English models from NVIDIA NeMo (Conformer-CTC and FastConformer TDT/CTC), plus the multilingual **Cohere Transcribe 2** model (14 languages)
- :zap: Fast on a normal CPU: tstt checks your CPU when it loads and uses its fastest instructions (AVX2, AVX-VNNI, NEON, ARMv8.2 dotprod/fp16)
- :package: No system dependencies: tstt is plain C99 and is compiled with the package

## Installation

For the *development* version of this package:

```r
remotes::install_github("bnosac/audio.tstt")
```

## Models

Give `tstt` the name of a pretrained model and the model is downloaded (int8 `.tstt` files from the [tstt releases](https://github.com/spelabs-ai/tstt/releases)).

| Name          | Language                  | Based on                                                                                         | Parameters | Size   | License    |
|---------------|---------------------------|--------------------------------------------------------------------------------------------------|-----------:|-------:|------------|
| `tiny`        | English                   | [nvidia/stt_en_conformer_ctc_small](https://huggingface.co/nvidia/stt_en_conformer_ctc_small)    | 13M        | 14 MB  | CC-BY-4.0  |
| `accurate`    | English                   | [nvidia/parakeet-tdt_ctc-110m](https://huggingface.co/nvidia/parakeet-tdt_ctc-110m)              | 114M       | 117 MB | CC-BY-4.0  |
| `cohere_nano` | Multilingual (14 languages) | [CohereLabs/cohere-transcribe-2.0-nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano) | 456M | 446 MB | Apache-2.0 |

The English models return lowercase text without punctuation. The Cohere model returns punctuated text.

```r
library(audio.tstt)
model <- tstt("tiny")
model <- tstt("accurate", threads = 4)
model <- tstt("cohere_nano", threads = 4)

## or download the model first and give its path
path  <- tstt_download_model("tiny", model_dir = getwd())
model <- tstt(path)
```

## Example

Transcribe 5 minutes of English audio with the multilingual Cohere model

```r
library(audio.tstt)
download.file("https://github.com/jwijffels/example/raw/main/example.wav", "example.wav", mode = "wb")
model <- tstt("cohere_nano")
trans <- predict(model, newdata = "example.wav", language = "en")
trans
```

```
tstt transcription of 300.2 seconds of audio (took 37.74 seconds)
Look at the picture. See the skull, the part of bone removed, ...
```

The result is a list. `trans$text` holds the transcript; `trans$duration` and `trans$timing` say how long the audio is and how long transcribing it took.

A short sample file comes with the package

```r
model <- tstt("tiny")
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio)
trans
```

```
tstt transcription of 11.0 seconds of audio (took 0.12 seconds)
and so my fellow americans ask not what your country can do for you ask what you can do for your country
```

## More options

```r
## Multilingual model: give the language as a 2-letter ISO code, or 'auto' to detect it
## mode = 'clean' leaves out fillers and repetitions, mode = 'verbatim' keeps them
trans <- predict(model, newdata = "example.wav", language = "en", mode = "clean")

## Use several threads (the transcript is the same for any number of threads)
trans <- predict(model, newdata = "example.wav", threads = 4)

## Long audio: split it at pauses into chunks which are transcribed in parallel
trans <- predict(model, newdata = "example.wav", chunk = TRUE, threads = 4)

## A numeric vector of 16 kHz mono samples in [-1, 1] also works
trans <- predict(model, newdata = samples)
```

## Audio format

The audio needs to be a 16 kHz WAV file (PCM16 or float32, mono or stereo) or a numeric vector of 16 kHz mono samples. 
If your audio has another format, convert it with R package [av](https://cran.r-project.org/package=av).

```r
library(av)
av_audio_convert("audio.mp3", output = "output.wav", format = "wav", sample_rate = 16000, channels = 1)
trans <- predict(model, newdata = "output.wav")
```

## Licenses

- The R package and the tstt code are MIT licensed, see LICENSE.note
- The models have their own license: CC-BY-4.0 for the NVIDIA models (`tiny`, `accurate`), Apache-2.0 for the Cohere model (`cohere_nano`)

## Support in text mining

Need support in text mining?
Contact BNOSAC: http://www.bnosac.be
