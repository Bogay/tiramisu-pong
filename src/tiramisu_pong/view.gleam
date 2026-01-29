/// View functions for rendering game scenes

import gleam/float
import gleam/int
import gleam/option.{None, Some}
import tiramisu
import tiramisu/camera
import tiramisu/geometry
import tiramisu/light
import tiramisu/material
import tiramisu/scene
import tiramisu/transform
import tiramisu_pong/config
import tiramisu_pong/model.{type Model, End, Loading, Match, Menu}
import vec/vec2
import vec/vec3

pub fn view(model: Model, ctx: tiramisu.Context) -> scene.Node {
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
      config.canvas_height /. 2.0 -. 50.0,
      0.0,
      0x00d4ff,
    )
  let assert Ok(paddle_geom) =
    geometry.plane(size: vec2.Vec2(10.0, config.paddle_length))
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
  let assert Ok(ball_geom) = geometry.circle(config.ball_radius, 64)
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
        config.left_paddle_x,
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
        config.right_paddle_x,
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
