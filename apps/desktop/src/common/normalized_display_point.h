#ifndef CROSSDESK_NORMALIZED_DISPLAY_POINT_H_
#define CROSSDESK_NORMALIZED_DISPLAY_POINT_H_

#include <algorithm>
#include <cmath>

#include "display_info.h"

namespace crossdesk {

inline bool MapNormalizedDisplayPoint(const DisplayInfo& display, float x,
                                      float y, int* absolute_x,
                                      int* absolute_y) {
  if (!absolute_x || !absolute_y || display.width <= 0 || display.height <= 0 ||
      !std::isfinite(x) || !std::isfinite(y)) {
    return false;
  }
  *absolute_x = display.left +
      static_cast<int>(std::clamp(x, 0.0f, 1.0f) *
                       static_cast<float>(display.width - 1));
  *absolute_y = display.top +
      static_cast<int>(std::clamp(y, 0.0f, 1.0f) *
                       static_cast<float>(display.height - 1));
  return true;
}

}  // namespace crossdesk

#endif  // CROSSDESK_NORMALIZED_DISPLAY_POINT_H_
