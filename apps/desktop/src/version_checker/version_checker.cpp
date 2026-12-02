/*
 * @Author: DI JUNKUN
 * @Date: 2025-11-11
 * Copyright (c) 2025 by DI JUNKUN, All Rights Reserved.
 */

#include "version_checker.h"

namespace crossdesk {

std::optional<VersionInfo> CheckUpdate() {
  // In-app checks stay disabled until this fork has its own signed feed.
  return std::nullopt;
}

}  // namespace crossdesk
