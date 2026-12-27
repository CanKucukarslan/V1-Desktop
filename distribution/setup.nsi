Unicode true
RequestExecutionLevel user
Name "V1 Desktop"
OutFile "out\Payload.exe"
InstallDir "$LOCALAPPDATA\Programs\V1 Desktop"
SilentInstall silent
SetCompressor /SOLID lzma
ManifestDPIAware true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\V1DesktopPet"
!define MUI_ICON "..\native\v1.ico"
!define MUI_UNICON "..\native\v1.ico"
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "German"
!insertmacro MUI_LANGUAGE "Italian"
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "Japanese"
!insertmacro MUI_LANGUAGE "Turkish"

LangString un.Busy ${LANG_ENGLISH} "Exit V1 Desktop from its tray menu, then try again."
LangString un.Cleanup ${LANG_ENGLISH} "Could not remove V1 data. Close V1 and check this folder."
LangString un.Busy ${LANG_GERMAN} "Beende V1 Desktop über das Symbol im Infobereich und versuche es erneut."
LangString un.Cleanup ${LANG_GERMAN} "V1-Daten konnten nicht entfernt werden. Schließe V1 und prüfe diesen Ordner."
LangString un.Busy ${LANG_ITALIAN} "Chiudi V1 Desktop dall’area di notifica e riprova."
LangString un.Cleanup ${LANG_ITALIAN} "Impossibile rimuovere i dati di V1. Chiudi V1 e controlla la cartella."
LangString un.Busy ${LANG_SIMPCHINESE} "请从系统托盘退出 V1 Desktop，然后重试。"
LangString un.Cleanup ${LANG_SIMPCHINESE} "无法删除 V1 数据。请关闭 V1 并检查此文件夹。"
LangString un.Busy ${LANG_JAPANESE} "通知領域から V1 Desktop を終了し、もう一度お試しください。"
LangString un.Cleanup ${LANG_JAPANESE} "V1 のデータを削除できません。V1 を終了し、このフォルダーを確認してください。"
LangString un.Busy ${LANG_TURKISH} "Bildirim alanındaki V1 simgesinden çıkış yapıp tekrar dene."
LangString un.Cleanup ${LANG_TURKISH} "V1 verileri temizlenemedi. V1’i kapatıp bu klasörü kontrol et."

Var Params
Var Opt
Function un.onInit
  ReadRegStr $0 HKCU "${KEY}" "Language"
  StrCmp $0 "" +2
  StrCpy $LANGUAGE $0
FunctionEnd

Section
  SetShellVarContext current
  ${GetParameters} $Params
  ${GetOptions} $Params "/LANG=" $Opt
  StrCmp $Opt "" +2
  StrCpy $LANGUAGE $Opt
  SetOutPath "$INSTDIR"
  SetOverwrite on
  ClearErrors
  File "/oname=V1-Desktop.new" "out\V1-Desktop.exe"
  IfErrors fail
  File "..\LICENSE"
  File "..\NOTICE.txt"
  File "Godot-LICENSE.txt"
  File "Godot-COPYRIGHT.txt"
  IfErrors fail
  IfFileExists "$INSTDIR\V1-Desktop.exe" 0 deploy
  Delete "$INSTDIR\V1-Desktop.previous"
  ClearErrors
  Rename "$INSTDIR\V1-Desktop.exe" "$INSTDIR\V1-Desktop.previous"
  IfErrors fail
  deploy:
  ClearErrors
  Rename "$INSTDIR\V1-Desktop.new" "$INSTDIR\V1-Desktop.exe"
  IfErrors rollback
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  IfErrors rollback
  WriteRegStr HKCU "${KEY}" "Publisher" "2sixmcht"
  WriteRegStr HKCU "${KEY}" "DisplayName" "V1 Desktop"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\V1-Desktop.exe,0"
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
  WriteRegStr HKCU "${KEY}" "Language" "$LANGUAGE"
  IfErrors rollback
  ${GetOptions} $Params "/SHORTCUT=" $Opt
  StrCmp $Opt "0" noDesktop
  ClearErrors
  CreateShortcut "$DESKTOP\V1 Desktop.lnk" "$INSTDIR\V1-Desktop.exe"
  IfErrors rollback
  Goto startOption
  noDesktop:
  Push "$DESKTOP\V1 Desktop.lnk"
  Call OwnedLink
  startOption:
  ${GetOptions} $Params "/STARTUP=" $Opt
  StrCmp $Opt "1" startup
  StrCmp $Opt "0" 0 holiday
  Push "$SMSTARTUP\V1 Desktop.lnk"
  Call OwnedLink
  Goto holiday
  startup:
  ClearErrors
  CreateShortcut "$SMSTARTUP\V1 Desktop.lnk" "$INSTDIR\V1-Desktop.exe"
  IfErrors rollback
  holiday:
  ${GetOptions} $Params "/HOLIDAY=" $Opt
  StrCmp $Opt "0" winterOff
  StrCmp $Opt "1" 0 commit
  StrCpy $Opt "true"
  Goto winter
  winterOff:
  StrCpy $Opt "false"
  winter:
  ClearErrors
  CreateDirectory "$APPDATA\Godot\app_userdata\V1 Desktop"
  FileOpen $0 "$APPDATA\Godot\app_userdata\V1 Desktop\holiday.cfg" w
  IfErrors rollback
  FileWrite $0 "[holiday]$\r$\nenabled=$Opt$\r$\n"
  FileClose $0
  IfErrors rollback
  commit:
  ClearErrors
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "1.2.0"
  IfErrors rollback
  Delete "$INSTDIR\V1-Desktop.previous"
  Goto done
  rollback:
  Delete "$INSTDIR\V1-Desktop.exe"
  Rename "$INSTDIR\V1-Desktop.previous" "$INSTDIR\V1-Desktop.exe"
  fail:
  Delete "$INSTDIR\V1-Desktop.new"
  SetErrorLevel 2
  Abort
  done:
SectionEnd

# Remove only shortcuts that actually point to this installation.
Function OwnedLink
  Pop $0
  IfFileExists "$0" 0 done
  System::Call 'ole32::CoCreateInstance(g "{00021401-0000-0000-C000-000000000046}",p0,i1,g "{000214F9-0000-0000-C000-000000000046}",*p.r1)i.r2'
  StrCmp $2 0 0 done
  System::Call '$1->0(g "{0000010b-0000-0000-C000-000000000046}",*p.r3)i.r2'
  StrCmp $2 0 0 release
  System::Call '$3->5(w r0,i0)i.r2'
  System::Call '$3->2()'
  StrCmp $2 0 0 release
  System::Call '$1->3(w .r4,i ${NSIS_MAX_STRLEN},p0,i0)i.r2'
  StrCmp $2 0 0 release
  StrCmp $4 "$INSTDIR\V1-Desktop.exe" 0 release
  Delete "$0"
  release:
  System::Call '$1->2()'
  done:
FunctionEnd

# Remove only shortcuts that actually point to this installation.
Function un.OwnedLink
  Pop $0
  IfFileExists "$0" 0 done
  System::Call 'ole32::CoCreateInstance(g "{00021401-0000-0000-C000-000000000046}",p0,i1,g "{000214F9-0000-0000-C000-000000000046}",*p.r1)i.r2'
  StrCmp $2 0 0 done
  System::Call '$1->0(g "{0000010b-0000-0000-C000-000000000046}",*p.r3)i.r2'
  StrCmp $2 0 0 release
  System::Call '$3->5(w r0,i0)i.r2'
  System::Call '$3->2()'
  StrCmp $2 0 0 release
  System::Call '$1->3(w .r4,i ${NSIS_MAX_STRLEN},p0,i0)i.r2'
  StrCmp $2 0 0 release
  StrCmp $4 "$INSTDIR\V1-Desktop.exe" 0 release
  Delete "$0"
  release:
  System::Call '$1->2()'
  done:
FunctionEnd

!include "clean.nsh"
Section "Uninstall"
  SetShellVarContext current
  IfFileExists "$INSTDIR\V1-Desktop.exe" 0 clean
  # Check for a running copy before touching user data. Keep the app on cleanup errors.
  System::Call 'kernel32::CreateFileW(w "$INSTDIR\V1-Desktop.exe",i 0x40000000,i 0,p0,i 3,i 0,p0)p.r0'
  StrCmp $0 -1 busy
  System::Call 'kernel32::CloseHandle(p r0)'
  Goto clean
  busy:
  MessageBox MB_ICONSTOP "$(un.Busy)" /SD IDOK
  SetErrorLevel 2
  Abort
  clean:
  Call un.CleanData
  StrCmp $CleanupFailed 0 shortcuts
  MessageBox MB_ICONSTOP "$(un.Busy)" /SD IDOK
  SetErrorLevel 2
  Abort
  shortcuts:
  ClearErrors
  Delete "$INSTDIR\V1-Desktop.exe"
  IfErrors busy
  Push "$DESKTOP\V1 Desktop.lnk"
  Call un.OwnedLink
  Push "$SMSTARTUP\V1 Desktop.lnk"
  Call un.OwnedLink
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\NOTICE.txt"
  Delete "$INSTDIR\Godot-LICENSE.txt"
  Delete "$INSTDIR\Godot-COPYRIGHT.txt"
  Delete "$INSTDIR\V1-Desktop.previous"
  Delete "$INSTDIR\V1-Desktop.new"
  DeleteRegKey HKCU "${KEY}"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd




