#pragma once
#include <stdint.h>

int32_t ref_path_next(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint32_t *scratch);
