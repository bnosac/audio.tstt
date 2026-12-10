## CHANGES IN audio.tstt VERSION 0.1.1

- All examples are run, no more dontrun/donttest: they use the tiny model and the multilingual cohere_nano model, downloaded to tempdir()
- Added the Dutch sample inst/samples/fleurs-nl.wav from the FLEURS dataset (CC-BY-4.0) and an example in the README and in predict.tstt transcribing it
- More unit tests: transcription with several threads, chunked, from a numeric vector of samples and in Dutch with cohere_nano

## CHANGES IN audio.tstt VERSION 0.1

- Initial version based on tstt commit 80bf37cd3f38eb57f4d6ce142cf9ebc86f6988e4 (Wed Dec 9 2026)
  - src/tstt/kernels_x86_vnni.c: use intptr_t instead of long in the inline assembly as long is 32-bit on Windows
- Added function tstt to load a model, predict.tstt to transcribe audio and tstt_download_model to download pretrained models
