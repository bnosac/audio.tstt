#include <Rcpp.h>
#include <cstdlib>
#include <string>
#include <vector>
#include "tstt.h"
#define R_CRAN_COMPATIBILITY_DECLARATIONS_ONLY
#include "r-cran-compatibility/r-cran-compatibility.h"

/* Show the buffered tstt output (why a tstt call failed) on the R console before giving an R error, only call this from the main R thread */
static void tstt_log_flush() {
    std::string text = r_cran_compatibility_take();
    if (!text.empty()) {
        REprintf("%s", text.c_str());
        if (text[text.size() - 1] != '\n') REprintf("\n");
    }
}

static void tstt_model_finalizer(tstt_model *m) {
    if (m != NULL) {
        tstt_free(m);
    }
}
typedef Rcpp::XPtr<tstt_model, Rcpp::PreserveStorage, tstt_model_finalizer, true> tstt_model_ptr;

static tstt_model *tstt_get_model(SEXP model) {
    tstt_model_ptr ptr(model);
    tstt_model *m = ptr.get();
    if (m == NULL) {
        Rcpp::stop("The tstt model is no longer loaded, reload it with tstt()");
    }
    return m;
}

static Rcpp::List tstt_run(tstt_model *m, const std::vector<float> &audio,
                           std::string language, std::string mode, std::string type,
                           bool chunk, double chunk_seconds, int threads) {
    int n_samples = (int)audio.size();
    if (audio.size() > (size_t)TSTT_MAX_SAMPLES) {
        Rcpp::stop("Audio is too long, at most 1 hour of audio is allowed");
    }
    tstt_set_threads(m, threads);
    if (tstt_set_language(m, language.c_str()) != 0) {
        Rcpp::stop("Unsupported language: " + language);
    }
    if (tstt_set_mode(m, mode.c_str()) != 0) {
        Rcpp::stop("Unsupported mode: " + mode);
    }
    if (tstt_set_task(m, type.c_str()) != 0) {
        Rcpp::stop("Unsupported type: " + type + ", English-only Whisper models can not translate");
    }
    // generous upper bound on the transcript size: 160 bytes per second of audio
    std::vector<char> out((size_t)n_samples / 100 + 4096, 0);
    int r;
    if (chunk) {
        r = tstt_transcribe_chunked(m, audio.data(), n_samples, (float)chunk_seconds, out.data(), out.size());
    } else {
        r = tstt_transcribe(m, audio.data(), n_samples, out.data(), out.size());
    }
    if (r < 0) {
        tstt_log_flush();
        Rcpp::stop("Transcription failed");
    }
    Rcpp::CharacterVector text(1);
    text[0] = Rcpp::String(out.data(), CE_UTF8);
    return Rcpp::List::create(
        Rcpp::Named("text") = text,
        Rcpp::Named("n_samples") = n_samples,
        Rcpp::Named("duration") = (double)n_samples / 16000.0);
}

static Rcpp::List tstt_run_detect(tstt_model *m, const std::vector<float> &audio,
                                  bool chunk, double chunk_seconds, int threads) {
    int n_samples = (int)audio.size();
    if (audio.size() > (size_t)TSTT_MAX_SAMPLES) {
        Rcpp::stop("Audio is too long, at most 1 hour of audio is allowed");
    }
    int n_languages = tstt_detect_n_languages(m);
    if (n_languages == 0) {
        Rcpp::stop("This model can not detect the language, use a multilingual Whisper model");
    }
    tstt_set_threads(m, threads);
    // without chunk only the first window of the audio (30 seconds) is used
    int max_windows = chunk ? n_samples / 16000 + 2 : 1;
    std::vector<int> start(max_windows), len(max_windows);
    std::vector<float> probs((size_t)max_windows * n_languages);
    int n = tstt_detect_language(m, audio.data(), n_samples, (float)chunk_seconds, max_windows,
                                 start.data(), len.data(), probs.data());
    if (n < 0) {
        tstt_log_flush();
        Rcpp::stop("Language detection failed");
    }
    Rcpp::CharacterVector languages(n_languages);
    for (int i = 0; i < n_languages; i++) {
        char code[8];
        tstt_detect_language_code(m, i, code);
        languages[i] = code;
    }
    Rcpp::NumericVector from(n), to(n);
    Rcpp::NumericMatrix probabilities(n_languages, n);
    for (int i = 0; i < n; i++) {
        from[i] = start[i] / 16000.0;
        to[i] = (start[i] + (double)len[i]) / 16000.0;
        for (int k = 0; k < n_languages; k++) probabilities(k, i) = probs[(size_t)i * n_languages + k];
    }
    return Rcpp::List::create(
        Rcpp::Named("languages") = languages,
        Rcpp::Named("start") = from,
        Rcpp::Named("end") = to,
        Rcpp::Named("probabilities") = probabilities,
        Rcpp::Named("n_samples") = n_samples,
        Rcpp::Named("duration") = (double)n_samples / 16000.0);
}

static std::vector<float> tstt_read_audio(const std::string &path) {
    float *samples = NULL;
    int n_samples = 0;
    if (tstt_read_wav(path.c_str(), &samples, &n_samples) != 0) {
        tstt_log_flush();
        Rcpp::stop("Failed to read " + path + ", it should be a 16 kHz PCM16 or float32 WAV file");
    }
    std::vector<float> audio(samples, samples + n_samples);
    free(samples);
    return audio;
}

// [[Rcpp::export]]
SEXP tstt_load_model(std::string path, int flags = 0, int threads = 1) {
    tstt_model *m = tstt_load_ex(path.c_str(), flags);
    if (m == NULL) {
        tstt_log_flush();
        Rcpp::stop("Failed to load tstt model from " + path);
    }
    tstt_set_threads(m, threads);
    tstt_model_ptr ptr(m, true);
    return ptr;
}

// [[Rcpp::export]]
std::string tstt_model_info(SEXP model) {
    const char *info = tstt_info(tstt_get_model(model));
    return info == NULL ? std::string() : std::string(info);
}

// [[Rcpp::export]]
Rcpp::List tstt_transcribe_file(SEXP model, std::string path,
                                std::string language = "auto", std::string mode = "verbatim", std::string type = "transcribe",
                                bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    std::vector<float> audio = tstt_read_audio(path);
    return tstt_run(m, audio, language, mode, type, chunk, chunk_seconds, threads);
}

// [[Rcpp::export]]
Rcpp::List tstt_transcribe_samples(SEXP model, Rcpp::NumericVector x,
                                   std::string language = "auto", std::string mode = "verbatim", std::string type = "transcribe",
                                   bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    std::vector<float> audio(x.begin(), x.end());
    return tstt_run(m, audio, language, mode, type, chunk, chunk_seconds, threads);
}

// [[Rcpp::export]]
Rcpp::List tstt_detect_file(SEXP model, std::string path, bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    std::vector<float> audio = tstt_read_audio(path);
    return tstt_run_detect(m, audio, chunk, chunk_seconds, threads);
}

// [[Rcpp::export]]
Rcpp::List tstt_detect_samples(SEXP model, Rcpp::NumericVector x, bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    std::vector<float> audio(x.begin(), x.end());
    return tstt_run_detect(m, audio, chunk, chunk_seconds, threads);
}
