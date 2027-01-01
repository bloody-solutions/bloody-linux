# Bloody Linux live image for a 256 MiB QEMU PC with BIOS disk services.
# GAS constants are derived from the two input files by image.sh.
.code16
.section .text
.globl _start
_start:
    cli
    xorw %ax, %ax
    movw %ax, %ss
    movw $0x7c00, %sp
    movw %ax, %ds
    movw %ax, %es
    cld
    movb %dl, drive
    inb $0x92, %al               # Fast A20 on the QEMU PC
    orb $2, %al
    andb $0xfe, %al
    outb %al, $0x92
    sti

    # LBA 1 starts the unmodified bzImage. Linux real-mode setup fits
    # in the first 32 KiB. Read the protected payload from its true LBA.
    movl $0x10000, %edi
    movw $1, %bp
    call load
    movl $(1 + SETUP_SECTORS), lba
    movl $0x100000, %edi
    movw $KERNEL_CHUNKS, %bp
    call load
    movl $INITRD_ADDR, %edi
    movw $INITRD_CHUNKS, %bp
    call load

    # Linux x86 16-bit entry protocol. Reserve the area above setup
    # for its heap and stack, then put the command line at 0x1f000.
    cli
    cld
    movw $0x1000, %ax
    movw %ax, %es
    movw $cmdline, %si
    movw $0xf000, %di
    movw $(cmd_end - cmdline), %cx
    rep movsb
    movw %ax, %ds
    movw %ax, %fs
    movw %ax, %gs
    movb $0xff, 0x210           # unassigned boot loader ID
    orb $0x80, 0x211            # CAN_USE_HEAP
    movl $INITRD_ADDR, 0x218
    movl $INITRD_BYTES, 0x21c
    movw $0xee00, 0x224         # heap_end_ptr = SP - 0x200
    movl $0x1f000, 0x228
    movw %ax, %ss
    movw $0xf000, %sp
    ljmp $0x1020, $0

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

drive:   .byte 0
message: .asciz "Bloody Linux BIOS disk read failed.\r\n"
cmdline: .asciz "console=ttyS0 quiet panic=1 rdinit=/init -- bloody-linux-boot"
cmd_end:

.balign 4
packet: .byte 16, 0
count:  .word 64
        .word 0, 0x2000
lba:    .quad 1
.balign 8
gdt:
    .quad 0
    .quad 0x00009a000000ffff
    .quad 0x00cf92000000ffff
    .quad 0x000092000000ffff
gdt_ptr:
    .word gdt_ptr - gdt - 1
    .long gdt

.org 510
.word 0xaa55
.section .note.GNU-stack,"",@progbits
