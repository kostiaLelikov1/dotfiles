#!/bin/bash
# Hyperkey: remap Caps Lock to Left Control (HID key code 224).
# The app is installed from the Brewfile. On a new Mac you still have to open it
# once, grant Accessibility access when macOS asks, and turn on "Launch on login".
set -euo pipefail

defaults write com.knollsoft.Hyperkey capsLockRemapped -bool true
defaults write com.knollsoft.Hyperkey capsLockKeycode -int 224
