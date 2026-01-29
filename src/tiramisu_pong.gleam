/// 2D Game Example - Orthographic Camera
import gleam/bool
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/order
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

const max_ball_speed = 400.0

const ball_radius = 15.0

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

fn canvas_size() -> vec2.Vec2(Float) {
  vec2.Vec2(canvas_width, canvas_height)
}

fn paddle_bound() -> #(Float, Float) {
  #(canvas_height /. -2.0, canvas_height /. 2.0)
}

fn clamp_ball_speed(ball_vec: vec2.Vec2(Float)) -> vec2.Vec2(Float) {
  let assert Ok(speed) =
    float.square_root(ball_vec.x *. ball_vec.x +. ball_vec.y *. ball_vec.y)
  case speed >. max_ball_speed {
    True -> {
      let scale = max_ball_speed /. speed
      vec2.Vec2(ball_vec.x *. scale, ball_vec.y *. scale)
    }
    False -> ball_vec
  }
}

pub fn main() -> Nil {
  let assert Ok(Nil) =
    tiramisu.application(init:, update:, view:)
    |> tiramisu.start("#app", tiramisu.Window(canvas_size()), None)
  Nil
}

fn init(ctx: tiramisu.Context) -> #(Model, Effect(Msg), option.Option(_)) {
  // Load Helvetiker font from Three.js CDN
  let load_effect =
    geometry.load_font(
      "https://raw.githubusercontent.com/mrdoob/three.js/dev/examples/fonts/helvetiker_regular.typeface.json",
      FontLoaded,
      FontLoadError,
    )

  let tau = 2.0 *. maths.pi()
  let angle = float.random() *. tau
  let x = init_ball_move_speed *. maths.cos(angle)
  let y = init_ball_move_speed *. maths.sin(angle)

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

fn update(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(_)) {
  case model.state {
    Menu -> update_menu(model, msg, ctx)
    Match -> update_match(model, msg, ctx)
    Loading -> update_loading(model, msg, ctx)
    End(_) -> update_end(model, msg, ctx)
  }
}

fn update_loading(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(a)) {
  case msg {
    FontLoaded(font) -> {
      let bg_effect =
        background.set(
          ctx.scene,
          background.Color(0x1a1a2e),
          BackgroundSet,
          BackgroundSet,
        )
      #(
        Model(..model, font: Some(font), state: Menu),
        effect.batch([bg_effect, effect.dispatch(Tick)]),
        None,
      )
    }
    FontLoadError -> {
      io.println("Failed to load font")
      #(model, effect.none(), None)
    }
    _ -> {
      io.println("Unhandled msg")
      #(model, effect.none(), None)
    }
  }
}

/// Given game state and make AI decide how to move
fn ai_update(model: Model, ctx: tiramisu.Context) -> Model {
  // Always use right side

  let delta_seconds = duration.to_seconds(ctx.delta_time)
  case float.compare(model.ball_pos.y, model.right_paddle_y) {
    order.Gt -> {
      let right_paddle_y = model.right_paddle_y +. move_speed *. delta_seconds
      Model(..model, right_paddle_y:)
    }
    order.Lt -> {
      let right_paddle_y = model.right_paddle_y -. move_speed *. delta_seconds
      Model(..model, right_paddle_y:)
    }
    order.Eq -> {
      model
    }
  }
}

fn update_match(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(a)) {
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
        && float.absolute_value(ball_pos.y -. model.right_paddle_y)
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

      let model = ai_update(model, ctx)
      let new_time = model.time +. delta_seconds
      #(
        Model(
          ..model,
          time: new_time,
          left_paddle_y:,
          // right_paddle_y:,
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
      let ball_vec =
        vec2.Vec2(ball_vec.x *. -1.1, ball_vec.y) |> clamp_ball_speed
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
      let ball_vec =
        vec2.Vec2(ball_vec.x, ball_vec.y *. -1.1) |> clamp_ball_speed
      let ball_pos =
        ball_vec |> vec2f.scale(delta_seconds) |> vec2f.add(model.ball_pos)

      #(Model(..model, ball_vec:, ball_pos:), effect.none(), None)
    }
    LeftWallCollide -> {
      #(
        Model(..model, state: End("Right"), right_score: model.right_score + 1),
        effect.none(),
        None,
      )
    }
    RightWallCollide -> {
      #(
        Model(..model, state: End("Left"), left_score: model.left_score + 1),
        effect.none(),
        None,
      )
    }
    _ -> {
      io.println("Unhandled msg")
      #(model, effect.none(), None)
    }
  }
}

fn update_menu(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(_)) {
  use <- bool.guard(Menu != model.state, #(model, effect.none(), None))

  case msg {
    Tick -> {
      let state = case input.is_key_just_pressed(ctx.input, input.Enter) {
        True -> Match
        False -> Menu
      }

      #(Model(..model, state:), effect.dispatch(Tick), None)
    }
    _ -> {
      io.println(string.inspect(msg))
      #(model, effect.none(), None)
    }
  }
}

fn update_end(
  model: Model,
  msg: Msg,
  ctx: tiramisu.Context,
) -> #(Model, Effect(Msg), option.Option(a)) {
  case msg {
    Tick -> {
      case input.is_key_just_pressed(ctx.input, input.Enter) {
        True -> {
          // Reset ball with random direction
          let tau = 2.0 *. maths.pi()
          let angle = float.random() *. tau
          let x = init_ball_move_speed *. maths.cos(angle)
          let y = init_ball_move_speed *. maths.sin(angle)

          #(
            Model(
              ..model,
              state: Match,
              left_paddle_y: 0.0,
              right_paddle_y: 0.0,
              ball_pos: vec2.Vec2(0.0, 0.0),
              ball_vec: vec2.Vec2(x, y),
            ),
            effect.dispatch(Tick),
            None,
          )
        }
        False -> #(model, effect.dispatch(Tick), None)
      }
    }
    _ -> #(model, effect.none(), None)
  }
}

fn view(model: Model, ctx: tiramisu.Context) -> scene.Node {
  let cam =
    camera.camera_2d(size: vec2.Vec2(
      float.round(ctx.canvas_size.x),
      float.round(ctx.canvas_size.y),
    ))
  case model.state {
    Menu -> {
      view_menu(model, cam)
    }
    Match -> view_match(model, cam)
    Loading -> {
      scene.empty(id: "Scene", transform: transform.identity, children: [])
    }
    End(_) -> {
      view_end(model, cam)
    }
  }
}

fn view_end(model: Model, cam: camera.Camera) -> scene.Node {
  let assert End(winner) = model.state
  let assert Some(font) = model.font
  let winner_text =
    create_flat_text(winner <> " player win!", font, -180.0, 30.0, 0.0, 0x00d4ff)
  let restart_text =
    create_flat_text(
      "Press Enter to play again",
      font,
      -220.0,
      -30.0,
      0.0,
      0x00d4ff,
    )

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
    winner_text,
    restart_text,
  ])
}

fn view_menu(model: Model, cam: camera.Camera) -> scene.Node {
  let assert Some(font) = model.font

  let text_mesh =
    create_flat_text("Press Enter to start", font, -180.0, 0.0, 0.0, 0x00d4ff)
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
    text_mesh,
  ])
}

fn view_match(model: Model, cam: camera.Camera) -> scene.Node {
  let assert Some(font) = model.font
  let score_text_mesh =
    create_flat_text(
      int.to_string(model.left_score)
        <> " : "
        <> int.to_string(model.right_score),
      font,
      -50.0,
      canvas_height /. 2.0 -. 50.0,
      0.0,
      0x00d4ff,
    )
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
    score_text_mesh,
  ])
}

/// Create flat 2D text (no depth)
/// ref: https://github.com/renatillas/tiramisu/blob/d8c91d172eba603894f873e53bb292573b9e2457/examples/text_geometry/src/text_geometry.gleam
fn create_flat_text(
  text: String,
  font: geometry.Font,
  x: Float,
  y: Float,
  rotation: Float,
  color: Int,
) -> scene.Node {
  let assert Ok(text_geom) =
    geometry.text(
      text: text,
      font: font,
      size: 24.0,
      depth: 0.0,
      // Flat text
      curve_segments: 8,
      bevel_enabled: False,
      bevel_thickness: 0.0,
      bevel_size: 0.0,
      bevel_offset: 0.0,
      bevel_segments: 1,
    )

  let assert Ok(mat) =
    material.new() |> material.with_color(color) |> material.build

  scene.mesh(
    id: "text_flat_" <> text,
    geometry: text_geom,
    material: mat,
    transform: transform.at(position: vec3.Vec3(x, y, 0.0))
      |> transform.with_euler_rotation(vec3.Vec3(0.0, rotation, 0.0)),
    physics: option.None,
  )
}
