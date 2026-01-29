# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A Pong game written in Gleam using the Tiramisu game engine (Three.js-based). Targets JavaScript/browser via Lustre.

## Commands

```sh
gleam run          # Run the dev server
gleam test         # Run tests with gleeunit
gleam build        # Build the project
```

For development with hot-reloading, use `lustre_dev_tools` (included in dev dependencies).

## Architecture

The game follows the Elm Architecture (Model-View-Update) via Tiramisu:

- **Model** (`tiramisu_pong.gleam`): Contains all game state - paddles, ball position/velocity, scores, game state enum (Menu/Match/Loading/End)
- **Messages** (`Msg` type): Events like `Tick`, collision events, input handling
- **Update functions**: State transitions split by game state (`update_menu`, `update_match`, `update_loading`)
- **View functions**: Scene graph construction (`view_menu`, `view_match`, `view_end`)

### Key Dependencies

- `tiramisu`: Game engine wrapping Three.js for Gleam
- `lustre`: Elm-like architecture for Gleam
- `vec`: Vector math library
- `gleam_community/maths`: Math functions (pi, sin, cos)

### Rendering

Uses 2D orthographic camera with Three.js geometry primitives (planes for paddles, circles for ball, text geometry for UI). Scene is composed declaratively in view functions.

### Input

Left paddle: W/S keys. Right paddle: AI-controlled (follows ball Y position).

## Nix Environment

```sh
nix develop  # Enter dev shell with gleam, erlang, rebar3
```
