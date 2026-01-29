/// Game configuration constants
import gleam/float
import gleam_community/maths
import vec/vec2

// Dimensions
pub const canvas_width = 800.0

pub const canvas_height = 600.0

pub const paddle_length = 150.0

pub const right_paddle_x = 350.0

pub const left_paddle_x = -350.0

pub const ball_radius = 15.0

// Speeds
pub const move_speed = 200.0

pub const init_ball_move_speed = 80.0

pub const max_ball_speed = 400.0

// Colors
pub const color_background = 0x1a1a2e

pub const color_text = 0x00d4ff

pub const color_paddle = 0xff0066

pub const color_ball = 0x11ee33

pub const color_light = 0xffffff

pub fn canvas_size() -> vec2.Vec2(Float) {
  vec2.Vec2(canvas_width, canvas_height)
}

pub fn paddle_bound() -> #(Float, Float) {
  #(canvas_height /. -2.0, canvas_height /. 2.0)
}

/// Generate a random ball velocity vector
pub fn random_ball_velocity() -> vec2.Vec2(Float) {
  let tau = 2.0 *. maths.pi()
  let angle = float.random() *. tau
  let x = init_ball_move_speed *. maths.cos(angle)
  let y = init_ball_move_speed *. maths.sin(angle)
  vec2.Vec2(x, y)
}
