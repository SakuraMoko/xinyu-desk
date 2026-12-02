#include "windows_capture_video_scale.h"

#include <climits>
#include <cstddef>
#include <new>
#include <vector>

#include "nv12_scaler.h"

namespace crossdesk {

CapturedNv12Frame* ScaleCapturedFrame(
    CapturedNv12FramePool& pool, const uint8_t* data, int size, int width,
    int height, const MiniRtcNativeVideoFrame* native_frame,
    CaptureVideoSize target) {
  if (width <= 0 || height <= 0 || (width & 1) || (height & 1) ||
      target.width <= 0 || target.height <= 0) {
    return nullptr;
  }
  const uint8_t* y = data;
  const uint8_t* uv = nullptr;
  int y_stride = width;
  int uv_stride = width;
  const uint64_t pixels =
      static_cast<uint64_t>(width) * static_cast<uint64_t>(height);
  if (data && size > 0 && pixels + pixels / 2 <= static_cast<uint64_t>(size)) {
    uv = data + static_cast<std::size_t>(pixels);
  } else if (native_frame &&
             native_frame->type == MiniRtcNativeVideoFrameCpuNv12 &&
             native_frame->width == static_cast<uint32_t>(width) &&
             native_frame->height == static_cast<uint32_t>(height)) {
    const auto& planes = native_frame->payload.cpu_nv12;
    if (planes.y_stride < static_cast<uint32_t>(width) ||
        planes.uv_stride < static_cast<uint32_t>(width) ||
        planes.y_stride > static_cast<uint32_t>(INT_MAX) ||
        planes.uv_stride > static_cast<uint32_t>(INT_MAX)) {
      return nullptr;
    }
    y = planes.y_plane;
    uv = planes.uv_plane;
    y_stride = static_cast<int>(planes.y_stride);
    uv_stride = static_cast<int>(planes.uv_stride);
  }
  if (!y || !uv) return nullptr;

  const auto target_width = static_cast<uint32_t>(target.width);
  const auto target_height = static_cast<uint32_t>(target.height);
  auto* frame = pool.Allocate(target_width, target_height);
  if (!frame) return nullptr;
  auto* scaled_y = frame->WritableData();
  auto* scaled_uv =
      scaled_y + static_cast<std::size_t>(target_width) * target_height;
  // Secure and ordinary desktop capture may run on different threads.
  thread_local std::vector<uint8_t> scratch;
  try {
    if (ScaleNv12ViaI420(y, y_stride, uv, uv_stride, width, height, scaled_y,
                         target.width, scaled_uv, target.width, target.width,
                         target.height, libyuv::kFilterBox, &scratch) == 0) {
      return frame;
    }
  } catch (const std::bad_alloc&) {
    // Skip the frame when its scaling buffers could not be allocated.
  }
  frame->Release();
  return nullptr;
}

}  // namespace crossdesk
