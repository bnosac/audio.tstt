#include <Rcpp.h>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>
#include "tstt.h"
#define R_CRAN_COMPATIBILITY_DECLARATIONS_ONLY
#include "r-cran-compatibility/r-cran-compatibility.h"

/*
 * Output of tstt on stdout/stderr (see src/r-cran-compatibility/r-cran-compatibility.h)
 * is put in a buffer, which is shown on the R console from the main R thread by tstt_log_flush
 * or which is added to the error message by tstt_log_stop
 */
static std::mutex tstt_log_mutex;
static std::string tstt_log_buffer;

extern "C" {
char r_cran_compatibility_stdout_tag = 0;
char r_cran_compatibility_stderr_tag = 0;
}

static bool r_cran_compatibility_console(FILE *stream) {
    return stream == (FILE *) &r_cran_compatibility_stdout_tag || stream == (FILE *) &r_cran_compatibility_stderr_tag;
}

static void r_cran_compatibility_console_write(const char *text, size_t n) {
    if (text == NULL || n == 0) return;
    std::lock_guard<std::mutex> lock(tstt_log_mutex);
    if (tstt_log_buffer.size() > 100000) return;
    tstt_log_buffer.append(text, n);
}

extern "C" int r_cran_compatibility_vfprintf(FILE *stream, const char *format, va_list ap) {
    if (!r_cran_compatibility_console(stream)) return std::vfprintf(stream, format, ap);
    va_list ap2;
    va_copy(ap2, ap);
    char buf[1024];
    int n = std::vsnprintf(buf, sizeof(buf), format, ap);
    if (n < 0) {
        va_end(ap2);
        return n;
    }
    if ((size_t) n < sizeof(buf)) {
        r_cran_compatibility_console_write(buf, (size_t) n);
    } else {
        std::vector<char> big((size_t) n + 1);
        std::vsnprintf(big.data(), big.size(), format, ap2);
        r_cran_compatibility_console_write(big.data(), (size_t) n);
    }
    va_end(ap2);
    return n;
}
extern "C" int r_cran_compatibility_fprintf(FILE *stream, const char *format, ...) {
    va_list ap;
    va_start(ap, format);
    int n = r_cran_compatibility_vfprintf(stream, format, ap);
    va_end(ap);
    return n;
}
extern "C" int r_cran_compatibility_vprintf(const char *format, va_list ap) {
    return r_cran_compatibility_vfprintf((FILE *) &r_cran_compatibility_stdout_tag, format, ap);
}
extern "C" int r_cran_compatibility_printf(const char *format, ...) {
    va_list ap;
    va_start(ap, format);
    int n = r_cran_compatibility_vfprintf((FILE *) &r_cran_compatibility_stdout_tag, format, ap);
    va_end(ap);
    return n;
}
extern "C" int r_cran_compatibility_fputs(const char *s, FILE *stream) {
    if (!r_cran_compatibility_console(stream)) return std::fputs(s, stream);
    r_cran_compatibility_console_write(s, std::strlen(s));
    return 1;
}
extern "C" int r_cran_compatibility_puts(const char *s) {
    r_cran_compatibility_console_write(s, std::strlen(s));
    r_cran_compatibility_console_write("\n", 1);
    return 1;
}
extern "C" int r_cran_compatibility_fputc(int c, FILE *stream) {
    if (!r_cran_compatibility_console(stream)) return std::fputc(c, stream);
    char ch = (char) c;
    r_cran_compatibility_console_write(&ch, 1);
    return c;
}
extern "C" int r_cran_compatibility_putchar(int c) {
    return r_cran_compatibility_fputc(c, (FILE *) &r_cran_compatibility_stdout_tag);
}
extern "C" size_t r_cran_compatibility_fwrite(const void *ptr, size_t size, size_t n, FILE *stream) {
    if (!r_cran_compatibility_console(stream)) return std::fwrite(ptr, size, n, stream);
    r_cran_compatibility_console_write((const char *) ptr, size * n);
    return n;
}
extern "C" int r_cran_compatibility_fflush(FILE *stream) {
    if (stream == NULL || r_cran_compatibility_console(stream)) return 0;
    return std::fflush(stream);
}

static std::string tstt_log_take() {
    std::lock_guard<std::mutex> lock(tstt_log_mutex);
    std::string text;
    text.swap(tstt_log_buffer);
    return text;
}

/* Show the buffered tstt output on the R console, only call this from the main R thread */
static void tstt_log_flush() {
    std::string text = tstt_log_take();
    if (!text.empty()) {
        REprintf("%s", text.c_str());
        if (text[text.size() - 1] != '\n') REprintf("\n");
    }
}

/* Give an R error, with the buffered tstt output added to the error message */
static void tstt_log_stop(const std::string &msg) {
    std::string text = tstt_log_take();
    while (!text.empty() && (text[text.size() - 1] == '\n' || text[text.size() - 1] == '\r')) {
        text.erase(text.size() - 1);
    }
    if (text.empty()) {
        Rcpp::stop(msg);
    }
    Rcpp::stop(msg + "\n" + text);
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
                           std::string language, std::string mode,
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
    // generous upper bound on the transcript size: 160 bytes per second of audio
    std::vector<char> out((size_t)n_samples / 100 + 4096, 0);
    int r;
    tstt_log_flush();
    if (chunk) {
        r = tstt_transcribe_chunked(m, audio.data(), n_samples, (float)chunk_seconds, out.data(), out.size());
    } else {
        r = tstt_transcribe(m, audio.data(), n_samples, out.data(), out.size());
    }
    if (r < 0) {
        tstt_log_stop("Transcription failed");
    }
    tstt_log_flush();
    Rcpp::CharacterVector text(1);
    text[0] = Rcpp::String(out.data(), CE_UTF8);
    return Rcpp::List::create(
        Rcpp::Named("text") = text,
        Rcpp::Named("n_samples") = n_samples,
        Rcpp::Named("duration") = (double)n_samples / 16000.0);
}

// [[Rcpp::export]]
SEXP tstt_load_model(std::string path, int flags = 0, int threads = 1) {
    tstt_log_flush();
    tstt_model *m = tstt_load_ex(path.c_str(), flags);
    if (m == NULL) {
        tstt_log_stop("Failed to load tstt model from " + path);
    }
    tstt_log_flush();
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
                                std::string language = "auto", std::string mode = "verbatim",
                                bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    float *samples = NULL;
    int n_samples = 0;
    tstt_log_flush();
    if (tstt_read_wav(path.c_str(), &samples, &n_samples) != 0) {
        tstt_log_stop("Failed to read " + path + ", it should be a 16 kHz PCM16 or float32 WAV file");
    }
    std::vector<float> audio(samples, samples + n_samples);
    free(samples);
    return tstt_run(m, audio, language, mode, chunk, chunk_seconds, threads);
}

// [[Rcpp::export]]
Rcpp::List tstt_transcribe_samples(SEXP model, Rcpp::NumericVector x,
                                   std::string language = "auto", std::string mode = "verbatim",
                                   bool chunk = false, double chunk_seconds = 0, int threads = 1) {
    tstt_model *m = tstt_get_model(model);
    std::vector<float> audio(x.begin(), x.end());
    return tstt_run(m, audio, language, mode, chunk, chunk_seconds, threads);
}
