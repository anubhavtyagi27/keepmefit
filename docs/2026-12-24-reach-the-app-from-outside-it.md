# Reach meals and cooking from outside the app

**Date:** 2026-12-24 · **Status:** Current

## Context
Anubhav asked for the design to follow Liquid Glass and to use iOS features: widgets, the Dynamic Island, notifications and Control Center.

## Decision
- A widget extension with today's meals (with an "Ate it" button), the shopping list, three Control Center buttons and a cooking Live Activity.
- A cooking mode, one step at a time with a timer, which drives the Live Activity.
- App Shortcuts for Siri, Spotlight and the Action button.
- Widgets read a small snapshot in the app group. The database stays in the app's container.
- Buttons that change data are `LiveActivityIntent`s, which run in the app's process.
- Standard SwiftUI components, so the system supplies the glass. Custom glass only in cooking mode.

## Why
Moving the database into the app group would let widgets query it, but would move existing data and let two processes write it.

## Consequences
A new kind of change to meals or groceries has to call `Outside.refresh`, or widgets go stale.
