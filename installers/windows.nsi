; Colombo Cruise installer for Windows. Build: makensis -DVERSION=1.0.0 installers/windows.nsi
!include "MUI2.nsh"
!ifndef VERSION
  !define VERSION "1.0.0"
!endif
Name "Colombo Cruise"
OutFile "..\build\ColomboCruise_Windows_Setup.exe"
Unicode True
InstallDir "$LOCALAPPDATA\Programs\Colombo Cruise"
InstallDirRegKey HKCU "Software\CodexusTechnologies\ColomboCruise" "Path"
RequestExecutionLevel user
SetCompressor /SOLID lzma
!define MUI_ICON "colombo_cruise.ico"
!define MUI_UNICON "colombo_cruise.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_WELCOMEPAGE_TITLE "Welcome to Colombo Cruise"
!define MUI_WELCOMEPAGE_TEXT "This will install Colombo Cruise on your computer. Click Next to continue."
!define MUI_FINISHPAGE_RUN "$INSTDIR\ColomboCruise.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Play Colombo Cruise now"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Colombo Cruise"
VIAddVersionKey "CompanyName" "Codexus Technologies"
VIAddVersionKey "FileDescription" "Colombo Cruise Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "Codexus Technologies"
!define UN "Software\Microsoft\Windows\CurrentVersion\Uninstall\ColomboCruise"
Section "Game"
  SetOutPath "$INSTDIR"
  File "..\build\windows\ColomboCruise.exe"
  File "colombo_cruise.ico"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\Colombo Cruise"
  CreateShortCut "$SMPROGRAMS\Colombo Cruise\Colombo Cruise.lnk" "$INSTDIR\ColomboCruise.exe" "" "$INSTDIR\colombo_cruise.ico"
  CreateShortCut "$DESKTOP\Colombo Cruise.lnk" "$INSTDIR\ColomboCruise.exe" "" "$INSTDIR\colombo_cruise.ico"
  WriteRegStr HKCU "Software\CodexusTechnologies\ColomboCruise" "Path" "$INSTDIR"
  WriteRegStr HKCU "${UN}" "DisplayName" "Colombo Cruise"
  WriteRegStr HKCU "${UN}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UN}" "Publisher" "Codexus Technologies"
  WriteRegStr HKCU "${UN}" "DisplayIcon" "$INSTDIR\colombo_cruise.ico"
  WriteRegStr HKCU "${UN}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
SectionEnd
Section "Uninstall"
  Delete "$INSTDIR\ColomboCruise.exe"
  Delete "$INSTDIR\colombo_cruise.ico"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Colombo Cruise.lnk"
  Delete "$SMPROGRAMS\Colombo Cruise\Colombo Cruise.lnk"
  RMDir "$SMPROGRAMS\Colombo Cruise"
  DeleteRegKey HKCU "${UN}"
  DeleteRegKey HKCU "Software\CodexusTechnologies\ColomboCruise"
SectionEnd
