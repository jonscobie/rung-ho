class_name HelpPage
extends RefCounted
## One page of the in-game help: a title above rows of a picture and some text.

var title: String
## Catalog strip for each row, matched by position with texts.
var icons: Array[StringName] = []
var texts := PackedStringArray()
## True for the page that lists the controls instead of rows.
var lists_controls := false


func _init(p_title: String) -> void:
	title = p_title


## Every page in reading order. On a computer, takes the player's own hammer keys as text.
static func all(hammer_keys: String, is_phone := false) -> Array[HelpPage]:
	var jump := ScoreKeeper.JUMP_POINTS
	var controls := HelpPage.new("CONTROLS")
	if is_phone:
		hammer_keys = "ITS BUTTON"
		(
			controls
			. _row(&"player_walk", "LEFT THUMB: SLIDE ON THE PAD TO WALK AND CLIMB.")
			. _row(&"player_jump", "RIGHT THUMB: THE ARROW JUMPS.")
			. _row(&"hammer", "THIS BUTTON LIGHTS UP WHEN YOU CARRY A HAMMER.")
			. _row(&"player_idle", "GO BACK TO PAUSE. CHANGE THE ZOOM IN OPTIONS.")
		)
	else:
		controls.lists_controls = true
	var pages: Array[HelpPage] = [
		(
			HelpPage
			. new("HOW TO PLAY")
			. _row(&"goal", "CLIMB TO ADA. ONLY SHE CAN SWITCH OLD CLANKER OFF.")
			. _row(&"boss_idle", "OLD CLANKER THROWS BARRELS. TOUCHING HIM COSTS A LIFE.")
			. _row(&"ladder", "HOLD UP OR DOWN DURING A JUMP TO CATCH A LADDER.")
			. _row(&"player_idle", "FALLING A WHOLE FLOOR OR RUNNING OUT OF TIME COSTS A LIFE.")
		),
		controls,
		(
			HelpPage
			. new("HAZARDS AND HAMMERS")
			. _row(&"barrel_roll", "JUMP OVER BARRELS OR SMASH THEM. SOME COME DOWN LADDERS.")
			. _row(&"fireball", "FIREBALLS WANDER ABOUT AND CAN CLIMB LADDERS.")
			. _row(&"hammer", "WALK INTO A HAMMER TO CARRY IT. USE IT WITH %s." % hammer_keys)
			. _row(&"player_hammer_down", "WHILE SWINGING IT, YOU CANNOT JUMP OR CLIMB.")
		),
		(
			HelpPage
			. new("SPECIAL BARRELS")
			. _row(&"bouncy_roll", "GREEN ONES BOUNCE. RUN UNDER THEM.")
			. _row(&"burning_roll", "RED ONES ARE ALIGHT, AND SOON TURN INTO FIREBALLS.")
			. _row(&"steel_roll", "GREY ONES ARE STEEL. HIT THEM TWICE.")
			. _row(&"switch", "ON THE LAST LEVEL, REACH ADA, THEN CLANKER'S SWITCH.")
		),
		(
			HelpPage
			. new("MOVING PARTS")
			. _row(&"lift", "LIFTS CARRY YOU BETWEEN FLOORS. BARRELS FALL PAST THEM.")
			. _row(&"belt", "CONVEYOR BELTS CARRY YOU ALONG.")
			. _row(&"crumbling", "CRACKED GIRDERS FALL SOON AFTER YOU STEP ON THEM, THEN RETURN.")
			. _row(&"ladder_moving", "YELLOW LADDERS SLIDE UP AND DOWN, AND CARRY YOU WITH THEM.")
		),
		(
			HelpPage
			. new("SCORING")
			. _row(&"player_jump", "JUMP 1, 2 OR 3 HAZARDS AT ONCE: %d, %d OR %d." % jump)
			. _row(&"hammer", "SMASH A HAZARD: %d." % ScoreKeeper.SMASH_POINTS)
			. _row(&"pickup", "COLLECT A LUNCHBOX: %d." % ScoreKeeper.PICKUP_POINTS)
			. _row(&"goal", "REACH ADA: THE BONUS LEFT ON THE CLOCK.")
			. _row(&"heart", "EXTRA LIFE: EVERY %d POINTS." % ScoreKeeper.EXTRA_LIFE_EVERY)
		),
		(
			HelpPage
			. new("WAYS TO PLAY")
			. _row(&"ladder", "START FROM ANY LEVEL YOU HAVE REACHED.")
			. _row(&"star", "EARN 3 STARS: FINISH, LOSE NO LIVES, GET ALL LUNCHBOXES.")
			. _row(&"barrel_roll", "DAILY CHALLENGE: THE SAME LEVEL AND BARRELS FOR EVERYONE.")
			. _row(&"heart", "EASY MODE: 5 LIVES, SLOWER BARRELS AND ITS OWN TOP TEN.")
		),
	]
	if not is_phone:
		pages.append(
			(
				HelpPage
				. new("YOUR OWN LEVELS")
				. _row(
					&"icon_ladder", "LEVEL EDITOR: DRAW A LEVEL, OR OPEN A COPY OF A BUILT-IN ONE."
				)
				. _row(
					&"icon_select", "CUSTOM LEVELS: PLAY YOUR LEVELS FOR PRACTICE, WITHOUT SCORES."
				)
				. _row(&"girder", "GROUP: PUT LEVELS IN YOUR OWN ORDER, WITH THEIR OWN TOP TEN.")
			)
		)
	return pages


func _row(icon: StringName, text: String) -> HelpPage:
	icons.append(icon)
	texts.append(text)
	return self
