& 'D:\Git\bin\git.exe' add .
& 'D:\Git\bin\git.exe' commit -m "Auto commit: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
& 'D:\Git\bin\git.exe' push origin main