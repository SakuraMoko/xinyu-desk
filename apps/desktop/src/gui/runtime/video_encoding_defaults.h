#ifndef CROSSDESK_VIDEO_ENCODING_DEFAULTS_H_
#define CROSSDESK_VIDEO_ENCODING_DEFAULTS_H_

#include "minirtc.h"

namespace crossdesk {

inline constexpr auto kDefaultVideoDegradationPreference =
#ifdef _WIN32
    MiniRtcVideoDegradationPreference::Balanced;
#else
    MiniRtcVideoDegradationPreference::MaintainResolution;
#endif

}  // namespace crossdesk

#endif  // CROSSDESK_VIDEO_ENCODING_DEFAULTS_H_
