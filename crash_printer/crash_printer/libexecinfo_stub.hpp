#ifndef _CRASH_PRINTER_LIBEXECSTUB
#define _CRASH_PRINTER_LIBEXECSTUB

#ifdef __cplusplus
extern "C" {
#endif

int unwstub_backtrace(void **buffer, int size);

char **unwstub_backtrace_symbols(void *const *buffer, int size);

void unwstub_backtrace_symbols_fd(void *const *buffer, int size, int fd);


#ifdef __cplusplus
}
#endif

#endif