const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { test } = require("node:test");

const root = path.join(__dirname, "..");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");
const desktop = (file) => read("apps/desktop/src/" + file);
const windows = (file) => desktop("platform/windows/" + file);
const resources = (file) => read("apps/desktop/resources/windows/" + file);
const installer = read("apps/desktop/scripts/windows/nsis_script.nsi");
const workflow = read(".github/workflows/build.yml");

test("Windows user paths and autostart use the product's own identity", () => {
  assert.ok(fs.existsSync(path.join(root, "apps/desktop/src/platform/desktop_identity.h")),
    "Windows consumers need an isolated product identity");
  const identity = desktop("platform/desktop_identity.h");
  assert.match(identity, /#ifdef _WIN32\s+inline constexpr char kDesktopAppName\[\] = "XinyuDesk"/);
  for (const file of [
    "app/main.cpp",
    "gui/application/gui_application.cpp",
    "platform/windows/gui/application/unattended_application.cpp",
    "platform/windows/service/service_host.cpp",
    "platform/windows/service/autostart_control.cpp",
    "platform/windows/service/autostart_state.cpp",
    "platform/windows/service/session_helper_main.cpp",
    "platform/windows/screen_capturer/wgc_plugin_entry.cpp",
    "config_center/config_center.cpp",
    "platform/single_instance.h",
  ]) {
    const source = desktop(file);
    assert.doesNotMatch(source, /(?:PathManager|GetCachePath|Autostart[A-Za-z]*|application)\s*\(?(?:>\()?\s*(?:=\s*)?"CrossDesk"/, file);
    assert.match(source, /kDesktopAppName/, file);
  }
  assert.match(windows("path_backend.cpp"), /FOLDERID_LocalAppData\) \/ app_name \/ "cache"/);
  assert.match(windows("path_backend.cpp"), /std::filesystem::path\("cache"\) \/ app_name/);
  assert.match(windows("path_backend.cpp"), /FOLDERID_LocalAppData\) \/ app_name \/ "logs"/);
  assert.match(windows("path_backend.cpp"), /FOLDERID_RoamingAppData\) \/ app_name/);
  assert.match(desktop("path_manager/path_manager.cpp"), /GetPortableRootPath\(\) \/ "data"/);
  assert.match(desktop("path_manager/path_manager.cpp"), /GetPortableRootPath\(\) \/ "logs"/);
});

test("Windows service, named objects and shell identity stay in the XinyuDesk namespace", () => {
  const contracts = {
    "service/service_host.h": ["XinyuDeskService", "pipe\\\\XinyuDeskService"],
    "service/unattended_config.cpp": ["XinyuDesk", "Unattended"],
    "service/service_host.cpp": [
      "XinyuDeskServiceLifetime-", "XinyuDeskSessionHelperStop-",
      "XinyuDeskSecureInputHelperStop-", "kUnattendedStopEventPrefix",
    ],
    "service/session_helper_shared.h": [
      "XinyuDeskSessionHelper-", "XinyuDeskSecureInputHelper-",
      "XinyuDeskSecureDesktopFrame-", "XinyuDeskSecureDesktopFrameReady-",
    ],
    "service/local_host_channel.cpp": ["XinyuDesk.Host."],
    "gui/instance_activation.cpp": ["XinyuDesk.InstanceActivationWindow", "XinyuDesk.ActivateMainWindow.v1"],
    "gui/session_end_observer.cpp": ["XinyuDesk.SessionEndObserver"],
    "gui/window_taskbar.cpp": ["XinyuDesk.RemoteControl"],
    "runtime_daemon.cpp": ["XinyuDesk.RuntimeDaemon"],
    "clipboard.cpp": ["XinyuDeskClipboardMonitor"],
    "clipboard_file_offer.cpp": ["XinyuDeskFileClipboard"],
    "privacy/privacy_backend_win.cpp": ["XinyuDesk.PrivacyWindow"],
    "privacy/band_module/main.cpp": ["XinyuDesk.HighBandPrivacy"],
    "privacy/privacy_band_ipc.h": ["XINYUDESK_PRIVACY_BAND_BOOTSTRAP"],
    "updater/update_platform.cpp": ["XinyuDeskUpdate-", "kCrossDeskServiceName"],
    "virtual_display/usbmmidd_policy.h": ["XinyuDesk"],
  };
  for (const [file, values] of Object.entries(contracts)) {
    const source = windows(file);
    for (const value of values) {
      assert.ok(source.includes(value), file + " must use " + value);
    }
    assert.doesNotMatch(source, /(?:Global|pipe)\\\\CrossDesk|SOFTWARE\\\\CrossDesk/i, file);
  }
  const windowsTree = path.join(root, "apps/desktop/src/platform/windows");
  for (const file of fs.readdirSync(windowsTree, { recursive: true })) {
    if (!/\.(cpp|h)$/.test(file)) continue;
    const source = fs.readFileSync(path.join(windowsTree, file), "utf8");
    assert.ok(!/(?:Global|Local|pipe)\\\\CrossDesk|SOFTWARE\\\\CrossDesk/i.test(source),
      file + " must not address official Windows objects");
  }
  assert.match(desktop("app/main.cpp"), /kUnattendedStopEventPrefix/);
  assert.match(windows("service/shared_identity.cpp"), /private_file::Write\(cache \/ "config\.ini", result->host_config_\)/);
  assert.match(windows("gui/application/unattended_application.cpp"), /cache_path_ = shared_identity_->CachePath\(\).string\(\)/);
  assert.match(desktop("gui/runtime/gui_runtime.cpp"), /ApplySharedHostConfig\(identity->HostConfig\(\)\)/);
  assert.match(desktop("gui/runtime/gui_runtime.cpp"), /Publish\(include_config \? config_center_->ExportSharedHostConfig\(\)/);
});

test("installer and portable job package the same isolated Windows binaries", () => {
  assert.match(installer, /!define PRODUCT_NAME "XinyuDesk"/);
  assert.match(installer, /!define PRODUCT_SERVICE_NAME "XinyuDeskService"/);
  assert.match(installer, /InstallDir "\$PROGRAMFILES64\\\$\{PRODUCT_NAME\}"/);
  assert.match(installer, /!define UNINSTALL_REG_KEY "\$\{PRODUCT_NAME\}"/);
  assert.match(installer, /WriteUninstaller "\$INSTDIR\\uninstall-xinyudesk\.exe"/);
  assert.match(installer, /Software\\\$\{PRODUCT_NAME\}\\Unattended/);
  assert.match(installer, /RMDir \/r "\$APPDATA\\\$\{PRODUCT_NAME\}"/);
  assert.match(installer, /RMDir \/r "\$LOCALAPPDATA\\\$\{PRODUCT_NAME\}"/);
  assert.match(installer, /\$\{If\} \$\{FileExists\} "\$INSTDIR\\CrossDesk\.exe"[\s\S]*?Abort/);
  assert.doesNotMatch(installer, /RMDir \/r "\$INSTDIR"/);
  assert.doesNotMatch(installer, /un\.RemoveUsbmmiddDriver|remove usbmmidd/);
  const targets = read("apps/desktop/xmake/targets.lua");
  const binaries = [
    ["XinyuDesk.exe", "crossdesk.rc"],
    ["xinyudesk_service.exe", "crossdesk_service.rc"],
    ["xinyudesk_session_helper.exe", "crossdesk_session_helper.rc"],
    ["xinyudesk_privacy_cursor_helper.exe", "crossdesk_privacy_cursor_helper.rc"],
    ["xinyudesk_privacy_window.dll", "crossdesk_privacy_window.rc"],
    ["xinyudesk_wgc_plugin.dll", "wgc_plugin.rc"],
  ];
  for (const [binary, resource] of binaries) {
    assert.ok(targets.includes('set_basename("' + binary.replace(/\.[^.]+$/, "") + '")'), binary);
    assert.ok(installer.includes("\\" + binary + '"'), binary);
    assert.ok(workflow.includes('"' + binary + '"'), binary);
    assert.ok(resources(resource).includes('"' + binary + '"'), resource);
  }
  assert.match(installer, /OutFile "crossdesk-win-x64-\$\{PRODUCT_VERSION\}\.exe"/);
  assert.match(workflow, /crossdesk-win-x64-\$\{\{ env\.VERSION_NUM \}\}\.exe/);
  assert.match(workflow, /crossdesk-win-x64-portable-\$\{\{ env\.VERSION_NUM \}\}\.zip/);
});

test("all clients repair an incomplete custom endpoint as a pair and preserve the explicit official choice", () => {
  const config = desktop("config_center/config_center.cpp");
  assert.match(config, /kPresetSignalHost\[\] = "desk\.dianchuang\.club"/);
  assert.match(config, /kPresetSignalPort = 443/);
  assert.match(config, /enable_self_hosted_ = true;\s+signal_server_host_ = kPresetSignalHost;\s+signal_server_port_ = kPresetSignalPort;/);
  assert.match(config, /ReadSignalEndpoint\(\*ini_, section_, enable_self_hosted_/);
  assert.match(config, /ReadSignalEndpoint\(host, section_, self_hosted/);
  assert.match(config, /return \{kPresetSignalHost, kPresetSignalPort, true\};/);
  assert.match(config, /if \(endpoint\.uses_preset\) \{\s+ini_->SetValue\(section_, "signal_server_host"[\s\S]+?persist_config_migration = true;/);
  assert.match(config, /StoreValues\(\{\{"enable_self_hosted", enabled \? "true" : "false"\}\}\)/);
  const android = read("apps/android/app/src/main/java/cn/crossdesk/mobile/MainActivity.java");
  assert.match(android, /SignalServerConfiguration\.load\(preferences\.getAll\(\)\)/);
  assert.match(android, /SignalServerConfiguration\.OFFICIAL/);
  assert.doesNotMatch(android, /firstServerConfiguration/);
  const swift = read("apps/ios/CrossDeskMobile/RemoteSessionModel.swift");
  assert.match(swift, /static let preset = Self\(host: "desk\.dianchuang\.club", signalPort: 443\)/);
  assert.match(swift, /if \(saved\["enabled"\] as\? Bool\) == false \{ return nil \}/);
  assert.match(swift, /contains\(port\) else \{ return preset \}/);
});
