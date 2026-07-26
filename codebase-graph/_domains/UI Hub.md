---
tags:
  - domain/ui
  - type/hub
---

# UI

HUD, menus, overlays, and interactive UI components.

## Classes

- [[MainMenu]] — Main menu (Control)
- [[GameHUD]] — In-game HUD (CanvasLayer)
- [[GameOverOverlay]] — SYSTEM FAILURE screen (ColorRect)
- [[PauseMenu]] — Pause overlay (ColorRect)
- [[SettingsMenu]] — Settings screen (Control)
- [[SettingsManager]] — Settings persistence autoload
- [[CorpoTerminal]] — Upgrade terminal between floors (PanelContainer)
- [[CyberpunkDialogueBalloon]] — Branching dialogue display (CanvasLayer)
- [[ButtonPrompt]] — Interaction prompt (Node2D)
- [[FloatingText]] — Damage numbers / floating text (Node2D)
- [[BotAnalyticsOverlay]] — Bot debug overlay (Control)
- [[TouchAnalogJoystick]] — Mobile virtual joystick (Control)
- [[MobileLayout]] — Mobile touch layout (Control)

## Scenes

- Main menu: `res://scenes/ui/main_menu.tscn`
- Terminal: `res://scenes/ui/corpo_terminal.tscn`
- Dialogue: `res://scenes/ui/cyberpunk_dialogue_balloon.tscn`

---

? Back to [[Eclipse Arena]]