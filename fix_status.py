with open('lib/screens/home_screen.dart', 'r', encoding='utf-8') as f:
    content = f.read()
old = "debugWhisperRaw.length > 22 ? '\…' : state.debugWhisperRaw"
new = "debugWhisperRaw.length > 25 ? state.debugWhisperRaw.substring(0, 25) : state.debugWhisperRaw"
content = content.replace(old, new)
with open('lib/screens/home_screen.dart', 'w', encoding='utf-8') as f:
    f.write(content)
print('Done')
