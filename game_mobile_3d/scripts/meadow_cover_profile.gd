extends Resource
## Local meadow style. The map supplies the noise fields and the plant
## transforms. No bounds, camera, clock, mutable state or texture assets.
@export_range(0.,1.,.01) var ground_print:=1.
## Group short grass strokes in pairs on the same 16 px/m ground page.
@export var broad_shoots:=false
## Matte outdoor paths share the terrain's motif page and moving sunlight.
@export_range(0.,1.,.01) var paving_print:=0.
## Shared by asphalt on terrain, batched street sections and paved bridge decks.
@export_range(0.,1.,.01) var asphalt_print:=0.
@export_range(0.,1.,.01) var paving_clouds:=0.
@export_range(0.,1.,.01) var exterior_clouds:=0.
## Pigment on worked and resting land, and shade on the plants above it.
@export_range(0.,1.,.01) var field_print:=0.
@export_range(0.,1.,.01) var field_clouds:=0.
## Rock faces share the field cloud clock, leaving sky and soil return intact.
@export_range(0.,1.,.01) var rock_clouds:=0.
## Cattails. Exposed height in metres and outward tilt of the wrapped leaf normals.
@export_range(.7,2.4,.01) var cattail_height:=1.49
@export_range(0.,.6,.01) var rush_tilt:=0.
## Roll the leaf margins and soften the colour seam at the bend.
@export_range(0.,1.,.01) var rush_fold:=0.
## Blend the same stone clusters across the waterline and soften vertical falls.
@export_range(0.,1.,.01) var shore_print:=0.
## Match the hue of the lower blades to the printed turf, keeping their shade.
@export_range(0.,1.,.01) var root_pigment:=0.
## Fade unresolved edge-on grass cards on the orthographic gameplay camera.
@export_range(0.,1.,.01) var grass_grazing:=0.
## Strength of the short sunward gradient across a planted fan.
@export_range(0.,1.,.01) var grass_cast:=0.
## Match only tagged grass blades to the pigment of their supporting surface.
@export_range(0.,1.,.01) var blade_match:=0.
## Centre roots in their supporting square, keep species dimensions and thin by occupancy.
@export var block_planting:=false
## Reserve one root per metre on a narrow planter's own soil, even across page seams.
@export var planted_beds:=false
## Metres per leaf block. Zero retains the legacy placement on other maps.
@export_range(0.,1.,.01) var shrub_block:=0.
## Cast from the existing log and stump batches, including their low-detail meshes.
@export var deadfall_shadows:=false
## Sunlit sole contact, independent of the mist preset. Fades at twilight.
@export_range(0.,.5,.01) var daylight_sole_contact:=0.
## Soft ground contact for the two block-aligned 3x3 shrubs. Requires block planting.
@export_range(0.,1.,.01) var shrub_contact:=0.
## Wrap incident light on vertical leaf clusters. Does not tint flowers or turf.
@export_range(0.,1.,.01) var shrub_wrap:=0.
## Use the crop and ground cloud clock for locally built tree crowns and trunks.
@export var crown_clouds:=false
## Linear leaf reflectance multiplier at high daylight. Neutral for other maps.
@export var midday_leaf_gain:=Vector3.ONE
@export_range(0.,1.,.01) var blade_tip_sun:=0.

## Dry grass tint shared by the ground, bank lips and standing grass.
@export_range(0.,1.,.01) var meadow_noon_balance:=0.

func midday_weight(hour:float)->float:
	return smoothstep(6.,10.,hour)*(1.-smoothstep(14.,18.,hour))

func leaf_gain(hour:float)->Vector3:
	return Vector3.ONE.lerp(midday_leaf_gain,midday_weight(hour))
## Diffuse upward response and cool lower foliage on solid leaf blocks.
@export_range(0.,1.,.01) var crown_wrap:=0.
## Peak lateral sway in metres for a tall tree, shared by limbs, leaves and fruit.
@export_range(0.,.15,.005) var crown_wind:=0.
## Feather foreground vegetation when the lamp is brighter than the canopy.
@export_range(0.,1.,.01) var dusk_crown_feather:=0.
## Enable verified, optional understory plants in the local viewer.
@export var mixed_understory:=false
## Blend the top print over a surveyed grassy riser and shade its foot.
@export_range(0.,1.,.01) var bank_finish:=0.
## Blocky pigment on surveyed rock shelves. Shares the terrain print.
@export_range(0.,1.,.01) var stone_finish:=0.
## Project authored dirt lanes onto the ground of supported sites.
@export var painted_lanes:=false
## Sample continuous wheel distances and add patchy clay and gravel on paths.
@export_range(0.,1.,.01) var track_blend:=0.
@export_range(0.,1.,.01) var trail_print:=0.
## Contrast and turf wrap on stepped wheel tracks when the height mask exists.
@export_range(0.,1.,.01) var track_relief:=0.
@export_range(0.,1.,.01) var opening:=0.
## Share of the meadow pattern followed by short infill grass. A zero
## value keeps this layer intact on maps without a matching plant layout.
@export_range(0.,1.,.01) var understory_response:=0.
## Press the shortest grass into the turf, leaving occasional taller
## blades in clearings. Shared by the fans and their contact footprints.
@export_range(0.,1.,.01) var clearing_contrast:=0.
## Soft occlusion below meadow flower assemblies. Zero keeps RG8 grass pages.
@export_range(0.,1.,.01) var flower_contact:=0.
## Short daylight shadow of the flower head in exclusive grass cells.
@export_range(0.,1.,.01) var flower_cast:=0.
## Scale the selected biome's petal response under its matching sky.
@export_range(0.,1.,.01) var flower_sky_return:=0.
## Share of the grass foot's illumination returned to upper blades.
@export_range(0.,1.,.01) var lantern_fill:=0.
@export_range(-1.,1.,.01) var thin_start:=-.21
@export_range(-1.,1.,.01) var thin_end:=.44
@export_range(0.,1.,.01) var flower_bias:=.35
@export_range(0.,1.,.01) var scatter:=.13

## Compute once per planted fan. The other custom channels remain available
## for the original movement, slope limits and atlas selection.
func fan_cover(field:float,flowers:float,bits:int)->float:
	var pocket:=field+flower_bias*flowers+scatter*float(bits&15)/15.
	var cover:=1.-smoothstep(thin_start,maxf(thin_start+.001,thin_end),pocket)
	if cover<.43 and clearing_contrast>0.:
		var accent:=float((bits>>16)&255)/255.
		cover=maxf(cover,.43*clearing_contrast*smoothstep(.60,1.,accent))
	return cover
