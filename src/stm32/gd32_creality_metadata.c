// Reserved placeholder for the Creality serial-bootloader metadata header
//
// This file may be distributed under the terms of the GNU GPLv3 license.

#include <stdint.h>

// The Creality bootloader on the Ender-3 V3 KE's GD32F303RET6 expects a
// 16-byte header (type/version/reserved/CRC16/length) at application-image
// offset 0x200. That window is reserved here as a dedicated, kept linker
// section (see src/generic/armcm_link.lds.S) so the post-link NebulaOS
// packer can overwrite exactly these 16 bytes without shifting any other
// code or data in the image. The placeholder value is arbitrary - it is
// always fully overwritten before the image is considered flashable.
const uint8_t gd32_creality_metadata_placeholder[16]
    __attribute__((section(".creality_metadata"), used)) = {
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff,
};
