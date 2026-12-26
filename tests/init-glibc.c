// ABI fixture for the diskless guest. Only PID 1 may request poweroff.
#include <gnu/libc-version.h>
#include <stdio.h>
#include <string.h>
#include <sys/reboot.h>
#include <unistd.h>

int main(void) {
    if (getpid() != 1 || strcmp(gnu_get_libc_version(), "2.42") != 0)
        return 1;
    printf("stupid-linux: glibc %s init is PID 1\n", gnu_get_libc_version());
    if (fflush(stdout) != 0)
        return 1;
    return reboot(RB_POWER_OFF);
}
