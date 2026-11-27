' ExeForge hidden build launcher for The Shooter (FPS)
' Launches build.ps1 in a completely hidden PowerShell window (no CMD/console).
Set WshShell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
workDir = fso.GetParentFolderName(WScript.ScriptFullName)
lockPath = fso.BuildPath(workDir, ".exeforge-build.lock")
On Error Resume Next
Set lockFile = fso.CreateTextFile(lockPath, False)
If Err.Number <> 0 Then
  MsgBox "A build is already running, or the build lock could not be created. If no build is running, remove .exeforge-build.lock and try again.", 48, "ExeForge"
  WScript.Quit 1
End If
On Error GoTo 0
lockFile.Close
psPath = fso.BuildPath(workDir, "build.ps1")
On Error Resume Next
WshShell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & psPath & """", 0, False
If Err.Number <> 0 Then
  fso.DeleteFile lockPath, True
  MsgBox "Could not start the build window. Please check that PowerShell is available.", 16, "ExeForge"
End If
On Error GoTo 0
