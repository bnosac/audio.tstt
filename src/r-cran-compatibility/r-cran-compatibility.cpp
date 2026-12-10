/*
 * R package audio.tstt
 *
 * Implementation of the functions of r-cran-compatibility.h: output of the C files of src/tstt
 * on stdout/stderr is buffered instead of written to the C stdout/stderr
 */
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>
#define R_CRAN_COMPATIBILITY_DECLARATIONS_ONLY
#include "r-cran-compatibility.h"

/*
 * Output of tstt on stdout/stderr (see src/r-cran-compatibility/r-cran-compatibility.h)
 * is put in a buffer. r_cran_compatibility_take empties the buffer and returns its text,
 * src/rcpp_tstt.cpp shows it on the R console from the main R thread (tstt_log_flush)
 * or adds it to the R error message (tstt_log_stop).
 * The functions below can be called from any thread, they do not call the R API.
 */
static std::mutex r_cran_compatibility_mutex;
static std::string r_cran_compatibility_buffer;

extern "C" {
char r_cran_compatibility_stdout_tag = 0;
char r_cran_compatibility_stderr_tag = 0;
}

static bool r_cran_compatibility_console(FILE *stream) {
    return stream == (FILE *) &r_cran_compatibility_stdout_tag || stream == (FILE *) &r_cran_compatibility_stderr_tag;
}

static void r_cran_compatibility_console_write(const char *text, size_t n) {
    if (text == NULL || n == 0) return;
    std::lock_guard<std::mutex> lock(r_cran_compatibility_mutex);
    if (r_cran_compatibility_buffer.size() > 100000) return;
    r_cran_compatibility_buffer.append(text, n);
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

std::string r_cran_compatibility_take() {
    std::lock_guard<std::mutex> lock(r_cran_compatibility_mutex);
    std::string text;
    text.swap(r_cran_compatibility_buffer);
    return text;
}
