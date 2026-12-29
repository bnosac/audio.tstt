# audio.tstt <img src="tools/sticker-audio-tstt.png" align="right" height="139" alt="audio.tstt sticker"/>

**Offline speech-to-text in R**, using [tstt](https://github.com/spelabs-ai/tstt).

This repository contains an R package which is an Rcpp wrapper around the tstt library.

<img src="tools/logo-audio-tstt-x100.png" align="left" alt="audio.tstt logo" style="margin-right: 15px"/>

- :microphone: Transcribe 16 kHz WAV files or numeric audio vectors, fully offline
- :globe_with_meridians: English models from NVIDIA NeMo (Conformer-CTC and FastConformer TDT/CTC), **Parakeet TDT 0.6B** (v2 English, v3 25 European languages), plus the multilingual **Cohere Transcribe 2** model (14 languages) and **OpenAI Whisper** models (99 languages)
- :zap: Fast on a normal CPU: tstt checks your CPU when it loads and uses its fastest instructions (AVX2, AVX-VNNI, AVX-512, NEON, ARMv8.2 dotprod/fp16)
- :package: No system dependencies: tstt is plain C99 and is compiled with the package
- :balance_scale: MIT licensed (the models have their own license, see [Models](#models))

<br clear="left"/>

## Installation

```r
install.packages("audio.tstt")
```

For the *development* version of this package:

```r
# install from GitHub
remotes::install_github("bnosac/audio.tstt")
# install from r-universe
install.packages("audio.tstt", repos = c("https://bnosac.r-universe.dev", "https://cloud.r-project.org"))
```

## Models

Give `tstt` the name of a pretrained model and the model is downloaded (int8 `.tstt` files from [Hugging Face](https://huggingface.co/bnosac/audio.tstt)).

| Name          | Language                  | Based on                                                                                         | Parameters | Size   | License    |
|---------------|---------------------------|--------------------------------------------------------------------------------------------------|-----------:|-------:|------------|
| `tiny`        | English                   | [nvidia/stt_en_conformer_ctc_small](https://huggingface.co/nvidia/stt_en_conformer_ctc_small)    | 13M        | 14 MB  | CC-BY-4.0  |
| `accurate`    | English                   | [nvidia/parakeet-tdt_ctc-110m](https://huggingface.co/nvidia/parakeet-tdt_ctc-110m)              | 114M       | 117 MB | CC-BY-4.0  |
| `parakeet-tdt-0.6b-v2` | English | [nvidia/parakeet-tdt-0.6b-v2](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2) | 600M | 623 MB | CC-BY-4.0 |
| `parakeet-tdt-0.6b-v3` | Multilingual (25 European languages) | [nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) | 600M | 646 MB | CC-BY-4.0 |
| `cohere_nano` | Multilingual (14 languages) | [CohereLabs/cohere-transcribe-2.0-nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano) | 456M | 446 MB | Apache-2.0 |
| `whisper-tiny` | Multilingual (99 languages) | [openai/whisper-tiny](https://huggingface.co/openai/whisper-tiny) | 38M | 41 MB | Apache-2.0 |
| `whisper-tiny.en` | English | [openai/whisper-tiny.en](https://huggingface.co/openai/whisper-tiny.en) | 38M | 41 MB | Apache-2.0 |
| `whisper-base` | Multilingual (99 languages) | [openai/whisper-base](https://huggingface.co/openai/whisper-base) | 73M | 77 MB | Apache-2.0 |
| `whisper-base.en` | English | [openai/whisper-base.en](https://huggingface.co/openai/whisper-base.en) | 73M | 77 MB | Apache-2.0 |
| `whisper-small` | Multilingual (99 languages) | [openai/whisper-small](https://huggingface.co/openai/whisper-small) | 242M | 250 MB | Apache-2.0 |
| `whisper-small.en` | English | [openai/whisper-small.en](https://huggingface.co/openai/whisper-small.en) | 242M | 250 MB | Apache-2.0 |
| `whisper-medium` | Multilingual (99 languages) | [openai/whisper-medium](https://huggingface.co/openai/whisper-medium) | 764M | 777 MB | Apache-2.0 |
| `whisper-medium.en` | English | [openai/whisper-medium.en](https://huggingface.co/openai/whisper-medium.en) | 764M | 777 MB | Apache-2.0 |
| `whisper-large-v1` | Multilingual (99 languages) | [openai/whisper-large](https://huggingface.co/openai/whisper-large) | 1543M | 1.6 GB | Apache-2.0 |
| `whisper-large-v2` | Multilingual (99 languages) | [openai/whisper-large-v2](https://huggingface.co/openai/whisper-large-v2) | 1543M | 1.6 GB | Apache-2.0 |
| `whisper-large-v3` | Multilingual (100 languages) | [openai/whisper-large-v3](https://huggingface.co/openai/whisper-large-v3) | 1544M | 1.6 GB | Apache-2.0 |
| `whisper-large-v3-turbo` | Multilingual (100 languages) | [openai/whisper-large-v3-turbo](https://huggingface.co/openai/whisper-large-v3-turbo) | 809M | 823 MB | MIT |

The model `tiny` returns lowercase text without punctuation. The other models return punctuated text.

```r
library(audio.tstt)
model <- tstt("tiny")
model <- tstt("accurate", threads = 4)
model <- tstt("cohere_nano", threads = 4)

## or download the model first and give its path
path  <- tstt_download_model("tiny", model_dir = getwd())
model <- tstt(path)
```

### Whisper models

OpenAI Whisper models transcribe 99 languages and can translate speech to English text.

```r
library(audio.tstt)
model <- tstt("whisper-small", threads = 4)

## English
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio, language = "en", threads = 4)
trans$text
```

```
And so my fellow Americans, ask not what your country can do for you, ask what you can do for your country.
```

Transcribe Dutch, or translate the Dutch speech to English with `type = "translate"`. Without `language`, Whisper detects the language.

```r
audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
trans <- predict(model, newdata = audio, language = "nl", type = "transcribe", threads = 4)
trans$text
trans <- predict(model, newdata = audio, language = "nl", type = "translate", threads = 4)
trans$text
```

```
De eerste kerst op bloedse feesten van Japan werden georganiseerd door de kijzer en waren alleen bedoeld voor hemzelf en andere elkusterkraden en keizelijke hof.
The first Christmas party of Japan was organized by the Kaiser and were meant only for himself and other aristocrats and the Kaiser's court.
```

Larger models make fewer mistakes. Audio longer than 30 seconds is always split at pauses, use `chunk_seconds` for shorter chunks

```r
trans <- predict(model, newdata = "example.wav", language = "en", chunk = TRUE, chunk_seconds = 15, threads = 4)
```

The English-only models (`.en`) only do English and can not translate. `whisper-large-v3-turbo` was not trained to translate either: it returns text in the language of the audio. Use `whisper-medium` or `whisper-large-v3` for the best translations.

All models of OpenAI in the table are already converted. Other Whisper models with the same architecture on Hugging Face, e.g. finetuned ones, can be converted with the Python scripts in the package, see [inst/convert/README.md](inst/convert/README.md).

### Parakeet TDT 0.6B models

NVIDIA [parakeet-tdt-0.6b-v2](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2) (English) and [parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) (25 European languages, detected automatically) return punctuated text.

```r
model <- tstt("parakeet-tdt-0.6b-v3", threads = 4)
audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
trans <- predict(model, newdata = audio, threads = 4)
trans$text
```

```
De eerste Kersenbloesemfeesten van Japan werden georganiseerd door de keizer en waren alleen bedoeld voor hemzelf en andere aristokraten aan het keizerlijke hof.
```

These models do not use the arguments `language` and `type`.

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
Look at the picture. See the skull, the part of bone removed, the Master Race Frankenstein radio controls, the Brain
Thoughts Broadcasting Radio, the Eyesight Television, the Frankenstein Earphone Radio, the Threshold Brainwash Radio,
the latest new skull reforming to contain all Frankenstein controls, even in thin skulls of white pedigree males.
Visible Frankenstein controls, the synthetic nerve radio directional antenna loop. Make copies for yourself. There is
no escape from this worst gangster police state using all of the deadly gangster Frankenstein controls. In 1965, CIA
gangster police. Beat me bloody, drag me in chains from Kennedy, New York Airport. Since then, I hide in forced,
jobless poverty, isolated, alone, in this low, deadly nigger town old house. The brazen, deadly gangster police and
nigger puppet underlings spray me with poison nerve gas from automobile exhausts and even lawnmowers. Deadly assaults,
even in my yard, with knives, even bricks and stones, even deadly touch tavern or electric shock flashlights, even
remote, electronically controlled, around corners projection of deadly touch tarantulas fighters, or even bloody murder
accidents to shut me up forever with a sneak, undetectable extermination, even with trained parroting puppet assassins.
In maximum security, insanity prison for writing these unforgivable truths until my undetectable extermination. I,
Francis E. Deck, Esquire, 29 Maple Avenue, Hempstead, New York, I stand alone against your mad, deadly, worldwide
conspiratorial gangster computer god communism with wall to wall, deadly gangster protection. Lifelong sworn
conspirators murder, incorporated organized crime. The police and judges, the deadly sneak parroting puppet gangsters
using all the gangster deadly Frankenstein controls. These hangman rope sneak deadly gangsters, the judges and the
police trick, trap, rob, wreck, butcher, and murder the people that keep them terrorized in gangster Frankenstein
earphone radio slavery for the communist gangster government. And con artist, parroting puppet, gangster, playboy, scum
on top. The secret work of all police in order to maintain a communist closed society. The same worldwide mad, deadly
communist gangster computer god that controls you as a terrorized gangster Frankenstein earphone radio slave. Parroting
puppet, you are a terrorized member of the master race worldwide. Four billion eyesight television camera guinea pig
communist gangster computer god master race. You're living thinking mad deadly worldwide communist gangster computer
god secret overall plan worldwide living death Frankenstein slavery to explore and control the entire universe with the
endless stairway to the stars, namely the man made inside out planets with nucleonic powered speeds much faster than
the speed of light. Look up and see the gangster computer god concocted new fake starry sky, the worldwide completely
controlled deadly degenerative climate and atmosphere through the new world round translucent exotic gaseous envelope,
which the worldwide communist gangster computer god manipulates through countless exactly positioned satellites, the
new fake. Phony stars in the synthetic sky for ages before Frankenstein controls. Apoidic niggers interbredable with
apes had no alphabet, not even numerals. Slavery conspiracy over 300 years ago. Ideally, tiny brained apoidic nigger
gangster government eyesight TV gangster spy cameras, computer god New World Order degeneration. With gifted with all
gangster Frankenstein controls, nigger deadly gangster parroting puppets or nigger brain programmed robots, deadly ape
Frankenstein machines, degenerative disease to eternal Frankenstein slavery. Overall plan through one world communism,
top secret code word, meaning worldwide absolutely helpless and hopeless, simple language, mongrel, mulatto, a poetic
niggers. Worldwide systematic instant plastic surgery, butchery, murder, fake aging, so all people are dead or useless
by age 70. Done at night to you as a Frankenstein slave, parroting puppet gangster slave. Now even you know I am a
menace to your worldwide mad, deadly, communist gangster computer god. Therefore, I must go to extermination. Before I
am exterminated by this gangster, computer god, content controlled, worst mongrel, organized crime, murder
incorporated, gangster communist government, I hand you the secrets to save the entire human race and the entire...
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

For other languages, use the multilingual `cohere_nano` model. The package also comes with a Dutch sample from the FLEURS dataset

```r
model <- tstt("cohere_nano", threads = 4)
audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
trans <- predict(model, newdata = audio, language = "nl", threads = 4)
trans
```

```
tstt transcription of 14.6 seconds of audio (took 0.32 seconds)
De eerste kerstboezenfeesten van Japan werden georganiseerd door de keizer en waren alleen bedoeld voor hemzelf en andere aristocraten aan het keizerlijke hof.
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

## Related R packages

Speech-to-text

- [audio.whisper](https://github.com/bnosac/audio.whisper): speech-to-text with OpenAI's Whisper models (whisper.cpp), which can also translate to English and give timestamps for each segment
- [audio.cohere](https://github.com/bnosac/audio.cohere): speech-to-text with the Cohere Transcribe 2 models, optionally with word timestamps
- [audio.transcribe](https://github.com/bnosac/audio.transcribe): speech-to-text with transcribe.cpp, which runs many model families in GGUF format (Whisper, Parakeet, Canary, Cohere Transcribe, Voxtral, ...) on CPU or GPU

Voice activity detection: find the parts of the audio where someone speaks

- [audio.vadsilero](https://github.com/bnosac/audio.vadsilero): with the Silero model
- [audio.vadwebrtc](https://github.com/bnosac/audio.vadwebrtc): with the Gaussian Mixture Model of the webrtc toolkit

Convert, play and record audio

- [audio.opus](https://github.com/bnosac/audio.opus): encode, inspect and decode audio in the Opus format and convert it to WAV
- [wavesurfer](https://github.com/bnosac/wavesurfer): interactive audio player, visualizer and recorder for Shiny and R Markdown

## Licenses

- The R package and the tstt code are MIT licensed, see LICENSE.note
- The models have their own license: CC-BY-4.0 for the NVIDIA models (`tiny`, `accurate`, `parakeet-tdt-0.6b-v2`, `parakeet-tdt-0.6b-v3`), Apache-2.0 for the Cohere model (`cohere_nano`) and the Whisper models (all `whisper-*` models except `whisper-large-v3-turbo`), MIT for `whisper-large-v3-turbo`

## Support in text mining

Need support in text mining?
Contact BNOSAC: http://www.bnosac.be
