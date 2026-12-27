#' @title Automatic Speech Recognition using tstt
#' @description Load a 'tstt' speech-to-text model.
#' Models are files in the '.tstt' format, which can be downloaded with \code{\link{tstt_download_model}}.
#' Other OpenAI Whisper models can be converted from Hugging Face to the '.tstt' format with the Python script
#' \code{system.file(package = "audio.tstt", "convert", "convert_whisper.py")}, pass the path to the converted file as \code{x}.
#' @param x the path to a model in '.tstt' format, an object returned by \code{\link{tstt_download_model}} or a character string with
#' the name of the model which can be passed on to \code{\link{tstt_download_model}}
#' @param threads the number of threads to use. Defaults to 1.
#' @param flags integer with expert load flags of tstt (bitmask of the TSTT_FLAG_* values in tstt.h). Defaults to 0, which is the recommended setting.
#' E.g. use \code{flags = 1024L} (TSTT_FLAG_NO_STYLE_GUARD) to turn off the punctuation guard of the Cohere models and get the plain greedy output of the model.
#' @param ... further arguments passed on to \code{\link{tstt_download_model}} in case \code{x} is the name of a model, e.g. \code{model_dir}
#' @return an object of class \code{tstt} which is a list with elements file, model (an external pointer to the loaded model) and info
#' @export
#' @seealso \code{\link{predict.tstt}}, \code{\link{tstt_download_model}}
#' @examples
#' ## Load a model by name, it is downloaded if it is not in model_dir yet
#' model <- tstt("tiny", model_dir = tempdir())
#' model
#' model$info
#'
#' ## Load a model downloaded with tstt_download_model
#' path  <- tstt_download_model("tiny", model_dir = tempdir())
#' model <- tstt(path, threads = 1)
#' model
#'
#' ## Load a model from the path of the file
#' model <- tstt(path$file_model)
#' model
#'
#' ## Clean up
#' file.remove(path$file_model)
#'
#' ## Load an OpenAI Whisper model
#' model <- tstt("whisper-tiny", model_dir = tempdir())
#' model
#' file.remove(model$file)
tstt <- function(x = "tiny", threads = 1L, flags = 0L, ...){
  if(inherits(x, "tstt_download")){
    x <- x$file_model
  }
  if(!file.exists(x) || dir.exists(x)){
    dl <- tstt_download_model(x, ...)
    if(dl$download_failed){
      stop(sprintf("Download of tstt model '%s' failed: %s", x, dl$download_message))
    }
    x <- dl$file_model
  }
  x     <- path.expand(x)
  model <- tstt_load_model(x, flags = as.integer(flags), threads = as.integer(threads))
  out <- list(file = x, model = model, info = tstt_model_info(model))
  class(out) <- "tstt"
  out
}

#' @export
print.tstt <- function(x, ...){
  cat("tstt speech-to-text model", sep = "\n")
  cat(sprintf("  - file: %s", x$file), sep = "\n")
  cat(sprintf("  - info: %s", x$info), sep = "\n")
  invisible(x)
}

#' @title Transcribe audio files using a tstt model
#' @description Automatic Speech Recognition using a tstt model on 16 kHz WAV files
#' @param object a \code{tstt} object as returned by \code{\link{tstt}}
#' @param newdata either the path to a 16 kHz PCM16 or float32 WAV file (mono or stereo, stereo is averaged)
#' or a numeric vector with mono audio samples in the range [-1, 1] at a sample rate of 16 kHz
#' @param language the language of the audio, only used by the multilingual Cohere and Whisper models. Either a 2-letter ISO code or 'auto' for automatic language detection. Defaults to 'auto'.
#' @param mode either 'verbatim' (keeping fillers/repetitions) or 'clean'. Only used by the multilingual Cohere models. Defaults to 'verbatim'.
#' @param chunk logical indicating to split long audio at pauses in chunks of at most \code{chunk_seconds} seconds. Defaults to \code{FALSE}.
#' @param chunk_seconds the maximum number of seconds of each chunk if \code{chunk} is \code{TRUE}. Defaults to 0 meaning 20 seconds (30 seconds for Cohere and Whisper models).
#' @param threads the number of threads to use. Defaults to 1.
#' @param type either 'transcribe' (text in the language of the audio) or 'translate' (translate the speech to English text). Only used by the Whisper models,
#' English-only Whisper models can not translate and whisper-large-v3-turbo was not trained to do so. Defaults to 'transcribe'.\cr
#' Use 'language' to only detect the language of the audio, without transcribing it. This requires a multilingual Whisper model and does not use
#' the arguments \code{language} and \code{mode}. The language is detected on the first 30 seconds of the audio or,
#' if \code{chunk} is \code{TRUE}, on each chunk. Detection is less reliable on chunks of only a few seconds.
#' @param ... not used
#' @return an object of class \code{tstt_transcription} which is a list with elements
#' \itemize{
#' \item{text: the transcription}
#' \item{n_samples: the number of audio samples}
#' \item{duration: the duration of the audio in seconds}
#' \item{timing: a list with elements start, end and duration indicating how long the transcription took}
#' }
#' For \code{type = "language"}, an object of class \code{tstt_language} which is a list with elements n_samples, duration and timing as above and
#' \itemize{
#' \item{language: the code of the most probable language, one for each chunk if \code{chunk} is \code{TRUE}. \code{NA} if there is less than 25 milliseconds of audio}
#' \item{probabilities: a data.frame with columns chunk, start, end (the part of the audio in seconds), language and probability,
#' with for each chunk all languages of the model, the most probable one first}
#' }
#' @export
#' @seealso \code{\link{tstt}}
#' @examples
#' model <- tstt("tiny", model_dir = tempdir())
#' audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
#'
#' ## Transcribe a 16 kHz WAV file
#' trans <- predict(model, newdata = audio)
#' trans
#' trans$text
#' trans$duration
#' trans$timing$duration
#'
#' ## Split the audio at pauses in chunks of at most 5 seconds
#' trans <- predict(model, newdata = audio, chunk = TRUE, chunk_seconds = 5)
#' trans
#'
#' ## Transcribe a numeric vector of 16 kHz mono audio samples in the range [-1, 1]
#' wav     <- readBin(audio, what = "raw", n = file.size(audio))
#' start   <- grepRaw("data", wav) + 8
#' samples <- readBin(wav[start:length(wav)], what = "integer", size = 2,
#'                    n = (length(wav) - start + 1) / 2, endian = "little")
#' samples <- samples / 32768
#' trans   <- predict(model, newdata = samples)
#' trans
#'
#' ## Clean up
#' file.remove(model$file)
#'
#' ## Transcribe Dutch audio with the multilingual Cohere model (446MB)
#' model <- tstt("cohere_nano", threads = 1, model_dir = tempdir())
#' audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
#' trans <- predict(model, newdata = audio, language = "nl", threads = 1)
#' trans
#' file.remove(model$file)
#'
#' ## Transcribe with an OpenAI Whisper model (77MB)
#' model <- tstt("whisper-base", threads = 1, model_dir = tempdir())
#' audio <- system.file(package = "audio.tstt", "samples", "jfk.wav")
#' trans <- predict(model, newdata = audio, language = "en")
#' trans
#' ## Split the audio at pauses in chunks of at most 5 seconds
#' trans <- predict(model, newdata = audio, language = "en", chunk = TRUE, chunk_seconds = 5)
#' trans
#' ## Detect the language of the audio or provide it
#' audio <- system.file(package = "audio.tstt", "samples", "fleurs-nl.wav")
#' trans <- predict(model, newdata = audio)
#' trans
#' trans <- predict(model, newdata = audio, language = "nl", type = "transcribe")
#' trans
#' ## Translate the Dutch speech to English text
#' trans <- predict(model, newdata = audio, language = "nl", type = "translate")
#' trans
#' ## Only detect the language, on the first 30 seconds or on each chunk
#' lang <- predict(model, newdata = audio, type = "language")
#' lang
#' lang$language
#' head(lang$probabilities)
#' lang <- predict(model, newdata = audio, type = "language", chunk = TRUE)
#' lang$language
#' file.remove(model$file)
predict.tstt <- function(object, newdata, language = "auto", mode = c("verbatim", "clean"),
                         chunk = FALSE, chunk_seconds = 0, threads = 1L, type = c("transcribe", "translate", "language"), ...){
  stopifnot(inherits(object, "tstt"))
  mode  <- match.arg(mode)
  type  <- match.arg(type)
  if(type == "language"){
    return(tstt_detect(object, newdata, chunk = chunk, chunk_seconds = chunk_seconds, threads = threads))
  }
  start <- Sys.time()
  if(is.character(newdata)){
    stopifnot(length(newdata) == 1, file.exists(newdata))
    out <- tstt_transcribe_file(object$model, path = path.expand(newdata),
                                language = language, mode = mode, type = type,
                                chunk = as.logical(chunk), chunk_seconds = as.numeric(chunk_seconds), threads = as.integer(threads))
    out$file <- newdata
  }else if(is.numeric(newdata)){
    out <- tstt_transcribe_samples(object$model, x = newdata,
                                   language = language, mode = mode, type = type,
                                   chunk = as.logical(chunk), chunk_seconds = as.numeric(chunk_seconds), threads = as.integer(threads))
  }else{
    stop("newdata should be the path to a 16 kHz WAV file or a numeric vector of 16 kHz audio samples")
  }
  end <- Sys.time()
  out$timing <- list(start = start, end = end, duration = difftime(end, start, units = "secs"))
  class(out) <- "tstt_transcription"
  out
}

tstt_detect <- function(object, newdata, chunk = FALSE, chunk_seconds = 0, threads = 1L){
  start <- Sys.time()
  if(is.character(newdata)){
    stopifnot(length(newdata) == 1, file.exists(newdata))
    detected <- tstt_detect_file(object$model, path = path.expand(newdata),
                                 chunk = as.logical(chunk), chunk_seconds = as.numeric(chunk_seconds), threads = as.integer(threads))
  }else if(is.numeric(newdata)){
    detected <- tstt_detect_samples(object$model, x = newdata,
                                    chunk = as.logical(chunk), chunk_seconds = as.numeric(chunk_seconds), threads = as.integer(threads))
  }else{
    stop("newdata should be the path to a 16 kHz WAV file or a numeric vector of 16 kHz audio samples")
  }
  end <- Sys.time()
  n_chunks      <- length(detected$start)
  n_languages   <- length(detected$languages)
  probabilities <- data.frame(chunk       = rep(seq_len(n_chunks), each = n_languages),
                              start       = rep(detected$start, each = n_languages),
                              end         = rep(detected$end, each = n_languages),
                              language    = rep(detected$languages, times = n_chunks),
                              probability = as.numeric(detected$probabilities),
                              stringsAsFactors = FALSE)
  probabilities <- probabilities[order(probabilities$chunk, -probabilities$probability), ]
  rownames(probabilities) <- NULL
  language <- probabilities$language[!duplicated(probabilities$chunk)]
  out <- list(language      = if(n_chunks == 0) NA_character_ else language,
              probabilities = probabilities,
              n_samples     = detected$n_samples,
              duration      = detected$duration)
  if(is.character(newdata)){
    out$file <- newdata
  }
  out$timing <- list(start = start, end = end, duration = difftime(end, start, units = "secs"))
  class(out) <- "tstt_language"
  out
}

#' @export
print.tstt_language <- function(x, ...){
  cat(sprintf("tstt language detection of %.1f seconds of audio (took %.2f seconds)", x$duration, as.numeric(x$timing$duration)), sep = "\n")
  top <- x$probabilities[!duplicated(x$probabilities$chunk), ]
  if(nrow(top) == 0){
    cat("no language detected, there is not enough audio", sep = "\n")
  }else{
    cat(sprintf("  - %.1f-%.1f seconds: %s (probability %.2f)", top$start, top$end, top$language, top$probability), sep = "\n")
  }
  invisible(x)
}

#' @export
print.tstt_transcription <- function(x, ...){
  cat(sprintf("tstt transcription of %.1f seconds of audio (took %.2f seconds)", x$duration, as.numeric(x$timing$duration)), sep = "\n")
  cat(x$text, sep = "\n")
  invisible(x)
}

#' @title Download a pretrained tstt model
#' @description Download a pretrained tstt model in '.tstt' format from \url{https://huggingface.co/bnosac/audio.tstt}.
#' The following int8 quantized models are available
#' \itemize{
#' \item{tiny: English, NVIDIA stt_en_conformer_ctc_small (13M parameters, 14MB)}
#' \item{accurate: English, NVIDIA parakeet-tdt_ctc-110m (114M parameters, 117MB)}
#' \item{cohere_nano: multilingual (14 languages), Cohere Transcribe 2 Nano (456M parameters, 446MB)}
#' \item{whisper-tiny: multilingual (99 languages), OpenAI Whisper tiny (41MB)}
#' \item{whisper-tiny.en: English, OpenAI Whisper tiny.en (41MB)}
#' \item{whisper-base: multilingual (99 languages), OpenAI Whisper base (77MB)}
#' \item{whisper-base.en: English, OpenAI Whisper base.en (77MB)}
#' \item{whisper-small: multilingual (99 languages), OpenAI Whisper small (250MB)}
#' \item{whisper-small.en: English, OpenAI Whisper small.en (250MB)}
#' \item{whisper-medium: multilingual (99 languages), OpenAI Whisper medium (777MB)}
#' \item{whisper-medium.en: English, OpenAI Whisper medium.en (777MB)}
#' \item{whisper-large-v1: multilingual (99 languages), OpenAI Whisper large-v1 (1.6GB)}
#' \item{whisper-large-v2: multilingual (99 languages), OpenAI Whisper large-v2 (1.6GB)}
#' \item{whisper-large-v3: multilingual (100 languages), OpenAI Whisper large-v3 (1.6GB)}
#' \item{whisper-large-v3-turbo: multilingual (100 languages), OpenAI Whisper large-v3-turbo (823MB), not trained to translate}
#' }
#' Note that the models have their own license: CC-BY-4.0 for the NVIDIA models, Apache-2.0 for the Cohere model and the Whisper models,
#' except for whisper-large-v3-turbo which has the MIT license.
#' @param x the name of the model
#' @param model_dir a path where the model will be downloaded to. Defaults to the environment variable \code{TRANSCRIBE_MODEL_DIR} if it is set, otherwise to the current working directory
#' @param version the version of the models, which is the folder at \url{https://huggingface.co/bnosac/audio.tstt}. Defaults to '0.4.0'
#' @param overwrite logical indicating to overwrite the file if the file was already downloaded. Defaults to \code{FALSE}.
#' @param ... not used
#' @return A data.frame with 1 row and the following columns:
#' \itemize{
#'  \item{model: The model as provided by the input parameter \code{x}}
#'  \item{file_model: The path to the file on disk where the model was downloaded to}
#'  \item{url: The URL where the model was downloaded from}
#'  \item{download_failed: logical indicating if the download has failed or not due to internet connectivity issues}
#'  \item{download_message: A character string with the error message in case the downloading of the model failed}
#' }
#' @export
#' @seealso \code{\link{tstt}}
#' @examples
#' path <- tstt_download_model("tiny", model_dir = tempdir())
#' path
#' path$file_model
#' file.exists(path$file_model)
#'
#' ## The model is not downloaded again if it already exists, unless overwrite = TRUE
#' path <- tstt_download_model("tiny", model_dir = tempdir())
#' path <- tstt_download_model("tiny", model_dir = tempdir(), overwrite = TRUE)
#'
#' ## Clean up
#' file.remove(path$file_model)
tstt_download_model <- function(x = c("tiny", "accurate", "cohere_nano",
                                  "whisper-tiny", "whisper-tiny.en", "whisper-base", "whisper-base.en",
                                  "whisper-small", "whisper-small.en", "whisper-medium", "whisper-medium.en",
                                  "whisper-large-v1", "whisper-large-v2", "whisper-large-v3", "whisper-large-v3-turbo"),
                                model_dir = Sys.getenv("TRANSCRIBE_MODEL_DIR", unset = getwd()),
                                version = "0.4.0",
                                overwrite = FALSE,
                                ...){
  x   <- match.arg(x)
  folder <- switch(x, tiny = "nemo", accurate = "nemo", cohere_nano = "cohere", "whisper")
  url    <- sprintf("https://huggingface.co/bnosac/audio.tstt/resolve/main/%s/%s/%s.q8.tstt", version, folder, x)
  if(!dir.exists(model_dir)){
    dir.create(model_dir, recursive = TRUE)
  }
  to <- file.path(model_dir, basename(url))
  download_failed  <- FALSE
  download_message <- "OK"
  if(overwrite || !file.exists(to)){
    timeout <- getOption("timeout")
    on.exit(options(timeout = timeout))
    options(timeout = max(timeout, 3600))
    dl <- suppressWarnings(try(
      utils::download.file(url = url, destfile = to, mode = "wb"),
      silent = TRUE))
    if(inherits(dl, "try-error")){
      download_failed  <- TRUE
      download_message <- as.character(dl)
    }else if(inherits(dl, "integer") && dl != 0){
      download_failed  <- TRUE
      download_message <- "Download failed. Please check internet connectivity"
    }
    if(download_failed){
      if(file.exists(to)) file.remove(to)
      message("Something went wrong")
      message(download_message)
    }else{
      message(sprintf("Downloading finished, model stored at '%s'", to))
    }
  }
  out <- data.frame(model = x,
                    file_model = to,
                    url = url,
                    download_failed = download_failed,
                    download_message = download_message,
                    stringsAsFactors = FALSE)
  class(out) <- c("tstt_download", "data.frame")
  out
}
