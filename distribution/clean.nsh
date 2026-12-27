# Only descend into the known Godot caches. Never follow directory links.
Var DataRoot
Var CleanupFailed
Function un.Cache
  Exch $0
  Push $1
  Push $2
  Push $3
  System::Call 'kernel32::GetFileAttributesW(w r0)i.r3'
  StrCmp $3 -1 end
  IntOp $3 $3 & 0x410
  StrCmp $3 16 0 unsafe
  FindFirst $1 $2 "$0\*"
  loop:
    StrCmp $2 "" finished
    StrCmp $2 "." next
    StrCmp $2 ".." next
    System::Call 'kernel32::GetFileAttributesW(w "$0\$2")i.r3'
    IntOp $3 $3 & 0x410
    StrCmp $3 16 sub
    StrCmp $3 0 0 skiplink
    ClearErrors
    Delete "$0\$2"
    IfErrors skiplink next
    sub:
      Push "$0\$2"
      Call un.Cache
      Goto next
    skiplink:
      StrCpy $CleanupFailed 1
    next:
      FindNext $1 $2
      Goto loop
  finished:
    FindClose $1
    ClearErrors
    RMDir "$0"
    IfErrors unsafe end
  unsafe:
    StrCpy $CleanupFailed 1
  end:
    Pop $3
    Pop $2
    Pop $1
    Pop $0
FunctionEnd

Function un.CleanData
  StrCpy $CleanupFailed 0
  StrCpy $DataRoot "$APPDATA\Godot\app_userdata\V1 Desktop"
  StrCmp $APPDATA "" failed
  StrCpy $0 "$APPDATA\Godot"
  check:
    System::Call 'kernel32::GetFileAttributesW(w r0)i.r1'
    StrCmp $1 -1 done
    IntOp $1 $1 & 0x410
    StrCmp $1 16 0 failed
    StrCmp $0 "$DataRoot" clean
    StrCmp $0 "$APPDATA\Godot" 0 last
    StrCpy $0 "$0\app_userdata"
    Goto check
    last:
    StrCpy $0 "$DataRoot"
    Goto check
  clean:
    ClearErrors
    Delete "$DataRoot\releases.cfg"
    Delete "$DataRoot\holiday.cfg"
    Delete "$DataRoot\holiday_opened_v1"
    Delete "$DataRoot\match.key"
    Delete "$DataRoot\WindowEdges-????????????.exe"
    IfErrors failed
    Push "$DataRoot\logs"
    Call un.Cache
    Push "$DataRoot\shader_cache"
    Call un.Cache
    Push "$DataRoot\objectdb_snapshots"
    Call un.Cache
    # Leave unrelated files and their containing directory untouched.
    RMDir "$DataRoot"
    Goto done
  failed:
    StrCpy $CleanupFailed 1
  done:
    ClearErrors
FunctionEnd

