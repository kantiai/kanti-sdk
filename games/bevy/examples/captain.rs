//! A captain who talks. Click, tap or press Space for the next line.
use bevy::prelude::*;
use bevy_kanti_tts::prelude::*;

const LINES: [&str; 3] = [
    "Welcome aboard. The ferry leaves at six.",
    "The lighthouse is straight ahead.",
    "Mind the third step, it is loose.",
];

#[derive(Component)]
struct Mouth;
#[derive(Component)]
struct Subtitle;

fn main() {
    App::new()
        .add_plugins((DefaultPlugins, KantiPlugin))
        .insert_resource(ClearColor(Color::srgb_u8(23, 42, 58)))
        .add_systems(Startup, scene)
        .add_systems(Update, (next_line, move_mouth))
        .run();
}

fn scene(
    mut commands: Commands,
    mut meshes: ResMut<Assets<Mesh>>,
    mut colors: ResMut<Assets<ColorMaterial>>,
) {
    commands.spawn(Camera2d);
    let skin = colors.add(Color::srgb_u8(255, 189, 102));
    let ink = colors.add(Color::srgb_u8(36, 33, 54));
    let cap = colors.add(Color::srgb_u8(245, 239, 226));
    commands
        .spawn((
            Say::new(LINES[0]),
            Mesh2d(meshes.add(Circle::new(150.))),
            MeshMaterial2d(skin),
            Transform::from_xyz(0., 20., 0.),
        ))
        .with_children(|face| {
            for x in [-52., 52.] {
                face.spawn((
                    Mesh2d(meshes.add(Circle::new(13.))),
                    MeshMaterial2d(ink.clone()),
                    Transform::from_xyz(x, 28., 1.),
                ));
            }
            face.spawn((
                Mouth,
                Mesh2d(meshes.add(Rectangle::new(80., 60.))),
                MeshMaterial2d(ink.clone()),
                Transform::from_xyz(0., -55., 1.),
            ));
            face.spawn((
                Mesh2d(meshes.add(Rectangle::new(210., 60.))),
                MeshMaterial2d(cap),
                Transform::from_xyz(0., 135., 2.),
            ));
            face.spawn((
                Mesh2d(meshes.add(Rectangle::new(260., 18.))),
                MeshMaterial2d(ink),
                Transform::from_xyz(0., 100., 3.),
            ));
        });
    commands.spawn((Subtitle, Text2d::new(LINES[0]), Transform::from_xyz(0., -210., 1.)));
}

fn next_line(
    keys: Res<ButtonInput<KeyCode>>,
    mouse: Res<ButtonInput<MouseButton>>,
    touches: Res<Touches>,
    mut captain: Single<&mut Say>,
    mut subtitle: Single<&mut Text2d, With<Subtitle>>,
    mut index: Local<usize>,
) {
    if keys.just_pressed(KeyCode::Space)
        || mouse.just_pressed(MouseButton::Left)
        || touches.any_just_pressed()
    {
        *index = (*index + 1) % LINES.len();
        captain.text = LINES[*index].into();
        subtitle.0 = LINES[*index].into();
    }
}

/// `Loudness` runs from 0 to 1 while the line plays.
fn move_mouth(captain: Single<&Loudness>, mut mouth: Single<&mut Transform, With<Mouth>>) {
    mouth.scale.y = 0.1 + captain.0;
}
