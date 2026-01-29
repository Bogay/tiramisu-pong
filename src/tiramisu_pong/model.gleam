/// Game state types

import gleam/option
import tiramisu/geometry
import vec/vec2

pub type GameState {
  Menu
  Match
  Loading
  End(String)
}

pub type Model {
  Model(
    state: GameState,
    time: Float,
    left_paddle_y: Float,
    right_paddle_y: Float,
    // ball state
    ball_pos: vec2.Vec2(Float),
    ball_vec: vec2.Vec2(Float),
    // scores
    left_score: Int,
    right_score: Int,
    // assets
    font: option.Option(geometry.Font),
  )
}

pub type Msg {
  Tick
  BackgroundSet
  LeftPaddleCollide
  RightPaddleCollide
  UpWallCollide
  DownWallCollide
  LeftWallCollide
  RightWallCollide
  FontLoaded(geometry.Font)
  FontLoadError
}
