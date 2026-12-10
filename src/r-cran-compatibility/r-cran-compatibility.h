/*
 * R package audio.tstt
 *
 * This header is force-included (-include, see src/Makevars.in) in every C file of src/tstt
 * such that the upstream tstt sources can be kept as is.
 *
 * Compiled code in R packages should not write to stdout/stderr
 * (Writing R Extensions, section 'Writing portable packages'). This header redirects
 * printf/fprintf/fputs/... on stdout and stderr to the R package, which buffers the text
 * and shows it on the R console from the main R thread.
 * The functions are implemented in src/r-cran-compatibility/r-cran-compatibility.cpp
 * Writing to other files (FILE *) goes to the C library as usual.
 */
#ifndef R_CRAN_COMPATIBILITY_H
#define R_CRAN_COMPATIBILITY_H

#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>

#ifdef __cplusplus
extern "C" {
#endif

/* The addresses of these 2 variables are used as the FILE * of stdout and stderr */
extern char r_cran_compatibility_stdout_tag;
extern char r_cran_compatibility_stderr_tag;

int    r_cran_compatibility_vfprintf(FILE *stream, const char *format, va_list ap);
int    r_cran_compatibility_fprintf(FILE *stream, const char *format, ...);
int    r_cran_compatibility_vprintf(const char *format, va_list ap);
int    r_cran_compatibility_printf(const char *format, ...);
int    r_cran_compatibility_fputs(const char *s, FILE *stream);
int    r_cran_compatibility_puts(const char *s);
int    r_cran_compatibility_fputc(int c, FILE *stream);
int    r_cran_compatibility_putchar(int c);
size_t r_cran_compatibility_fwrite(const void *ptr, size_t size, size_t n, FILE *stream);
int    r_cran_compatibility_fflush(FILE *stream);

#ifdef __cplusplus
}
#include <string>
/* Empties the buffer with the output on stdout/stderr and returns its text */
std::string r_cran_compatibility_take();
#endif

#ifndef R_CRAN_COMPATIBILITY_DECLARATIONS_ONLY
#undef stdout
#undef stderr
#define stdout ((FILE *) &r_cran_compatibility_stdout_tag)
#define stderr ((FILE *) &r_cran_compatibility_stderr_tag)

#undef vfprintf
#undef fprintf
#undef vprintf
#undef printf
#undef fputs
#undef puts
#undef fputc
#undef putc
#undef putchar
#undef fwrite
#undef fflush
#define vfprintf(...) r_cran_compatibility_vfprintf(__VA_ARGS__)
#define fprintf(...)  r_cran_compatibility_fprintf(__VA_ARGS__)
#define vprintf(...)  r_cran_compatibility_vprintf(__VA_ARGS__)
#define printf(...)   r_cran_compatibility_printf(__VA_ARGS__)
#define fputs(...)    r_cran_compatibility_fputs(__VA_ARGS__)
#define puts(...)     r_cran_compatibility_puts(__VA_ARGS__)
#define fputc(...)    r_cran_compatibility_fputc(__VA_ARGS__)
#define putc(...)     r_cran_compatibility_fputc(__VA_ARGS__)
#define putchar(...)  r_cran_compatibility_putchar(__VA_ARGS__)
#define fwrite(...)   r_cran_compatibility_fwrite(__VA_ARGS__)
#define fflush(...)   r_cran_compatibility_fflush(__VA_ARGS__)
#endif /* R_CRAN_COMPATIBILITY_DECLARATIONS_ONLY */

#endif /* R_CRAN_COMPATIBILITY_H */
