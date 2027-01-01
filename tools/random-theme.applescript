-- Opens a new Terminal window using either a randomly chosen theme from
-- themes/, or (with probability generatedThemeChance) a brand-new theme whose
-- every color is randomized on the spot. Opens the .terminal file directly
-- (see below), so it works whether or not that theme has ever been imported
-- into Terminal's profile list - use tools/import-themes.sh separately if you
-- want every theme registered there too (e.g. to see them all in Terminal >
-- Settings > Profiles).
--
-- Compiled with (into the existing bundle, so its icon and Info.plist stay):
--   osacompile -o "tools/Popcorn Terminal.app/Contents/Resources/Scripts/main.scpt" tools/random-theme.applescript
--   codesign --force --deep -s - "tools/Popcorn Terminal.app"

use AppleScript version "2.4"
use framework "Foundation"
use framework "AppKit"
use scripting additions

-- Odds (0.0-1.0) of generating a fully random theme instead of picking one
-- from themes/. 0.05 = about 1 window in 20; 1.0 = always generate.
property generatedThemeChance : 0.05

-- Every color setting a Terminal profile has.
property colorKeys : {"BackgroundColor", "TextColor", "TextBoldColor", "CursorColor", "SelectionColor", ¬
	"ANSIBlackColor", "ANSIRedColor", "ANSIGreenColor", "ANSIYellowColor", ¬
	"ANSIBlueColor", "ANSIMagentaColor", "ANSICyanColor", "ANSIWhiteColor", ¬
	"ANSIBrightBlackColor", "ANSIBrightRedColor", "ANSIBrightGreenColor", "ANSIBrightYellowColor", ¬
	"ANSIBrightBlueColor", "ANSIBrightMagentaColor", "ANSIBrightCyanColor", "ANSIBrightWhiteColor"}

-- Shell command run in each new window to preview the theme as realistic
-- text: a prompt, ls output, a diff and log levels, which between them use
-- all 16 ANSI colors (black via the highlighted "match"), plain and bold text.
-- Background/cursor show on their own; selection needs a mouse drag.
property colorSwatchCommand : "printf '\\e[32muser@mac\\e[37m:\\e[34m~/code \\e[35m(main)\\e[0m $ ls\\n\\e[1;34msrc/\\e[0m  \\e[31mbuild.sh*\\e[0m  \\e[35mlink@\\e[0m  \\e[36mdata.json\\e[0m  \\e[33mnotes.txt\\e[0m  README.md\\n\\e[31m- let x = 1\\e[0m\\n\\e[32m+ let x = 2\\e[0m\\n\\e[90m12:04\\e[0m \\e[91mERROR\\e[0m \\e[93mWARN\\e[0m \\e[92mOK\\e[0m \\e[94mINFO\\e[0m \\e[95mDEBUG\\e[0m \\e[96mTRACE\\e[0m \\e[97mdone\\e[0m \\e[30;43mmatch\\e[0m \\e[1mbold\\e[0m\\n'"

-- Writes a .terminal file with every color in colorKeys set to a random RGB
-- value, archived the same way tools/iterm2terminal.swift does it.
on writeGeneratedTheme(themeName, themePath)
	set theme to current application's NSMutableDictionary's dictionary()
	repeat with colorKey in colorKeys
		set theColor to (current application's NSColor's colorWithCalibratedRed:(random number from 0.0 to 1.0) green:(random number from 0.0 to 1.0) blue:(random number from 0.0 to 1.0) alpha:1.0)
		set colorData to (current application's NSKeyedArchiver's archivedDataWithRootObject:theColor requiringSecureCoding:false |error|:(missing value))
		(theme's setObject:colorData forKey:(colorKey as text))
	end repeat
	(theme's setObject:themeName forKey:"name")
	(theme's setObject:"Window Settings" forKey:"type")
	(theme's setObject:2.04 forKey:"ProfileCurrentVersion")
	(theme's setObject:90 forKey:"columnCount")
	(theme's setObject:50 forKey:"rowCount")
	(theme's writeToFile:themePath atomically:true)
end writeGeneratedTheme

-- Resolve themes/ relative to this app's own location (repo-root/tools/this.app),
-- so it works regardless of where the repo was cloned to. Falls back to a fixed
-- path if the app has been moved out of the repo (e.g. into /Applications).
set posixAppPath to POSIX path of (path to me)
set themesFolder to ""
try
	set themesFolder to do shell script "cd " & quoted form of (posixAppPath & "/../../themes") & " && pwd"
end try
if themesFolder is "" then
	set themesFolder to "/Users/cheyenne/Documents/github/random/macos-terminal-themes/themes"
end if

if (random number from 0.0 to 1.0) < generatedThemeChance then
	-- Unique name per run, so Terminal never reuses an earlier generated
	-- profile's colors under the same name.
	set randomTheme to "Random " & (do shell script "openssl rand -hex 3")
	set randomThemePath to (do shell script "mktemp -d -t popcorn") & "/" & randomTheme & ".terminal"
	writeGeneratedTheme(randomTheme, randomThemePath)
else
	set themeFiles to paragraphs of (do shell script "ls " & quoted form of themesFolder & " | sed 's/\\.terminal$//'")

	set themeCount to count themeFiles
	set randomTheme to item (random number from 1 to themeCount) of themeFiles
	set randomThemePath to themesFolder & "/" & randomTheme & ".terminal"
end if

-- Open the .terminal file directly (same as double-clicking it) rather than
-- using Terminal's "make new window" / "settings set" AppleScript commands,
-- which have proven unreliable (intermittent "AppleEvent handler failed").
-- This is the same open-a-file mechanism the import loop above already uses.
tell application "Terminal" to set beforeCount to count windows
do shell script "open " & quoted form of randomThemePath
repeat 50 times
	tell application "Terminal" to set afterCount to count windows
	if afterCount > beforeCount then exit repeat
	delay 0.1
end repeat

tell application "Terminal"
	activate
	-- CLAUDE_CODE_DISABLE_TERMINAL_TITLE keeps the theme name in the title bar
	-- even if `claude` is run in this window - without it, Claude Code's own
	-- task-status title updates (OSC escape sequences) overwrite the custom
	-- title we set below. Exported only in this shell, not globally, so other
	-- Claude Code windows keep their normal live task-status titles.
	do script ("export THEME_PROFILE=" & quoted form of randomTheme & " CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1; echo " & quoted form of ("Terminal profile: " & randomTheme) & "; " & colorSwatchCommand) in front window
	-- Also surface the theme name in the window's title bar (alongside the
	-- existing echo/env var), so it's visible without looking at the shell.
	set custom title of front window to randomTheme
end tell
