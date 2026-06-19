extends AnimatableBody3D

const CELL: float         = 0.7   
const WALL_THICK: float   = 0.08
const WALL_HEIGHT: float  = 0.4
const FLOOR_THICK: float  = 0.2
const HOLE_CATCH_Y: float = -2.0
const BALL_DIAMETER: float = 0.5
const CEILING_GAP: float = 0.05

# X = solid wall   . = corridor   O = hole   S = start   F = finish
var layout := [
	"XXXXXXXXXXXXXX",
	"XS...........X",
	"X..XX...O....X",
	"X..X..XXXX...X",
	"X.....X......X",
	"X..O..X..XX..X",
	"X.....X......X",
	"X..XXXX...O..X",
	"X.........X..X",
	"X..O........FX",
	"XXXXXXXXXXXXXX",
]

const NEIGHBOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

@export var ball_path: NodePath
var _ball: RigidBody3D
var _rows: int
var _cols: int
var _start_pos: Vector3

func _ready() -> void:
	_ball = get_node(ball_path)
	_rows = layout.size()
	_cols = (layout[0] as String).length()
	_build()
	_reset_ball()

func _build() -> void:
	for z in _rows:
		for x in _cols:
			var c: String = layout[z][x]
			var p := _cell_to_local(x, z)
			if c != "O":
				_add_box(p + Vector3(0, -FLOOR_THICK / 2.0, 0),
						 Vector3(CELL, FLOOR_THICK, CELL))     # floor tile (gap where 'O')
			if c == "S":
				_start_pos = p + Vector3(0, 0.5, 0)
			if c != "X":                               
				for d in NEIGHBOURS:
					if _solid(x + d.x, z + d.y):
						_add_edge_wall(p, d)
	_add_ceiling()

func _add_ceiling() -> void:
	var underside := BALL_DIAMETER + CEILING_GAP
	var thick := 0.3
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(_cols * CELL, thick, _rows * CELL)
	col.shape = shape
	col.position = Vector3(0, underside + thick / 2.0, 0)
	add_child(col)

func _cell_to_local(x: int, z: int) -> Vector3:
	return Vector3(
		(x - _cols / 2.0 + 0.5) * CELL,
		0.0,
		(z - _rows / 2.0 + 0.5) * CELL
	)

func _solid(x: int, z: int) -> bool:
	if x < 0 or x >= _cols or z < 0 or z >= _rows:
		return true
	return layout[z][x] == "X"

func _add_edge_wall(cell_centre: Vector3, dir: Vector2i) -> void:
	var pos := cell_centre + Vector3(dir.x * CELL / 2.0, WALL_HEIGHT / 2.0, dir.y * CELL / 2.0)
	var size: Vector3
	if dir.x != 0:                 
		size = Vector3(WALL_THICK, WALL_HEIGHT, CELL + WALL_THICK)
	else:                         
		size = Vector3(CELL + WALL_THICK, WALL_HEIGHT, WALL_THICK)
	_add_box(pos, size)

func _add_box(local_pos: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = local_pos
	add_child(mi)

	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = local_pos
	add_child(col)

func _physics_process(_delta: float) -> void:
	if _ball and to_local(_ball.global_position).y < HOLE_CATCH_Y:
		_on_ball_fell()

func _on_ball_fell() -> void:
	print("Ball fell in a hole!")
	_reset_ball()

func _reset_ball() -> void:
	_ball.linear_velocity = Vector3.ZERO
	_ball.angular_velocity = Vector3.ZERO
	_ball.global_position = to_global(_start_pos)
