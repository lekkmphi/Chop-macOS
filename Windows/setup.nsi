Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
!include "LogicLib.nsh"
!include "WinVer.nsh"

Name "Chớp ${VERSION}"
OutFile "dist/Chop-${VERSION}-Windows-x64-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Chop"
RequestExecutionLevel user
SetCompressor /SOLID lzma
VIProductVersion "${VERSION}.${BUILD}"
VIAddVersionKey "ProductName" "Chớp"
VIAddVersionKey "FileDescription" "Chớp for Windows Setup"
VIAddVersionKey "FileVersion" "${VERSION}.${BUILD}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "© 2026 Lê Kim Phi"
!define MUI_ICON "res/chop.ico"
!define MUI_UNICON "res/chop.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\Chop.exe"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Chop"
!define RUNKEY "Software\Microsoft\Windows\CurrentVersion\Run"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Vietnamese"
!insertmacro MUI_LANGUAGE "English"

LangString MainTitle ${LANG_VIETNAMESE} "Chớp và lối tắt trong Start"
LangString MainTitle ${LANG_ENGLISH} "Chớp and Start menu shortcut"
LangString StartupTitle ${LANG_VIETNAMESE} "Khởi động cùng Windows"
LangString StartupTitle ${LANG_ENGLISH} "Start with Windows"
LangString DesktopTitle ${LANG_VIETNAMESE} "Tạo lối tắt trên màn hình"
LangString DesktopTitle ${LANG_ENGLISH} "Create a desktop shortcut"
LangString CloseFirst ${LANG_VIETNAMESE} "Hãy lưu ảnh và thoát Chớp từ khay hệ thống trước khi tiếp tục."
LangString CloseFirst ${LANG_ENGLISH} "Save your work and quit Chớp from the system tray first."

Section "$(MainTitle)" app
 SectionIn RO
 SetOutPath "$INSTDIR"
 File "dist/Chop.exe"
 File "dist/THIRD-PARTY.txt"
 File "dist/LICENSE.txt"
 File "HUONG-DAN.txt"
 WriteUninstaller "$INSTDIR\Uninstall.exe"
 CreateShortcut "$SMPROGRAMS\Chớp.lnk" "$INSTDIR\Chop.exe"
 WriteRegStr HKCU "${UNKEY}" "DisplayName" "Chớp"
 WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "${VERSION}"
 WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\Chop.exe"
 WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
 WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
 WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
SectionEnd
Section "$(StartupTitle)" login
 WriteRegStr HKCU "${RUNKEY}" "Chop" '"$INSTDIR\Chop.exe" --tray'
SectionEnd
Section /o "$(DesktopTitle)" desktop
 CreateShortcut "$DESKTOP\Chớp.lnk" "$INSTDIR\Chop.exe"
SectionEnd
Section -finish
 ${IfNot} ${SectionIsSelected} ${login}
  DeleteRegValue HKCU "${RUNKEY}" "Chop"
 ${EndIf}
SectionEnd

!macro verifyClosed
 IfFileExists "$INSTDIR\Chop.exe" 0 done
 check:
 ClearErrors
 FileOpen $0 "$INSTDIR\Chop.exe" a
 IfErrors locked
 FileClose $0
 Goto done
 locked:
 MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "$(CloseFirst)" IDRETRY check
 Abort
 done:
!macroend
Function .onInit
 ${IfNot} ${RunningX64}
 ${OrIfNot} ${AtLeastWin10}
  MessageBox MB_ICONSTOP "Windows 10/11 x64 required."
  Abort
 ${EndIf}
 !insertmacro MUI_LANGDLL_DISPLAY
 !insertmacro verifyClosed
 ReadRegStr $1 HKCU "${UNKEY}" "DisplayName"
 ReadRegStr $2 HKCU "${RUNKEY}" "Chop"
 ${If} $1 != ""
 ${AndIf} $2 == ""
  !insertmacro UnselectSection ${login}
 ${EndIf}
FunctionEnd
Function un.onInit
 !insertmacro verifyClosed
FunctionEnd
Section "Uninstall"
 DeleteRegValue HKCU "${RUNKEY}" "Chop"
 DeleteRegKey HKCU "${UNKEY}"
 Delete "$DESKTOP\Chớp.lnk"
 Delete "$SMPROGRAMS\Chớp.lnk"
 Delete "$INSTDIR\Chop.exe"
 Delete "$INSTDIR\THIRD-PARTY.txt"
 Delete "$INSTDIR\LICENSE.txt"
 Delete "$INSTDIR\HUONG-DAN.txt"
 Delete "$INSTDIR\Uninstall.exe"
 RMDir "$INSTDIR"
SectionEnd
