/// 2D Pong Game - Entry point

import gleam/float
import gleam/option.{None}
import gleam_community/maths
import tiramisu
import tiramisu/effect.{type Effect}
import tiramisu/geometry
import tiramisu_pong/config
import tiramisu_pong/model.{type Model, type Msg, FontLoadError, FontLoaded, Loading, Model}
import tiramisu_pong/update
import tiramisu_pong/view
import vec/vec2

pub fn main() -> Nil {
  let assert Ok(Nil) =
    tiramisu.application(init:, update: update.update, view: view.view)
    |> tiramisu.start("#app", tiramisu.Window(config.canvas_size()), None)
  Nil
}

fn init(_ctx: tiramisu.Context) -> #(Model, Effect(Msg), option.Option(_)) {
  // Load Helvetiker font from Three.js CDN
  let load_effect =
    geometry.load_font(
      "https://raw.githubusercontent.com/mrdoob/three.js/dev/examples/fonts/helvetiker_regular.typeface.json",
      FontLoaded,
      FontLoadError,
    )

  let tau = 2.0 *. maths.pi()
  let angle = float.random() *. tau
  let x = config.init_ball_move_speed *. maths.cos(angle)
  let y = config.init_ball_move_speed *. maths.sin(angle)

  #(
    Model(
      state: Loading,
      time: 0.0,
      left_paddle_y: 0.0,
      right_paddle_y: 0.0,
      ball_pos: vec2.Vec2(0.0, 0.0),
      ball_vec: vec2.Vec2(x, y),
      left_score: 0,
      right_score: 0,
      font: None,
    ),
    load_effect,
    None,
  )
}
