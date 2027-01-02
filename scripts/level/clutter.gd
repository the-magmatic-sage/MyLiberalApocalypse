class_name Clutter
## Where the props of each place stand: [prop, x, z, degrees, height off the ground, colour].
## 0 degrees faces the camera (south), 90 faces east. Vehicles wait at the side of a road and leave a lane open.
## Nothing solid goes inside a boss arena, on the last stand or next to a mascot. tests/test_props.gd checks it.

const PLACES := {
	"pleasant_acres": [
		# Chad's planning corner, beside the gate where the mission starts.
		["spool", -7.0, 42.6, 20], ["map_board", -7.0, 42.6, 12, 0.765], ["oil_drum", -8.5, 43.6, 15], ["journal", -8.5, 43.6, 25, 1.1],
		["keg", -5.6, 43.7, 0], ["compass", -5.6, 43.65, -20, 0.965], ["first_aid", -6.9, 44.2, -12], ["carton", -8.9, 42.0, 35],
		["bucket", -5.4, 42.3, 60], ["bottles", -7.9, 41.3, 10],
		# The gate road.
		["jersey", -6.2, 50.6, 82], ["jersey", 5.4, 51.0, -84], ["cone", -4.7, 47.4, 0], ["cone", 4.7, 42.6, 40], ["cone", -4.8, 36.2, 80],
		["traffic_drum", 8.6, 39.4, 0], ["traffic_drum", 8.4, 32.4, 50], ["traffic_drum", -8.5, 32.6, 20], ["crossing_sign", 10.3, 42.2, -8],
		# Half-closed ring road. Every block leaves a lane open.
		["barricade", -28.7, -12.0, 4], ["cone", -26.9, -11.6, 0], ["cone", -26.6, -13.2, 70], ["barricade", -28.6, 15.2, -6], ["traffic_drum", -26.8, 15.6, 0],
		["rails", 28.7, 14.0, -4], ["cone", 26.9, 14.4, 30], ["barricade", 28.7, -9.4, 5], ["cone", 26.8, -9.0, 0],
		["jersey", -14.0, 28.7, 3], ["water_barrier", -11.6, 28.6, -5], ["cone", -10.1, 27.6, 0], ["water_barrier", 13.2, 28.7, 4], ["jersey", 15.4, 28.6, -3],
		["sheet_fence", 11.5, -25.3, 3], ["sheet_fence", 14.0, -25.1, -5], ["traffic_drum", 9.7, -25.6, 0], ["rails", -13.5, -25.2, 0], ["rails", -16.0, -25.3, 5],
		# The queue for the clubhouse.
		["rails", -8.4, -30.9, 0], ["rails", -10.9, -30.8, 4], ["rails", 8.4, -30.9, 0], ["rails", 10.9, -30.8, -4], ["litter_bin", 6.5, -30.9, 0],
		# Pavements.
		["hydrant", -31.4, 3.4, 90], ["hydrant", 31.4, -13.6, -90], ["hydrant", 21.0, 31.2, 0], ["litter_bin", -15.6, 31.4, 0], ["litter_bin", 17.4, 31.4, 0],
		["litter_bin", -23.5, -9.5, 90], ["litter_bin", 23.5, 3.6, -90], ["crossing_sign", -31.4, 21.6, 30], ["crossing_sign", 31.3, -20.6, -30],
		["pizza", -12.9, 31.9, 15], ["bottles", -14.5, 31.7, 0], ["bottles", 18.4, 31.5, 40], ["bin_bag", 16.5, 31.6, 20], ["bin_bag", 24.1, 4.6, 60],
		["power_box", -37.4, -16.3, 0], ["power_box", 36.4, 18.2, 0],
		["pole", -32.7, -20.6, 90], ["pole", -32.7, 13.6, 90], ["pole", 32.7, 13.6, -90], ["pole", 33.0, 24.6, -90],
		# Bulk waste day. Every drive has its pile.
		["tv", -35.3, -20.6, 12], ["carton", -36.7, -20.1, -15], ["tapes", -34.2, -19.6, 20], ["bin_bag", -37.8, -20.9, 0], ["bin_bag", -38.5, -20.2, 90], ["bottles", -35.9, -19.0, 0],
		["spool", 36.0, -20.6, 40], ["computer", 37.9, -20.3, -14], ["pizza", 36.0, -20.6, 20, 0.765], ["bin_bag", 34.6, -20.9, 45], ["bottles", 35.0, -19.6, 90],
		["skip", -36.4, 13.9, 4], ["bin_bag", -34.1, 14.0, 30], ["bin_bag", -38.7, 13.6, 200], ["rubble", -39.6, 14.6, 40],
		["logs", 36.2, 13.9, 6], ["blocks", 38.3, 14.1, -8], ["bucket", 34.7, 14.2, 0], ["keg", 39.8, 13.7, 0],
		["tv", -36.2, 48.2, -14], ["keg", -34.6, 48.6, 0], ["gas_bottle", -37.6, 48.4, 10], ["gas_bottle", -38.3, 48.0, -25], ["carton", -33.6, 47.6, 20], ["tapes", -37.2, 47.2, -30],
		["skip", 36.6, 48.4, -3], ["bin_bag", 34.3, 48.3, 0], ["computer", 39.2, 48.3, 18], ["carton", 34.0, 47.2, 50],
		# Behind the houses, by the grills.
		["gas_bottle", -46.1, -27.4, 0], ["gas_bottle", 46.1, -27.4, 30], ["gas_bottle", -46.1, 6.6, 0], ["gas_bottle", 46.2, 7.6, 30], ["gas_bottle", 46.1, 40.6, -20],
		["bottles", -43.0, -26.0, 0], ["bottles", 43.2, 8.6, 50], ["bottles", 43.0, 42.6, 0], ["logs", -52.0, 4.0, 90], ["keg", 51.6, -33.0, 0], ["blocks", 51.6, 32.0, 80],
		# What is left on the road. The garbage truck came for the bulk waste and never finished.
		["garbage_truck", -28.5, -4.0, 0], ["bin_bag", -28.0, -8.9, 20], ["bin_bag", -29.0, -9.3, 110], ["tow_truck", -28.5, 20.6, 0],
		["mail_van", 28.7, 3.4, 0], ["wreck", 28.5, -16.2, 172], ["dump_truck", 28.5, 20.8, 180], ["taxi", 20.2, 28.5, -92],
		["police", 5.6, -28.6, 86], ["ambulance", -24.8, -28.4, 90],
		# The pond was due to be replaced by a car park.
		["excavator", 17.6, -12.2, -90], ["rubble", 12.6, -12.6, 0], ["rubble", 13.4, -14.4, 80], ["forklift", 20.6, -7.4, 200],
		["cone", 13.2, -9.6, 0], ["cone", 16.4, -9.0, 50], ["cone", 15.8, -15.8, 20], ["blocks", 21.3, -14.6, 90],
		# Two wheels.
		["motorbike", 35.4, 7.2, 96], ["motorbike", -35.2, 46.4, -84, 0.0, Color("e0902f")], ["bicycle", -31.3, -3.6, 8], ["bicycle", 31.3, -3.4, 176, 0.0, Color("c9b48a")],
		["bicycle", -12.4, 23.5, 92, 0.0, Color("7a4a78")], ["scooter", -21.8, 31.2, 20], ["scooter", -21.0, 31.1, 14, 0.0, Color("7a4a78")], ["scooter", -20.1, 31.3, 30], ["hoverboard", 31.2, 6.4, 70],
		# Gardening, stopped in the middle.
		["raised_bed", -49.6, -24.6, 0], ["spade", -48.0, -24.0, 30], ["watering_can", -47.7, -25.1, 200], ["gnome", -43.2, -23.2, 20],
		["raised_bed", -49.6, -6.4, 0], ["raised_bed", -49.6, -4.2, 0], ["wheelbarrow", -47.0, -5.4, 120], ["garden_fork", -50.9, -2.9, 0], ["hose", -43.4, 1.6, 90],
		["raised_bed", -49.4, 43.6, 0], ["rake", -47.2, 43.0, 70], ["flower_pot", -42.6, 37.0, 0], ["flower_pot", -42.7, 36.2, 60],
		["raised_bed", 49.6, -38.6, 0], ["raised_bed", 49.6, -36.4, 0], ["hose", 44.0, -35.0, -60], ["watering_can", 47.8, -37.0, 20], ["gnome", 43.2, -41.0, -20],
		["raised_bed", 49.4, 9.2, 0], ["spade", 47.7, 9.6, -40], ["rake", 47.4, 8.0, 20],
		["raised_bed", 49.6, 27.4, 0], ["raised_bed", 49.6, 29.6, 0], ["wheelbarrow", 47.0, 28.6, -110], ["garden_fork", 50.9, 31.0, 0],
		["gnome", 46.0, 31.6, -10], ["gnome", 46.5, 31.9, 25], ["gnome", 45.5, 31.9, -35],
		["flower_pot", -31.6, -37.4, 0], ["flower_pot", -31.6, 2.4, 0], ["flower_pot", 31.6, 2.2, 40], ["flower_pot", 31.6, 36.4, 0], ["gnome", 31.6, -36.6, -60],
	],
	"unlearning": [
		# Chad's planning corner, beside the gate.
		["spool", -7.0, 44.6, 20], ["map_board", -7.0, 44.6, 12, 0.765], ["oil_drum", -8.8, 45.6, 15], ["carton", -8.9, 43.4, 35], ["bottles", -6.4, 43.0, 10],
		["jersey", -6.2, 50.8, 82], ["jersey", 6.4, 50.8, -84], ["cone", -4.7, 48.4, 0], ["cone", 4.7, 47.6, 40], ["traffic_drum", 7.6, 46.9, 0],
		["school_bus", 28.0, 50.6, 90], ["cone", 22.6, 50.9, 0], ["police", -28.0, 50.9, -86],
		# The camp. Most of it was delivered this morning.
		["spool", -5.6, 20.6, 30], ["pizza", -5.6, 20.6, 20, 0.765], ["carton", -9.9, 20.3, 15], ["carton", -10.6, 21.2, -30], ["bottles", -6.3, 24.9, 0], ["bin_bag", -14.9, 23.6, 40],
		["keg", 5.4, 20.8, 0], ["computer", 9.6, 21.6, -20], ["carton", 14.6, 19.3, 50], ["bin_bag", 10.9, 26.6, 0], ["pizza", 6.0, 27.6, 30], ["tapes", 12.4, 17.1, 0],
		["scooter", -16.6, 12.6, 30], ["scooter", -16.9, 13.5, 24, 0.0, Color("c4572f")], ["hoverboard", 16.5, 14.3, 70], ["bicycle", 17.3, 21.5, 4], ["bicycle", 17.2, 24.3, -6, 0.0, Color("7a4a78")],
		["oil_drum", -5.4, -2.4, 0], ["blocks", -6.0, -5.9, 20], ["carton", 6.6, -4.9, 10], ["bin_bag", 5.3, -6.3, 60], ["bottles", 9.9, 1.4, 0], ["first_aid", -9.9, 1.6, 20],
		["barricade", -9.2, -8.6, 6], ["barricade", 9.2, -8.4, -8], ["rubble", 13.6, -8.6, 0], ["tv", -14.2, -7.6, 20], ["cone", -5.7, -9.6, 0], ["cone", 6.1, -9.5, 30],
		# The canteen kept its bins. The food left.
		["litter_bin", -28.6, 22.9, 0], ["litter_bin", -43.9, 22.8, 0], ["carton", -43.6, 7.9, 20], ["carton", -42.9, 7.4, -20], ["keg", -33.1, 5.2, 0], ["bin_bag", -28.2, 22.0, 50], ["bottles", -34.0, 16.9, 0], ["bucket", -39.3, 11.3, 0],
		["skip", -41.0, 27.6, 3], ["bin_bag", -38.5, 27.4, 0], ["bin_bag", -43.4, 27.8, 80], ["bicycle", -24.9, 21.5, 2], ["bicycle", -24.8, 23.4, 184, 0.0, Color("c9a832")],
		# The lecture hall. Nobody was marked absent, because nobody checked.
		["tv", 28.0, 15.6, 30], ["computer", 45.6, 15.9, -30], ["litter_bin", 26.3, 20.5, 0], ["litter_bin", 47.0, 20.4, 0], ["tapes", 36.4, 17.3, 40], ["carton", 37.0, 19.8, 0], ["bin_bag", 30.6, 23.0, 0],
		# Round the library square. Loose things only, because the fight is here.
		["litter_bin", -21.4, -38.9, 0], ["litter_bin", 21.4, -38.9, 0], ["carton", -12.6, -34.6, 15], ["carton", -11.6, -35.3, 50], ["bin_bag", 12.4, -35.0, 0], ["bin_bag", 17.4, -17.4, 30], ["pizza", -16.4, -18.2, 10],
		["bottles", 9.3, -33.6, 0], ["cone", -18.7, -24.0, 0], ["cone", 18.6, -27.0, 30], ["rubble", -17.6, -33.6, 0], ["tapes", 16.9, -22.6, 0],
		["rails", -11.5, -39.9, 2], ["rails", 11.5, -39.9, -3], ["barricade", -16.4, -40.0, 5], ["barricade", 16.2, -40.0, -5],
		# Side paths.
		["hydrant", -25.3, 31.0, 90], ["hydrant", 25.6, -14.6, -90], ["power_box", -26.6, -28.4, 0], ["power_box", 27.2, 41.6, 0], ["raised_bed", -36.0, 31.6, 0], ["raised_bed", -33.4, 31.6, 0],
		["raised_bed", 33.6, -19.4, 0], ["raised_bed", 31.0, -19.4, 0], ["watering_can", 29.3, -19.0, 0], ["spade", -31.7, 31.4, 20], ["gnome", 35.4, -19.2, -20],
		["excavator", -36.4, -4.4, 40], ["rubble", -33.0, -2.4, 0], ["cone", -38.9, -1.8, 0], ["cone", -32.4, -6.6, 0], ["blocks", -41.4, -4.0, 90],
	],
}
