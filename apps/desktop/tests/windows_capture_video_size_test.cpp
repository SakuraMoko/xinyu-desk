#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <limits>
#include <vector>

#include "display_info.h"
#include "normalized_display_point.h"
#include "runtime/video_encoding_defaults.h"
#include "windows_capture_video_scale.h"

namespace {

void Require(bool condition, const char* message) {
  if (!condition) {
    std::cerr << message << '\n';
    std::exit(1);
  }
}

}  // namespace

int main() {
  static_assert(crossdesk::kDefaultVideoDegradationPreference ==
                MiniRtcVideoDegradationPreference::Balanced);
  using crossdesk::WindowsCaptureVideoSize;
  const auto wide = WindowsCaptureVideoSize(5120, 2160);
  Require(wide.width == 4096 && wide.height == 1728, "5K ultrawide size");
  const auto portrait = WindowsCaptureVideoSize(2160, 5120);
  Require(portrait.width == 1728 && portrait.height == 4096, "portrait size");
  const auto static_target = WindowsCaptureVideoSize(4352, 1836);
  Require(static_target.width == 4096 && static_target.height == 1728,
          "ultrawide static target");
  const auto ordinary = WindowsCaptureVideoSize(3840, 2160);
  Require(ordinary.width == 3840 && ordinary.height == 2160, "ordinary 4K size");
  const auto boundary = WindowsCaptureVideoSize(4096, 2160);
  Require(boundary.width == 4096 && boundary.height == 2160, "limit boundary");
  const auto other = WindowsCaptureVideoSize(6016, 3384);
  Require(other.width == 4096 && other.height == 2304, "other oversize ratio");
  Require(WindowsCaptureVideoSize(5120, 0).height == 0, "invalid height");

  constexpr int source_width = 5120;
  constexpr int source_height = 2160;
  constexpr int luma_size = source_width * source_height;
  std::vector<uint8_t> source(luma_size + luma_size / 2, 128);
  std::fill_n(source.begin(), luma_size, 65);
  auto pool = crossdesk::CapturedNv12FramePool::Create();
  auto* frame = crossdesk::ScaleCapturedFrame(
      *pool, source.data(), static_cast<int>(source.size()), source_width,
      source_height, nullptr, wide);
  Require(frame != nullptr, "scale a packed 5K NV12 frame");
  const auto native = *frame->Descriptor();
  native.retain(native.owner);
  frame->Release();
  Require(native.width == 4096 && native.height == 1728 &&
              native.payload.cpu_nv12.y_stride == 4096 &&
              native.payload.cpu_nv12.uv_stride == 4096 &&
              native.payload.cpu_nv12.y_plane[4096 * 1728 - 1] == 65 &&
              native.payload.cpu_nv12.uv_plane[4096 * 864 - 1] == 128,
          "capped descriptor retains matching NV12 planes");
  native.release(native.owner);

  auto* source_frame = pool->CopyFrom(source.data(), source.size(), source_width,
                                     source_height);
  Require(source_frame != nullptr, "retain native source frame");
  auto* scaled_native = crossdesk::ScaleCapturedFrame(
      *pool, nullptr, 0, source_width, source_height, source_frame->Descriptor(),
      wide);
  source_frame->Release();
  Require(scaled_native != nullptr && scaled_native->Descriptor()->width == 4096,
          "scale retained 5K NV12 planes");
  scaled_native->Release();
  Require(crossdesk::ScaleCapturedFrame(*pool, source.data(), 1, source_width,
                                        source_height, nullptr, wide) == nullptr,
          "truncated input must not escape as an oversize frame");

  const crossdesk::DisplayInfo display("left 5K display", -5120, 120, 0, 2280);
  int x = 0, y = 0;
  Require(crossdesk::MapNormalizedDisplayPoint(
              display, 2048.0f / static_cast<float>(wide.width),
              864.0f / static_cast<float>(wide.height), &x, &y) &&
              x == -2561 && y == 1199,
          "scaled video center maps to the source display");
  Require(crossdesk::MapNormalizedDisplayPoint(display, 0.0f, 0.0f, &x, &y) &&
              x == -5120 && y == 120,
          "left/top edge stays on the source display");
  Require(crossdesk::MapNormalizedDisplayPoint(display, 1.0f, 1.0f, &x, &y) &&
              x == -1 && y == 2279,
          "right/bottom edge stays on the source display");
  Require(!crossdesk::MapNormalizedDisplayPoint(
              display, std::numeric_limits<float>::quiet_NaN(), 0, &x, &y),
          "invalid pointer input must not inject into another display");
}
