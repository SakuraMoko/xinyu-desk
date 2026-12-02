#ifndef CROSSDESK_WINDOWS_CAPTURE_VIDEO_SIZE_H_
#define CROSSDESK_WINDOWS_CAPTURE_VIDEO_SIZE_H_

#include <algorithm>
#include <cstdint>

namespace crossdesk {

struct CaptureVideoSize {
  int width;
  int height;
};

// Apply the limit only to video. Display geometry remains native for input,
// cursor placement and display-mode negotiation.
inline CaptureVideoSize WindowsCaptureVideoSize(int width, int height) {
  static constexpr int kMaxAxis = 4096;
  static constexpr int kAlignment = 16;
  if (width <= 0 || height <= 0) return {0, 0};
  const int longest = (std::max)(width, height);
  if (longest <= kMaxAxis) return {width, height};

  const auto scale_axis = [longest](int extent) {
    const int scaled = static_cast<int>(
        static_cast<int64_t>(extent) * kMaxAxis / longest);
    if (scaled < kAlignment) return scaled & ~1;
    return scaled / kAlignment * kAlignment;
  };
  return {scale_axis(width), scale_axis(height)};
}

}  // namespace crossdesk

#endif  // CROSSDESK_WINDOWS_CAPTURE_VIDEO_SIZE_H_
