# Convert OpenAI Whisper and NVIDIA Parakeet models to the tstt format

The Python scripts in this folder convert models from Hugging Face to the `.tstt` format which can be used by the R package audio.tstt.

- `convert_whisper.py`: converts a Whisper model
- `convert.py`: converts an NVIDIA NeMo model, e.g. Parakeet TDT 0.6B v2 or v3
- `convert_cohere.py` and `tstt_io.py`: contain functions which the other scripts need, keep all files in the same folder

These are unchanged copies from `tools/` of [tstt v0.5.0](https://github.com/spelabs-ai/tstt/tree/v0.5.0/tools) (MIT license).

All Whisper models of OpenAI (tiny, base, small, medium, their English-only .en versions, large-v1, large-v2, large-v3 and large-v3-turbo) are already converted, e.g. `tstt("whisper-small")` downloads one of them. Use these scripts for other Whisper models with the same architecture, e.g. finetuned ones, or for another quantization.

## Install the requirements

Python 3.10 or later with numpy and torch, and pyyaml for the NVIDIA models

```sh
pip install numpy torch pyyaml
```

## Convert a Whisper model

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

## Convert Parakeet TDT 0.6B

Both models are already converted, e.g. `tstt("parakeet-tdt-0.6b-v3")` downloads one of them. This is how it was done, use it for models with the same architecture. Download [v2](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2) (English) or [v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) (25 European languages), 2.5 GB, unpack it and convert it

```sh
mkdir parakeet-v3
curl -fL https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3/resolve/main/parakeet-tdt-0.6b-v3.nemo -o parakeet-v3.nemo
tar -xf parakeet-v3.nemo -C parakeet-v3
python -X utf8 convert.py parakeet-v3 parakeet-tdt-0.6b-v3.q8.tstt --quant q8 --fold-ln --tdt
```

- `-X utf8`: needed on Windows, where Python otherwise can not read the vocabulary of the model
- `--tdt`: required, these models only have a TDT head

## Use the converted model in R

```r
library(audio.tstt)
model <- tstt("~/whisper-small.en.q8.tstt", threads = 4)
audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
trans <- predict(model, newdata = audio, threads = 4)
trans
```

## License of the models

A converted model keeps the license of the original model, see its page on Hugging Face: e.g. Apache-2.0 for openai/whisper-small, MIT for openai/whisper-large-v3-turbo, CC-BY-4.0 for nvidia/parakeet-tdt-0.6b-v2 and v3.
