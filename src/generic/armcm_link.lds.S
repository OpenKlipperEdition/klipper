// Generic ARM Cortex-M linker script
//
// Copyright (C) 2019  Kevin O'Connor <kevin@koconnor.net>
//
// This file may be distributed under the terms of the GNU GPLv3 license.

#include "autoconf.h" // CONFIG_FLASH_APPLICATION_ADDRESS

OUTPUT_FORMAT("elf32-littlearm", "elf32-littlearm", "elf32-littlearm")
OUTPUT_ARCH(arm)

MEMORY
{
  rom (rx) : ORIGIN = CONFIG_FLASH_APPLICATION_ADDRESS , LENGTH = CONFIG_FLASH_SIZE
  ram (rwx) : ORIGIN = CONFIG_RAM_START , LENGTH = CONFIG_RAM_SIZE
}

SECTIONS
{
    .text : {
        . = ALIGN(4);
        _text_vectortable_start = .;
        KEEP(*(.vector_table))
        _text_vectortable_end = .;
#if !CONFIG_MACH_GD32F30x
        *(.text .text.*)
        *(.rodata .rodata*)
#endif
    } > rom

#if CONFIG_MACH_GD32F30x
    // The Creality bootloader on the KE's GD32F303RET6 reads a 16-byte
    // metadata header (type/version/CRC16/length) from application-image
    // offset 0x200. Reserve that exact window here, between the vector
    // table and the rest of .text/.rodata, so the post-link NebulaOS
    // packer can fill it in without shifting any other code or data.
    ASSERT(_text_vectortable_end <= CONFIG_FLASH_APPLICATION_ADDRESS + 0x200,
           "GD32F303 vector table overruns the reserved Creality metadata window at app+0x200")

    // An explicit output-section address is required here: a bare
    // ". = expr" location-counter assignment between two MEMORY-region
    // ("> rom") output sections does not by itself move where the next
    // such section is placed (verified against GNU ld directly) - only
    // an address on the section itself does.
    .creality_metadata CONFIG_FLASH_APPLICATION_ADDRESS + 0x200 : {
        _creality_metadata_start = .;
        KEEP(*(.creality_metadata))
        _creality_metadata_end = .;
    } > rom
    ASSERT(_creality_metadata_end == CONFIG_FLASH_APPLICATION_ADDRESS + 0x210,
           "Creality metadata section must be exactly 16 bytes")

    .text_app : {
        *(.text .text.*)
        *(.rodata .rodata*)
    } > rom
#endif

    . = ALIGN(4);
    _data_flash = .;

#if CONFIG_ARMCM_RAM_VECTORTABLE
    .ram_vectortable (NOLOAD) : {
        _ram_vectortable_start = .;
        . = . + ( _text_vectortable_end - _text_vectortable_start ) ;
        _ram_vectortable_end = .;
    } > ram
#endif

    .data : AT (_data_flash)
    {
        . = ALIGN(4);
        _data_start = .;
        *(.ramfunc .ramfunc.*);
        *(.data .data.*);
        . = ALIGN(4);
        _data_end = .;
    } > ram

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        _bss_start = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > ram

    _stack_start = CONFIG_RAM_START + CONFIG_RAM_SIZE - CONFIG_STACK_SIZE ;
    .stack _stack_start (NOLOAD) :
    {
        . = . + CONFIG_STACK_SIZE;
        _stack_end = .;
    } > ram

    /DISCARD/ : {
        // The .init/.fini sections are used by __libc_init_array(), but
        // that isn't needed so no need to include them in the binary.
        *(.init)
        *(.fini)
        // Don't include exception tables
        *(.ARM.extab)
        *(.ARM.exidx)
    }
}
