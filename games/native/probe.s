# Windows x64 ABI. Touch each guard page below the caller's stack pointer.
.text
.globl __chkstk
__chkstk:
    pushq %rcx
    pushq %rax
    leaq 24(%rsp), %rcx
1:  cmpq $4096, %rax
    jb 2f
    subq $4096, %rcx
    testb $0, (%rcx)
    subq $4096, %rax
    jmp 1b
2:  subq %rax, %rcx
    testb $0, (%rcx)
    popq %rax
    popq %rcx
    retq
.data
.globl _fltused
_fltused:
    .long 0
