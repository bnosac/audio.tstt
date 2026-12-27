# Convert OpenAI Whisper models to the tstt format

The Python scripts in this folder convert Whisper models from Hugging Face to the `.tstt` format which can be used by the R package audio.tstt.

- `convert_whisper.py`: converts a Whisper model
- `convert_cohere.py`: contains functions which `convert_whisper.py` needs, keep both files in the same folder

Both are unchanged copies from `tools/` of [tstt v0.4.0](https://github.com/spelabs-ai/tstt/tree/v0.4.0/tools) (MIT license).

All Whisper models of OpenAI (tiny, base, small, medium, their English-only .en versions, large-v1, large-v2, large-v3 and large-v3-turbo) are already converted, e.g. `tstt("whisper-small")` downloads one of them. Use these scripts for other Whisper models with the same architecture, e.g. finetuned ones, or for another quantization.

## Install the requirements

Python 3.10 or later with numpy and torch

```sh
pip install numpy torch
```

## Convert a model

Find the folder with the scripts in R

```r
system.file(package = "audio.tstt", "convert")
```

Go to that folder in a terminal, download a model (needs git lfs) and convert it. Put the model and the converted file in a folder where you can write.

```sh
git clone https://huggingface.co/openai/whisper-small.en ~/whisper-small.en
python convert_whisper.py ~/whisper-small.en ~/whisper-small.en.q8.tstt --quant q8 --rowsums
```

- `--quant`: `q8` (int8, the default), `q4` (int4, smaller, add `--group 16` for all models except large-v3 and large-v3-turbo), `f16` or `f32` (no quantization, larger)
- `--rowsums`: also stores the row sums of the int8 weights, which are otherwise computed when loading the model on CPUs with AVX-VNNI or AVX-512

## Use the converted model in R

```r
library(audio.tstt)
model <- tstt("~/whisper-small.en.q8.tstt", threads = 4)
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio, threads = 4)
trans
```

## License of the models

A converted model keeps the license of the original model, see its page on Hugging Face: e.g. Apache-2.0 for openai/whisper-small, MIT for openai/whisper-large-v3-turbo.
