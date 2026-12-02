#ifndef CROSSDESK_DESKTOP_IDENTITY_H_
#define CROSSDESK_DESKTOP_IDENTITY_H_

namespace crossdesk {

#ifdef _WIN32
inline constexpr char kDesktopAppName[] = "XinyuDesk";
#else
inline constexpr char kDesktopAppName[] = "CrossDesk";
#endif

}  // namespace crossdesk

#endif
