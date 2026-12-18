
#include "utils.h"

#include <mutex>
#include <string>

#include <errno.h>
#include <string.h>

std::mutex strerror_mutex;

std::string consume_sys_err()
{
    std::lock_guard<std::mutex> lock(strerror_mutex);
    auto err = errno;
    errno = 0;
    return strerror(err);
}
