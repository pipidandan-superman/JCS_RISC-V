Derived from tinyriscv
Modify by Limber XPLOR

<start.S> The program entry (i.e. begining at 0x0000_0000)
Function: move data from .data segment to ram(0x1000_0000)

<init.c> Config CSR

<trap_entry.S> Config mtvec CSR

<trap_handler.c> General interrupt entry

<link.lds> GCC use this to merge all file into one piece.

<common.mk> GCC config file, make sure you GCC tool's path in this file is correct

<lib> We provide you a few C function

<include> C Header of lib
