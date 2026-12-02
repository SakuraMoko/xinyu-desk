#ifndef CROSSDESK_WINDOWS_CAPTURE_VIDEO_SCALE_H_
#define CROSSDESK_WINDOWS_CAPTURE_VIDEO_SCALE_H_

#include <cstdint>

#include "captured_nv12_frame.h"
#include "windows_capture_video_size.h"

namespace crossdesk {

CapturedNv12Frame* ScaleCapturedFrame(
    CapturedNv12FramePool& pool, const uint8_t* data, int size, int width,
    int height, const MiniRtcNativeVideoFrame* native_frame,
    CaptureVideoSize target);

}  // namespace crossdesk

#endif  // CROSSDESK_WINDOWS_CAPTURE_VIDEO_SCALE_H_
