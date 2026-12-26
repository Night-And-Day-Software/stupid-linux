// Target ABI fixture only. Exercise libstdc++ before a native compiler exists.
#include <algorithm>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#include <sys/reboot.h>
#include <unistd.h>

int main() {
    std::vector<std::string> words{"target", "C++", "runtime"};
    std::sort(words.begin(), words.end());
    if (words.front() != "C++" || words.back() != "target")
        return 1;
#ifdef TEST_STATIC_UNWIND
    try {
        static_cast<void>(words.at(words.size()));
        return 2;
    } catch (const std::out_of_range&) {
        std::cout << "stupid-linux: target libstdc++ exception caught" << std::endl;
    }
#endif
    std::cout << "target vector size " << words.size() << std::endl;
    if (getpid() == 1) {
        std::cout << "stupid-linux: C++ init is PID 1" << std::endl;
        return reboot(RB_POWER_OFF);
    }
    return 0;
}
