# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack

Existing UIKit app (AppDelegate + SceneDelegate) hosting SwiftUI in ContentView. iOS 17, Swift 5.9+. CocoaPods stays installed and is not part of the game. SceneDelegate stays as the window host.

## Users

A player managing a club in short sessions: they sign players, leave training running, come back for coins, and step into a match when they want to influence the score.

## Product Purpose

An idle sports manager. The squad earns coins while the app is closed. Matches are short and active: at critical moments the player taps a gamepad control to score. Wins move a silver cup toward a golden crown.

## Positioning

The match is not a spectator sim. The decisive action is a timed gamepad tap, and the roster is a set of rated player cards whose overall rating changes both match odds and idle income.

## Operating Context

Phone, portrait, one hand, sessions of about a minute. Training income accrues away from the app and is claimed on return. Four teaching screens run once before the club.

## Capabilities and Constraints

- SwiftData models: PlayerCard (id, name, overall, price, isInTeam) and GameState (coins, wins, crownLevel). crownLevel 0 is the silver cup, 1 is the golden crown.
- Screens: first-run teaching, club home, shop grid, match with timer and gamepad prompt, trophy room with crown progress.
- All interface copy is English.
- The application name is not shown on any screen.
- New screens are SwiftUI. The UIKit entry and SceneDelegate stay in place.
- Files live in Models, Design, and Views. Theme.swift stays at the app root.
- Starting coins are enough to sign one low-rated player. Five wins award the crown.

## Brand Commitments

Night-arena scene. Deep black field, crimson accent, silver metal, gold for the crown and high ratings. Player cards carry an "F" mark. The product name is withheld from every screen.

## Evidence on Hand

No store listing, icon master, or licensed roster is in the repo. Player names in the shop are fictional. Do not present them as real athletes.

## Product Principles

- The club should be readable in one glance: trophy, coins, squad, next action.
- Idle income is a return reward, not a second game.
- A match stays playable with an empty squad so the gamepad lesson is not blocked.
- Teaching copy states the action. It does not name the product.
- Portrait only. Nothing important sits under the home indicator or the status bar.
