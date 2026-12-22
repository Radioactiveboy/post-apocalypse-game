class_name NpcNavigation
extends RefCounted
## Builds a navigation mesh for NPCs from a level's collision at run time, so
## levels built in code need no baked navmesh files. Only static collision
## inside `bounds` counts; the bake is synchronous (the web build has no
## threads) and takes a fraction of a second for a ground floor.

const CELL_SIZE := 0.25
const CELL_HEIGHT := 0.25


## Adds a NavigationRegion3D under `parent` holding a mesh baked from the
## static collision under `source_root`, clipped to `bounds`.
static func bake(parent: Node, source_root: Node, bounds: AABB, agent_radius := 0.5) -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = bake_mesh(source_root, bounds, agent_radius)
	parent.add_child(region)
	return region


## Just the mesh, for a character that keeps its own navigation map (Thug).
static func bake_mesh(source_root: Node, bounds: AABB, agent_radius := 0.5) -> NavigationMesh:
	return bake_from(parse(source_root), bounds, agent_radius)


## The static collision under `source_root`, for several bake_from() calls.
static func parse(source_root: Node) -> NavigationMeshSourceGeometryData3D:
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_settings(AABB(), 0.5), source, source_root)
	return source


## A mesh from geometry already parsed, clipped to `bounds`.
static func bake_from(source: NavigationMeshSourceGeometryData3D, bounds: AABB, agent_radius := 0.5, min_region := 4.0) -> NavigationMesh:
	var navmesh := _settings(bounds, agent_radius)
	navmesh.region_min_size = min_region
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	return navmesh


## Keeps the mesh off something too low for the bake to go round by itself (a
## stool is a step up to it, but not to the people walking): a square `half`
## metres either side of `pos` on the floor of `parent`.
static func block(parent: Node3D, pos: Vector3, half: float) -> void:
	var obstacle := NavigationObstacle3D.new()
	obstacle.name = "NavBlock"
	obstacle.position = pos
	obstacle.height = 1.0
	obstacle.vertices = PackedVector3Array([Vector3(-half, 0.0, -half), Vector3(half, 0.0, -half), Vector3(half, 0.0, half), Vector3(-half, 0.0, half)])
	obstacle.avoidance_enabled = false
	obstacle.affect_navigation_mesh = true
	parent.add_child(obstacle, true)


static func _settings(bounds: AABB, agent_radius: float) -> NavigationMesh:
	var navmesh := NavigationMesh.new()
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	navmesh.cell_size = CELL_SIZE
	navmesh.cell_height = CELL_HEIGHT
	navmesh.agent_radius = agent_radius
	navmesh.agent_height = 1.75
	navmesh.agent_max_climb = 0.25
	navmesh.agent_max_slope = 40.0
	navmesh.region_min_size = 4.0
	navmesh.filter_baking_aabb = bounds
	return navmesh
