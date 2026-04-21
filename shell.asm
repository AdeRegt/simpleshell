format ELF64 executable 3 at 400000h
entry start

segment readable writable

prompt db '$ ',0
prompt_len = $ - prompt

buf rb 1024

argv rq 64        ; ruimte voor 64 argument pointers

segment readable executable

start:

main_loop:

    ; write prompt
    mov rax, 1
    mov rdi, 1
    mov rsi, prompt
    mov rdx, prompt_len
    syscall

    ; read input
    mov rax, 0
    mov rdi, 0
    mov rsi, buf
    mov rdx, 1024
    syscall

    cmp rax, 0
    jle exit

    ; vervang newline door 0
    mov rcx, rax
    mov rdi, buf
find_nl:
    cmp byte [rdi], 10
    je nl_found
    inc rdi
    loop find_nl
    jmp parse

nl_found:
    mov byte [rdi], 0

; -------------------------
; simpele parser: split op spaties
; -------------------------
parse:

    mov rsi, buf
    mov rdi, argv
    xor rbx, rbx        ; argc = 0

skip_spaces:
    cmp byte [rsi], ' '
    jne word_start
    inc rsi
    jmp skip_spaces

word_start:
    cmp byte [rsi], 0
    je done_parse

    ; sla pointer op
    mov [rdi], rsi
    add rdi, 8
    inc rbx

find_end:
    cmp byte [rsi], ' '
    je terminate
    cmp byte [rsi], 0
    je done_parse
    inc rsi
    jmp find_end

terminate:
    mov byte [rsi], 0
    inc rsi
    jmp skip_spaces

done_parse:
    mov qword [rdi], 0      ; argv[argc] = NULL

    cmp rbx, 0
    je main_loop

    ; fork
    mov rax, 57
    syscall

    cmp rax, 0
    je child

    ; parent wait4
    mov rdi, rax
    xor rsi, rsi
    xor rdx, rdx
    xor r10, r10
    mov rax, 61
    syscall

    jmp main_loop

child:

    ; execve(argv[0], argv, NULL)
    mov rdi, [argv]    ; filename
    mov rsi, argv
    xor rdx, rdx
    mov rax, 59
    syscall

    ; fail -> exit
    mov rax, 60
    xor rdi, rdi
    syscall

exit:
    mov rax, 60
    xor rdi, rdi
    syscall