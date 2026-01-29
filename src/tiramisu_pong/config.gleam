/// Game configuration constants

import vec/vec2

pub const canvas_width = 800.0

pub const canvas_height = 600.0

pub const paddle_length = 150.0

pub const right_paddle_x = 350.0

pub const left_paddle_x = -350.0

pub const move_speed = 200.0

pub const init_ball_move_speed = 80.0

pub const max_ball_speed = 400.0

pub const ball_radius = 15.0

pub fn canvas_size() -> vec2.Vec2(Float) {
  vec2.Vec2(canvas_width, canvas_height)
}

pub fn paddle_bound() -> #(Float, Float) {
  #(canvas_height /. -2.0, canvas_height /. 2.0)
}
