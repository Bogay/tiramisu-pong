/// 2D Game Example - Orthographic Camera
import gleam/bool
import gleam/float
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/time/duration
import gleam_community/maths
import tiramisu
import tiramisu/background
import tiramisu/camera
import tiramisu/effect.{type Effect}
import tiramisu/geometry
import tiramisu/input
import tiramisu/light
import tiramisu/material
import tiramisu/scene
import tiramisu/transform
import vec/vec2
import vec/vec2f
import vec/vec3

const canvas_width = 800.0

const canvas_height = 600.0

const paddle_length = 150.0

const right_paddle_x = 350.0

const left_paddle_x = -350.0

const move_speed = 200.0

const init_ball_move_speed = 80.0

const ball_radius = 15.0

pub type Model {
  Model(
    time: Float,
    left_paddle_y: Float,
    right_paddle_y: Float,
    // ball state
    ball_pos: vec2.Vec2(Float),
    ball_vec: vec2.Vec2(Float),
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
}

fn canvas_size() -> vec2.Vec2(Float) {
  vec2.Vec2(canvas_width, canvas_height)
}

fn paddle_bound() -> #(Float, Float) {
  #(canvas_height /. -2.0, canvas_height /. 2.0)
}

pub fn main() -> Nil {
  let assert Ok(Nil) =
    tiramisu.application(init:, update:, view:)
    |> tiramisu.start("#app", tiramisu.Window(canvas_size()), None)
  Nil
}

fn init(ctx: tiramisu.Context) -> #(Model, Effect(Msg), option.Option(_)) {
  let bg_effect =
    background.set(
      ctx.scene,
      background.Color(0x1a1a2e),
      BackgroundSet,
      BackgroundSet,
    )

  let tau = 2.0 *. maths.pi()
  let angle = float.random() *. tau

  let x = init_ball_move_speed *. maths.cos(angle)
  let y = init_ball_move_speed *. maths.sin(angle)

  #(
    Model(
      time: 0.0,
      left_paddle_y: 0.0,
      right_paddle_y: 0.0,
      ball_pos: vec2.Vec2(0.0, 0.0),
      ball_vec: vec2.Vec2(x, y),
    ),
    effect.batch([bg_effect, effect.dispatch(Tick)]),
    None,
  )
}

fn update(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(_)) {
  let delta_seconds = duration.to_seconds(ctx.delta_time)

  case msg {
    Tick -> {
      let #(paddle_bound_min, paddle_bound_max) = paddle_bound()

      // Update left
      let left_paddle_y = model.left_paddle_y
      let left_paddle_y = case input.is_key_pressed(ctx.input, input.KeyW) {
        True -> left_paddle_y +. move_speed *. delta_seconds
        False -> left_paddle_y
      }
      let left_paddle_y = case input.is_key_pressed(ctx.input, input.KeyS) {
        True -> left_paddle_y -. move_speed *. delta_seconds
        False -> left_paddle_y
      }
      let left_paddle_y =
        float.clamp(left_paddle_y, paddle_bound_min, paddle_bound_max)
      // Update right
      let right_paddle_y = model.right_paddle_y
      let right_paddle_y = case input.is_key_pressed(ctx.input, input.ArrowUp) {
        True -> right_paddle_y +. move_speed *. delta_seconds
        False -> right_paddle_y
      }
      let right_paddle_y = case
        input.is_key_pressed(ctx.input, input.ArrowDown)
      {
        True -> right_paddle_y -. move_speed *. delta_seconds
        False -> right_paddle_y
      }
      let right_paddle_y =
        float.clamp(right_paddle_y, paddle_bound_min, paddle_bound_max)

      let ball_pos =
        model.ball_vec
        |> vec2f.scale(delta_seconds)
        |> vec2f.add(model.ball_pos)
      let left_collide =
        float.absolute_value(ball_pos.x -. left_paddle_x) <=. ball_radius
        && float.absolute_value(ball_pos.y -. left_paddle_y)
        <=. paddle_length /. 2.0
        && model.ball_vec.x <. 0.0
      let right_collide =
        float.absolute_value(ball_pos.x -. right_paddle_x) <=. ball_radius
        && float.absolute_value(ball_pos.y -. right_paddle_y)
        <=. paddle_length /. 2.0
        && model.ball_vec.x >. 0.0
      let collide_msg = case left_collide, right_collide {
        True, _ -> Some(LeftPaddleCollide)
        _, True -> Some(RightPaddleCollide)
        False, False -> None
      }

      // Up wall and down wall
      let messages = list.append([Tick], option.values([collide_msg]))
      let messages = case ball_pos.y <. canvas_height /. -2.0 {
        True -> list.append(messages, [UpWallCollide])
        False -> messages
      }
      let messages = case ball_pos.y >. canvas_height /. 2.0 {
        True -> list.append(messages, [DownWallCollide])
        False -> messages
      }

      // Left wall and right wall
      let messages = case ball_pos.x <. canvas_width /. -2.0 {
        True -> [LeftWallCollide]
        False -> messages
      }
      let messages = case ball_pos.x >. canvas_width /. 2.0 {
        True -> [RightWallCollide]
        False -> messages
      }

      let effects =
        messages
        |> list.map(effect.dispatch)
        |> effect.batch

      let new_time = model.time +. delta_seconds
      #(
        Model(
          ..model,
          time: new_time,
          left_paddle_y:,
          right_paddle_y:,
          ball_pos:,
        ),
        effects,
        None,
      )
    }
    BackgroundSet -> #(model, effect.none(), None)
    LeftPaddleCollide | RightPaddleCollide -> {
      let ball_vec = model.ball_vec
      use <- bool.guard(
        { msg == LeftPaddleCollide && ball_vec.x >. 0.0 }
          || { msg == RightPaddleCollide && ball_vec.x <. 0.0 },
        #(model, effect.none(), None),
      )
      let ball_vec = vec2.Vec2(ball_vec.x *. -1.1, ball_vec.y)
      let ball_pos =
        ball_vec |> vec2f.scale(delta_seconds) |> vec2f.add(model.ball_pos)

      #(Model(..model, ball_vec:, ball_pos:), effect.none(), None)
    }
    UpWallCollide | DownWallCollide -> {
      let ball_vec = model.ball_vec
      use <- bool.guard(
        { msg == UpWallCollide && ball_vec.y >. 0.0 }
          || { msg == DownWallCollide && ball_vec.y <. 0.0 },
        #(model, effect.none(), None),
      )
      let ball_vec = vec2.Vec2(ball_vec.x, ball_vec.y *. -1.1)
      let ball_pos =
        ball_vec |> vec2f.scale(delta_seconds) |> vec2f.add(model.ball_pos)

      #(Model(..model, ball_vec:, ball_pos:), effect.none(), None)
    }
    LeftWallCollide -> {
      io.println("Right win")
      #(model, effect.none(), None)
    }
    RightWallCollide -> {
      io.println("Left win")
      #(model, effect.none(), None)
    }
    _ -> {
      // unhandled
      #(model, effect.none(), None)
    }
  }
}

fn view(model: Model, ctx: tiramisu.Context) -> scene.Node {
  let cam =
    camera.camera_2d(size: vec2.Vec2(
      float.round(ctx.canvas_size.x),
      float.round(ctx.canvas_size.y),
    ))
  let assert Ok(paddle_geom) =
    geometry.plane(size: vec2.Vec2(10.0, paddle_length))
  let assert Ok(paddle_mat) =
    material.basic(
      color: 0xff0066,
      transparent: False,
      opacity: 1.0,
      map: None,
      side: material.FrontSide,
      alpha_test: 0.0,
      depth_write: True,
    )
  let assert Ok(ball_geom) = geometry.circle(ball_radius, 64)
  let assert Ok(ball_mat) =
    material.basic(
      color: 0x11ee33,
      transparent: False,
      opacity: 1.0,
      map: None,
      side: material.FrontSide,
      alpha_test: 0.0,
      depth_write: True,
    )

  let ball_transform =
    transform.at(position: vec3.Vec3(model.ball_pos.x, model.ball_pos.y, 0.0))

  scene.empty(id: "Scene", transform: transform.identity, children: [
    scene.camera(
      id: "camera",
      camera: cam,
      transform: transform.at(position: vec3.Vec3(0.0, 0.0, 20.0)),
      active: True,
      viewport: None,
      postprocessing: None,
    ),
    scene.light(
      id: "ambient",
      light: {
        let assert Ok(light) = light.ambient(color: 0xffffff, intensity: 1.0)
        light
      },
      transform: transform.identity,
    ),
    scene.mesh(
      id: "ball",
      geometry: ball_geom,
      material: ball_mat,
      transform: ball_transform,
      physics: None,
    ),
    scene.mesh(
      id: "left_paddle",
      geometry: paddle_geom,
      material: paddle_mat,
      transform: transform.at(position: vec3.Vec3(
        left_paddle_x,
        model.left_paddle_y,
        0.0,
      )),
      physics: None,
    ),
    scene.mesh(
      id: "right_paddle",
      geometry: paddle_geom,
      material: paddle_mat,
      transform: transform.at(position: vec3.Vec3(
        right_paddle_x,
        model.right_paddle_y,
        0.0,
      )),
      physics: None,
    ),
  ])
}
