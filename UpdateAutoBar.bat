
copy "%WOW_PROJECT_DIR%\libperiodictable\LibPeriodicTable-3.1\LibPeriodicTable-3.1.lua" ".\libs\LibPeriodicTable-3.1\LibPeriodicTable-3.1.lua"
xcopy "%WOW_PROJECT_DIR%\libperiodictable\LibPeriodicTable-3.1-Consumable" ".\libs\LibPeriodicTable-3.1-Consumable" /Y /S /I
xcopy "%WOW_PROJECT_DIR%\libperiodictable\LibPeriodicTable-3.1-Misc" ".\libs\LibPeriodicTable-3.1-Misc" /Y /S /I
xcopy "%WOW_PROJECT_DIR%\libperiodictable\LibPeriodicTable-3.1-Tradeskill" ".\libs\LibPeriodicTable-3.1-Tradeskill" /Y /S /I

xcopy "%WOW_PROJECT_DIR%\ThirdPartyLibs\ace3\AceConfig-3.0" ".\libs\AceConfig-3.0"  /Y /S /I
xcopy "%WOW_PROJECT_DIR%\ThirdPartyLibs\ace3\AceConsole-3.0" ".\libs\AceConsole-3.0"  /Y /S /I
xcopy "%WOW_PROJECT_DIR%\ThirdPartyLibs\ace3\AceGUI-3.0" ".\libs\AceGUI-3.0"  /Y /S /I

REM copy "%WOW_PROJECT_DIR%\MuffinUIToolkit\muffin_ui_toolkit.lua" ".\libs\"
REM copy "%WOW_PROJECT_DIR%\MuffinWhatsNew\muffin_whats_new.lua" ".\libs\"

REM copy "%WOW_PROJECT_DIR%\MuffinIcons\muffin.tga" ".\textures\"


REM xcopy "%WOW_PROJECT_DIR%\ThirdPartyLibs\libkeybound-1-0\LibKeyBound-1.0" ".\libs\LibKeyBound-1.0" /Y /S /I

pause
