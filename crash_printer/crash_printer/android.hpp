#ifndef _CRASH_PRINTER_ANDROID
#define _CRASH_PRINTER_ANDROID


#include <string>

namespace crash_printer {

bool init(const std::string &log_file);

void deinit();

}

#endif // _CRASH_PRINTER_ANDROID
