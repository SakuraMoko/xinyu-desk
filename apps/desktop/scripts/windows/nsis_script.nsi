; Set search path
!addincludedir "${__FILEDIR__}"

; Installer initial constants
!define PRODUCT_NAME "XinyuDesk"
!define DISPLAY_NAME "鑫钰desk"
!define PRODUCT_VERSION "${VERSION}"
!define PRODUCT_VERSION_NUMERIC "${VERSION_NUMERIC}"
!define PRODUCT_PUBLISHER "鑫钰desk"
!define PRODUCT_WEB_SITE "https://github.com/SakuraMoko/xinyu-desk"
!define UNINSTALL_REG_KEY "${PRODUCT_NAME}"
!define PRODUCT_SERVICE_NAME "XinyuDeskService"

; Installer icon path
!define MUI_ICON "${__FILEDIR__}\..\..\resources\windows\crossdesk.ico"

; Compression settings
SetCompressor /FINAL lzma

; Request admin privileges (needed to write HKLM)
RequestExecutionLevel admin

; ------ MUI Modern UI Definition ------
!include "MUI.nsh"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES

; Add run-after-install option
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Run ${DISPLAY_NAME}"
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchApp

!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_RESERVEFILE_INSTALLOPTIONS
; ------ End of MUI Definition ------

; Include LogicLib for process handling
!include "LogicLib.nsh"
!include "FileFunc.nsh"
Var UpdateMode

Function .onInit
    ${GetParameters} $0
    ClearErrors
    ${GetOptions} $0 "/XINYUDESK_UPDATE" $1
    StrCpy $UpdateMode 0
    ${IfNot} ${Errors}
        StrCpy $UpdateMode 1
    ${EndIf}
FunctionEnd

Name "${DISPLAY_NAME} ${PRODUCT_VERSION}"
OutFile "crossdesk-win-x64-${PRODUCT_VERSION}.exe"
VIProductVersion "${PRODUCT_VERSION_NUMERIC}"
VIAddVersionKey /LANG=2052 "CompanyName" "${DISPLAY_NAME}"
VIAddVersionKey /LANG=2052 "FileDescription" "${DISPLAY_NAME} Installer"
VIAddVersionKey /LANG=2052 "FileVersion" "${PRODUCT_VERSION}"
VIAddVersionKey /LANG=2052 "LegalCopyright" "Copyright (C) CrossDesk contributors"
VIAddVersionKey /LANG=2052 "OriginalFilename" "crossdesk-win-x64-${PRODUCT_VERSION}.exe"
VIAddVersionKey /LANG=2052 "ProductName" "${DISPLAY_NAME}"
VIAddVersionKey /LANG=2052 "ProductVersion" "${PRODUCT_VERSION}"
InstallDir "$PROGRAMFILES64\${PRODUCT_NAME}"
InstallDirRegKey HKCU "Software\${PRODUCT_NAME}" "InstallDir"
ShowInstDetails show

Section "MainSection"
    ; The updater has already coordinated shutdown. Never kill unrelated
    ; instances by name during an unattended upgrade.
    ${If} $UpdateMode = 1
        Goto installApp
    ${EndIf}
    ; Check if XinyuDesk is running
    StrCpy $1 "XinyuDesk.exe"
    
    nsProcess::_FindProcess "$1"
    Pop $R0
    ${If} $R0 = 0  ;
        MessageBox MB_ICONQUESTION|MB_YESNO "${DISPLAY_NAME} is running. Do you want to close it and continue the installation?" IDYES closeApp IDNO cancelInstall
    ${Else}
        Goto installApp
    ${EndIf}

closeApp:
    nsProcess::_KillProcess "$1"
    Pop $R0
    Sleep 500
    Goto installApp

cancelInstall:
    SetDetailsPrint both
    MessageBox MB_ICONEXCLAMATION|MB_OK "Installation has been aborted."
    Abort

installApp:
    ${If} ${FileExists} "$INSTDIR\CrossDesk.exe"
        MessageBox MB_ICONSTOP|MB_OK "Choose a separate folder. This folder contains CrossDesk."
        Abort
    ${EndIf}
    Call StopInstalledService

    SetOutPath "$INSTDIR"
    ; The signed release determines file versions, not filesystem timestamps.
    SetOverwrite on

    ; Main application executable path
    File "..\..\..\..\build\windows\x64\release\XinyuDesk.exe"
    File /oname=LICENSE-GPL-3.0.txt "..\..\..\..\LICENSE"
    File /oname=LICENSE-MiniRTC-LGPL-3.0.txt "..\..\..\..\deps\submodules\minirtc\LICENSE"
    File /oname=OPEN_SOURCE_NOTICE.txt "..\..\..\android\licenses\OPEN_SOURCE_NOTICE.txt"
    ; Bundle service-side binaries required by the Windows service flow
    File "..\..\..\..\build\windows\x64\release\xinyudesk_service.exe"
    File "..\..\..\..\build\windows\x64\release\xinyudesk_session_helper.exe"
    File "..\..\..\..\build\windows\x64\release\xinyudesk_privacy_cursor_helper.exe"
    File "..\..\..\..\build\windows\x64\release\xinyudesk_privacy_window.dll"
    File "..\..\..\..\build\windows\x64\release\xinyudesk_wgc_plugin.dll"
    ; Require the Slint runtime so an incomplete build cannot be packaged.
    File "..\..\..\..\build\windows\x64\release\slint_cpp.dll"
    ; Bundle the remaining runtime DLLs from the release output directory
    File /nonfatal /x xinyudesk_privacy_window.dll /x xinyudesk_wgc_plugin.dll /x slint_cpp.dll "..\..\..\..\build\windows\x64\release\*.dll"
    ; Amyuni usbmmidd_v2 virtual display driver for headless hosts. xmake
    ; copies apps\desktop\resources\windows\usbmmidd_v2 into the release
    ; output directory after building crossdesk; its License.txt ships with it.
    File /r "..\..\..\..\build\windows\x64\release\usbmmidd_v2"

    Call RegisterInstalledService

    ; Replace an existing per-user Run entry only after the new binary is in
    ; place. A fresh installation must not opt the user into auto-start.
    ClearErrors
    ExecWait '"$INSTDIR\XinyuDesk.exe" --autostart-migrate' $0
    ${If} ${Errors}
    ${OrIf} $0 != 0
        MessageBox MB_ICONEXCLAMATION|MB_OK "Could not migrate XinyuDesk auto-start. Open XinyuDesk and enable Auto Start again."
    ${EndIf}

    ; Write uninstall information
    WriteUninstaller "$INSTDIR\uninstall-xinyudesk.exe"

    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "DisplayName" "${DISPLAY_NAME}"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "UninstallString" '$\"$INSTDIR\uninstall-xinyudesk.exe$\"'
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "Publisher" "${PRODUCT_PUBLISHER}"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "URLInfoAbout" "${PRODUCT_WEB_SITE}"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "DisplayIcon" "$INSTDIR\XinyuDesk.exe"
    WriteRegDWORD HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "NoModify" 1
    WriteRegDWORD HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}" "NoRepair" 1
    WriteRegStr HKCU "Software\${PRODUCT_NAME}" "InstallDir" "$INSTDIR"
SectionEnd

Section -AdditionalIcons
    ; Replace shortcuts from the earlier branding when upgrading in place.
    Delete "$DESKTOP\${PRODUCT_NAME}.lnk"
    Delete "$SMPROGRAMS\${PRODUCT_NAME}.lnk"
    ; Desktop shortcut
    CreateShortCut "$DESKTOP\${DISPLAY_NAME}.lnk" "$INSTDIR\XinyuDesk.exe" "" "$INSTDIR\XinyuDesk.exe"

    ; Start menu shortcut
    CreateShortCut "$SMPROGRAMS\${DISPLAY_NAME}.lnk" "$INSTDIR\XinyuDesk.exe" "" "$INSTDIR\XinyuDesk.exe"
SectionEnd

Section "Uninstall"
    ; Check if XinyuDesk is running
    StrCpy $1 "XinyuDesk.exe"
    
    nsProcess::_FindProcess "$1"
    Pop $R0
    ${If} $R0 = 0
        MessageBox MB_ICONQUESTION|MB_YESNO "${DISPLAY_NAME} is running. Do you want to close it and uninstall?" IDYES closeApp IDNO cancelUninstall
    ${Else}
        Goto uninstallApp
    ${EndIf}

closeApp:
    nsProcess::_KillProcess "$1"
    Pop $R0
    Sleep 500
    Goto uninstallApp

cancelUninstall:
    SetDetailsPrint both
    MessageBox MB_ICONEXCLAMATION|MB_OK "Uninstallation has been aborted."
    Abort

uninstallApp:
    ClearErrors
    ExecWait '"$INSTDIR\XinyuDesk.exe" --autostart-uninstall' $0
    ${If} ${Errors}
    ${OrIf} $0 != 0
        MessageBox MB_ICONEXCLAMATION|MB_OK "Could not remove XinyuDesk auto-start. Remove any remaining XinyuDesk Autostart tasks in Task Scheduler."
    ${EndIf}
    Call un.UnregisterInstalledService
    ; Delete main executable and uninstaller
    Delete "$INSTDIR\XinyuDesk.exe"
    Delete "$INSTDIR\xinyudesk_updater.exe"
    Delete "$INSTDIR\xinyudesk_service.exe"
    Delete "$INSTDIR\xinyudesk_session_helper.exe"
    Delete "$INSTDIR\xinyudesk_privacy_cursor_helper.exe"
    Delete "$INSTDIR\xinyudesk_privacy_window.dll"
    Delete "$INSTDIR\xinyudesk_wgc_plugin.dll"
    Delete "$INSTDIR\slint_cpp.dll"
    Delete "$INSTDIR\uninstall-xinyudesk.exe"

    ; Leave the install directory before removing it
    SetOutPath "$TEMP"

    ; Remove our bundled driver files. The installed system driver is shared.
    RMDir /r "$INSTDIR\usbmmidd_v2"
    RMDir "$INSTDIR"

    ; Delete desktop and start menu shortcuts
    Delete "$DESKTOP\${DISPLAY_NAME}.lnk"
    Delete "$SMPROGRAMS\${DISPLAY_NAME}.lnk"

    ; Delete registry uninstall entry
    DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\${UNINSTALL_REG_KEY}"

    ; Delete remembered install dir
    DeleteRegKey HKCU "Software\${PRODUCT_NAME}"

    ; Remove this product's per-user data.
    RMDir /r "$APPDATA\${PRODUCT_NAME}"
    RMDir /r "$LOCALAPPDATA\${PRODUCT_NAME}"
SectionEnd

; ------ Functions ------
Function LaunchApp
    ${If} $UpdateMode = 1
        Return
    ${EndIf}
    Exec "$INSTDIR\XinyuDesk.exe"
FunctionEnd

Function .onInstFailed
    SetErrorLevel 1
FunctionEnd

Function StopInstalledService
    IfFileExists "$INSTDIR\XinyuDesk.exe" 0 stop_with_sc
    IfFileExists "$INSTDIR\xinyudesk_service.exe" 0 stop_with_sc

    DetailPrint "Stopping existing XinyuDesk service"
    ExecWait '"$INSTDIR\XinyuDesk.exe" --service-stop' $0
    ${If} $0 = 0
        Return
    ${EndIf}

stop_with_sc:
    DetailPrint "Stopping existing XinyuDesk service via Service Control Manager"
    ExecWait '"$SYSDIR\sc.exe" stop ${PRODUCT_SERVICE_NAME}' $0
    ${If} $0 != 0
    ${AndIf} $0 != 1060
    ${AndIf} $0 != 1062
        MessageBox MB_ICONSTOP|MB_OK "Failed to stop the existing XinyuDesk service. The installation will be aborted."
        Abort
    ${EndIf}
    Sleep 1500
FunctionEnd

Function RegisterInstalledService
    IfFileExists "$INSTDIR\XinyuDesk.exe" 0 missing_service_binary
    IfFileExists "$INSTDIR\xinyudesk_service.exe" 0 missing_service_binary
    IfFileExists "$INSTDIR\xinyudesk_session_helper.exe" 0 missing_service_binary

    DetailPrint "Registering XinyuDesk service"
    ExecWait '"$INSTDIR\XinyuDesk.exe" --service-install' $0
    ${If} $0 != 0
        MessageBox MB_ICONSTOP|MB_OK "Failed to register the XinyuDesk service. The installation will be aborted."
        Abort
    ${EndIf}

    ; Preserve an existing unattended opt-in and resume it after upgrades.
    ; A fresh install still registers the ordinary on-demand lock-screen service.
    SetRegView 64
    ReadRegDWORD $1 HKLM "Software\${PRODUCT_NAME}\Unattended" "Enabled"
    SetRegView 32
    ${If} $1 = 1
        ExecWait '"$INSTDIR\XinyuDesk.exe" --service-start' $0
        ${If} $0 != 0
            MessageBox MB_ICONEXCLAMATION|MB_OK "Could not restart the unattended host. Run XinyuDesk.exe --service-start from an administrator terminal."
        ${EndIf}
    ${EndIf}
    DetailPrint "XinyuDesk service registered"

    Return

missing_service_binary:
    MessageBox MB_ICONSTOP|MB_OK "XinyuDesk service files are missing from the installer package. The installation will be aborted."
    Abort
FunctionEnd

Function un.UnregisterInstalledService
    ; Also disarm unattended startup when removal must fall back to sc.exe.
    SetRegView 64
    DeleteRegKey HKLM "Software\${PRODUCT_NAME}\Unattended"
    SetRegView 32
    IfFileExists "$INSTDIR\XinyuDesk.exe" 0 unregister_with_sc

    DetailPrint "Stopping XinyuDesk service"
    ExecWait '"$INSTDIR\XinyuDesk.exe" --service-stop' $0
    ${If} $0 = 0
        DetailPrint "Removing XinyuDesk service"
        ExecWait '"$INSTDIR\XinyuDesk.exe" --service-uninstall' $0
        ${If} $0 = 0
            Return
        ${EndIf}
    ${EndIf}

unregister_with_sc:
    DetailPrint "Removing XinyuDesk service via Service Control Manager"
    ExecWait '"$SYSDIR\sc.exe" stop ${PRODUCT_SERVICE_NAME}' $0
    ${If} $0 != 0
    ${AndIf} $0 != 1060
    ${AndIf} $0 != 1062
        MessageBox MB_ICONSTOP|MB_OK "Failed to stop the XinyuDesk service. Uninstall will be aborted."
        Abort
    ${EndIf}
    Sleep 1500

    ExecWait '"$SYSDIR\sc.exe" delete ${PRODUCT_SERVICE_NAME}' $0
    ${If} $0 != 0
    ${AndIf} $0 != 1060
        MessageBox MB_ICONSTOP|MB_OK "Failed to remove the XinyuDesk service. Uninstall will be aborted."
        Abort
    ${EndIf}
FunctionEnd
