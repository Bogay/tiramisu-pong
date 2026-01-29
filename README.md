# tiramisu-pong

A classic Pong game built with [Gleam](https://gleam.run) and the [Tiramisu](https://hexdocs.pm/tiramisu/) game engine.

## Running

Start the development server:

```sh
gleam run -m lustre/dev start
```

Then open http://localhost:1234 in your browser.

## Controls

- **Left paddle**: W (up) / S (down)
- **Right paddle**: AI-controlled
- **Start game**: Enter
- **Restart after game ends**: Enter

## Development

```sh
gleam build  # Build the project
gleam test   # Run tests
```

## Architecture

The game follows the MVU (Model-View-Update) pattern via Tiramisu:

- **Model**: Game state including paddle positions, ball physics, scores
- **Update**: State transitions for tick events, collisions, input handling
- **View**: Declarative scene graph with 2D orthographic camera
