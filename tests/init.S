# Test fixture only. Without a target libc, use the x86_64 Linux syscall ABI.
.global _start
_start:
    mov $39, %eax                 # getpid()
    syscall
    cmp $1, %rax
    jne failure

    mov $1, %eax                  # write(stdout, message, length)
    mov $1, %edi
    lea message(%rip), %rsi
    mov $length, %edx
    syscall
    cmp $length, %rax
    jne failure

    mov $169, %eax                # reboot(POWER_OFF)
    mov $0xfee1dead, %edi
    mov $0x28121969, %esi
    mov $0x4321fedc, %edx
    xor %r10d, %r10d
    syscall
failure:
    ud2
.section .rodata
message:
    .ascii "stupid-linux: cross-linked init is PID 1\n"
.set length, .-message
.section .note.GNU-stack,"",@progbits
