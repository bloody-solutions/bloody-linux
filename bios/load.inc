# Read BP chunks from the boot drive to EDI. Only the low-memory
# bounce buffer is passed to the BIOS. No BIOS disk writes are issued.
load:
    pushl %edi
    pushw %bp
    movw $64, count
    movw $packet, %si
    movb drive, %dl
    movb $0x42, %ah
    int $0x13
    jc disk_error
    popw %bp
    popl %edi
    addl $64, lba

    # A flat data segment lets the copy reach above 1 MiB. Keep
    # 16-bit code throughout, restoring real mode before the next read.
    cli
    lgdt gdt_ptr
    movl %cr0, %eax
    orb $1, %al
    movl %eax, %cr0
    ljmp $0x08, $copy
copy:
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    cld
    movl $0x20000, %esi
    movl $8192, %ecx
    addr32 rep movsl
    movw $0x18, %ax
    movw %ax, %ds
    movw %ax, %es
    movl %cr0, %eax
    andb $0xfe, %al
    movl %eax, %cr0
    ljmp $0, $real
real:
    xorw %ax, %ax
    movw %ax, %ds
    movw %ax, %es
    sti
    decw %bp
    jnz load
    ret

disk_error:
    movw $message, %si
    movw $0x3f8, %dx
    cld
1:
    lodsb
    testb %al, %al
    jz 2f
    outb %al, %dx
    jmp 1b
2:
    cli
    hlt
    jmp 2b
