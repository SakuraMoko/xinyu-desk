#include <filesystem>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>

#include "config_center/config_center.h"

namespace {

using crossdesk::ConfigCenter;
namespace fs = std::filesystem;

void Require(bool passed, const char* failure) {
  if (!passed) throw std::runtime_error(failure);
}

void ExpectPreset(const ConfigCenter& config) {
  Require(config.IsSelfHosted(), "Expected the self-hosted server to be enabled");
  Require(config.GetSignalServerHost() == "desk.dianchuang.club" &&
              config.GetSignalServerPort() == 443,
          "Expected the complete XinyuDesk preset");
}

void TestSavedPreferences(const fs::path& directory) {
  const auto path = (directory / "config.ini").string();
  Require(!fs::exists(path), "The test requires a fresh directory");
  ConfigCenter first_run(path);
  ExpectPreset(first_run);
  Require(fs::exists(path), "First run did not save its settings");

  ConfigCenter restart(path);
  ExpectPreset(restart);
  Require(restart.SetSelfHosted(false) == 0, "Could not disable self-hosting");

  ConfigCenter official(path);
  Require(!official.IsSelfHosted(), "Explicit disable was lost after restart");
  Require(official.GetDefaultServerHost() == "api.crossdesk.cn" &&
              official.GetDefaultSignalServerPort() == 9099,
          "Expected the public server when self-hosting is disabled");
  Require(official.SetServerEndpoint("other.example", 8443) == 0 &&
              official.SetSelfHosted(true) == 0,
          "Could not save the custom server");

  ConfigCenter custom(path);
  Require(custom.IsSelfHosted() && custom.GetSignalServerHost() == "other.example" &&
              custom.GetSignalServerPort() == 8443,
          "Custom server was lost after restart");
  ConfigCenter host((directory / "host.ini").string());
  Require(host.ApplySharedHostConfig(custom.ExportSharedHostConfig()) == 0 &&
              host.IsSelfHosted() && host.GetSignalServerHost() == "other.example" &&
              host.GetSignalServerPort() == 8443,
          "The unattended host did not import the custom server");
  Require(official.SetSelfHosted(false) == 0 &&
              host.ApplySharedHostConfig(official.ExportSharedHostConfig()) == 0 &&
              !host.IsSelfHosted(),
          "The unattended host lost the explicit public server choice");
}

void TestIncompletePreferences(const fs::path& directory) {
  for (const auto& [name, endpoint] : {
           std::pair{"host-only.ini", "signal_server_host=other.example\n"},
           std::pair{"port-only.ini", "signal_server_port=9099\n"},
           std::pair{"invalid-port.ini", "signal_server_host=other.example\nsignal_server_port=65536\n"}}) {
    const auto path = (directory / name).string();
    std::ofstream(path) << "[Settings]\nenable_self_hosted=true\n" << endpoint;
    ConfigCenter repaired(path);
    ExpectPreset(repaired);
    ConfigCenter restart(path);
    ExpectPreset(restart);
  }
  ConfigCenter host((directory / "host.ini").string());
  Require(host.ApplySharedHostConfig(
              "[Settings]\nshared_identity_config_version=1\nenable_self_hosted=true\n") == 0,
          "The unattended host rejected an incomplete custom endpoint");
  ExpectPreset(host);
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 2) return 2;
  try {
    TestSavedPreferences(argv[1]);
    TestIncompletePreferences(argv[1]);
    std::cout << "Passed Windows ConfigCenter persistence and shared-host cases\n";
    return 0;
  } catch (const std::exception& failure) {
    std::cerr << failure.what() << '\n';
    return 1;
  }
}
