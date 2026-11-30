class_name Aerodynamics
extends Node3D

@export_category("Wing")
@export var object: RigidBody3D
@export var wing_area: float
@export var wing_incidence: float = 5
@export var chord: float

@export_category("Surface Control")
@export var yaw_intensity: float = 1000.0
@export var pitch_back_intensity: float = 200.0
@export var pitch_forward_intensity: float = 10.0

@export_category("Coefficients")
@export var cl0: float = 0.15
@export var clmax: float = 1.2
@export var amax: float = 30
@export var cd: float = 0.02
@export var cm: float = -0.03

@export_category("Atmosphere")
@export var air_density: float = 1.2

@onready var ground_effect_detector: RayCast3D = \
	find_children("*", "RayCast3D", false, false)[0] as RayCast3D

var cla: float
var cl0_f3: float
var k0: float
var k1: float
var k2: float
var h: float = 0.8 # a_lim = h * a_max

var CL: float
var CD: float
var CDi: float
var CM: float

var L: float
var D: float
var M: float
var aoa: float
var wing_span: float
var AR: float

var vinf: Vector3
var Lvector: Vector3
var Dvector: Vector3
var Mvector: Vector3


var amin: float:
	get:
		return -amax

var vinf_local: Vector3:
	get:
		var v: Vector3 = global_basis.inverse() * object.linear_velocity
		return Vector3(0, v.y, v.z)

var incidence: float:
	get:
		return rad_to_deg(object.rotation.x)


var stall: bool = false


# methods

func _ready() -> void:
	AR = wing_area/chord/chord
	cla = (clmax - cl0)/amax * 2/(h + 1)
	k0 = (clmax*(h**2) - cl0)/(h**2 - 1)
	k1 = (clmax - cl0)/amax * -2/(h**2 - 1)
	k2 = (clmax - cl0)/(amax**2)/(h**2 - 1)
	cl0_f3 = 2*_f1(amin) - cl0
	wing_span = wing_area / chord


func _physics_process(_delta: float) -> void:
	calc_coeffs()
	calc_aerodynamic_forces()
	apply_flight_forces()
	apply_control_forces()
	apply_correcting_yaw()


# apply forces

func apply_flight_forces() -> void:
	object.apply_force(Lvector + Dvector, object.global_basis * position)
	object.apply_torque(Mvector)


func apply_control_forces() -> void:
	var input_axis: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	object.apply_torque(-global_basis.y * input_axis.x * yaw_intensity)
	var pitch_intensity: float
	if input_axis.y < 0:
		pitch_intensity = pitch_forward_intensity
	else:
		pitch_intensity = pitch_back_intensity
	object.apply_torque(global_basis.x * input_axis.y * pitch_intensity)


func apply_correcting_yaw() -> void:
	if object.linear_velocity.length() > 0.5:
		var glider_direction := -global_basis.z.normalized()
		var glider_up := global_basis.y.normalized()
		var v_proj := object.linear_velocity - glider_up * object.linear_velocity.dot(glider_up)
		var yaw_angle := rad_to_deg(glider_direction.signed_angle_to(v_proj.normalized(), glider_up))
		yaw_angle = round(yaw_angle * 1000)/1000
		if abs(yaw_angle) < 45:
			#print(yaw_angle)
			object.apply_torque(yaw_angle * 8 * glider_up)


# coefficient calculation

func calc_coeffs() -> void:
	# aerodynamic velocity
	vinf = global_basis * vinf_local

	# angle of attack
	var vel_local = (object.global_basis.inverse() * object.linear_velocity).normalized()
	var vel_local_yz = (vel_local - vel_local * Vector3.RIGHT).normalized()
	var aoa_rad: float = vel_local_yz.signed_angle_to(Vector3.FORWARD, Vector3.RIGHT)
	aoa = rad_to_deg(aoa_rad) + wing_incidence
	stall = aoa >= amax

	# coeffs
	if aoa < -90 or aoa > 90:
		CL = 0.1
		CDi = 0
		CD = 0.3
		CM = -aoa * 0.01 # reestabilizing attempt
	else:
		# CL
		calculate_cl()
		# CD
		CDi = CL**2/PI/AR
		CD = cd + CDi
		# CM
		CM = cm

	# groud effect
	check_ground_effect()


func calculate_cl() -> void:
	if aoa < amin:
		CL = _f3(aoa)
	elif aoa < (h * amax):
		CL = _f1(aoa)
	elif aoa < 100:
		CL = max(_f2(aoa), cl0*2)
	else:
		CL = 0


func _f1(a: float) -> float:
	return cl0 + cla*a


func _f2(a: float) -> float:
	return k0 + k1*a + k2*(a**2)


func _f3(a: float) -> float:
	return cl0_f3 - cla*a


func get_dynamic_pressure() -> float:
	return air_density/2.0 * vinf.length() ** 2


func calc_aerodynamic_forces() -> void:
	var qS: float = get_dynamic_pressure() * wing_area

	L = qS * CL
	D = qS * CD
	M = qS * CM * chord

	if vinf.length() > 0:
		Dvector = D * -vinf.normalized()
		var Dvector_local = global_basis.inverse() * Dvector
		var Lvector_local = Dvector_local.rotated(Vector3.RIGHT, -PI/2.0)
		Lvector = L * (global_basis * Lvector_local).normalized()
		Mvector = global_basis.x.normalized() * M


# ground effect

func check_ground_effect() -> void:
	if ground_effect_detector.is_colliding():
		apply_ground_effect()


func apply_ground_effect() -> void:
	var speed := vinf.length()
	if speed > 1.0 and speed < 100:
		var h_ge: float = (global_position - ground_effect_detector.get_collision_point()).y
		h_ge = max(0.2, h_ge*0.3)
		var r: float = round(h_ge/wing_span*10000)/10000

		#  effect on CD
		var R_cd = 1 - exp(-2.48*(2*r)**(0.768))
		if is_nan(R_cd):
			R_cd = 0.23
		CDi = R_cd * CDi
		CD = cd + CDi

		#  effect on CL
		var R_cl: float = (
			(1 + 0.918*(288*(r**0.787)*exp(-9.14*(r**0.327))/(8**0.882)))
			* (1 + 0.269*(CL**1.45)/((8**3.18)*r**1.12))
		)
		if is_nan(R_cl):
			R_cl = 1.16
		CL = R_cl * CL
