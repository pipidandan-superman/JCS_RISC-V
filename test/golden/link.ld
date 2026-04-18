OUTPUT_ARCH( "riscv" )
ENTRY(_start)

MEMORY
{
  rom (rxai!w) : ORIGIN = 0x00000000, LENGTH = 32K
  ram (wxa!ir) :   ORIGIN = 0x10000000, LENGTH = 32K
}

SECTIONS
{
  . = 0x00000000;
  .text.init : {
 *(.text.init)
 }>rom AT>rom

 .lalign         :
  {
    . = ALIGN(4);
    PROVIDE( _data_lma = . );
  } >rom AT>rom 

.dalign         :
  {
    . = ALIGN(4);
    PROVIDE( _data = . );
  } >ram AT>rom 

  .data : { 
      *(.data) 
  } >ram AT>rom 

. = ALIGN(4);
  PROVIDE( _edata = . );
  PROVIDE( edata = . );

  .bss : { *(.bss) }
>ram AT>ram 
  _end = .;
}

