extends Resource

const Weather = preload("res://scripts/biome_weather_profile.gd")
const DayNight = preload("res://scripts/biome_day_night.gd")
const GroundHazeProfile = preload("res://scripts/ground_haze_profile.gd")
const LINEAR_LUMA := Vector3(.2126, .7152, .0722)
## Map-independent art settings. Geometry-derived lighting fields live on each map.

@export var display_name := "Temperate meadow"
## Screen footprint filtering for the authored source-atlas dirt shoulder.
@export_range(0., 1., .01) var source_path_edge_filter := 0.
## Strength of coplanar trail transitions on streamed, preclassified terrain.
@export_range(0., 1., .01) var trail_strength := 0.
## Alternate albedo tiles in the verified local atlas. XY is the top, ZW is the side.
@export var source_grass_atlas_tiles := Vector4i(-1, -1, -1, -1)
## Blend from the primary tiles over normalized time of day.
@export var source_grass_atlas_blend_by_hour: Curve
## Scale the alternate grass coverage on horizontal tops independently of the sides.
@export_range(1., 3., .01) var source_grass_top_atlas_scale := 1.
## Root contact attenuation in EV, paired with the alternate top tile on the grass adapter.
@export_range(0., .6, .01) var source_grass_root_contact_ev := 0.
## Grass-root attenuation in EV for imported terrain, sampled over normalized hours.
@export var grass_root_contact_by_hour: Curve
## Linear reflectance multiplier for green blades above the root. White is neutral.
@export var grass_blade_rgb := Vector3.ONE
## World-space pixel patches on grass tops and at the base of green blades.
@export_range(0., 1., .01) var meadow_print_strength := 0.
## Blend weight over normalized time of day. Omit to preserve the original grass.
@export var grass_blade_by_hour: Curve
## Optional ground tiles in the verified local atlas. XY is the path, ZW is the stone.
@export var source_ground_atlas_tiles := Vector4i(-1, -1, -1, -1)
## Native path contribution in the replacement tile, prepared in linear color.
@export_range(0., 1., .01) var source_path_atlas_mix := 0.
## Mix with the prepared path and stone tiles over normalized time of day.
@export var source_ground_atlas_blend_by_hour: Curve
## The existing reference route requires matching private Forest data.
@export var use_forest_reference := false
@export_group("Private reference data")
@export var atmosphere_reference_path := ""
@export var atmosphere_reference_sha256 := ""
@export var finish_reference_path := ""
@export var finish_reference_sha256 := ""
@export_group("Lighting")
@export var noon_sun_rotation := Vector3(-50., -38., 0.)
@export var noon_sun_color := Color(1., .975, .925)
@export_range(0., 4.) var noon_sun_energy := 1.5
## Signed directional gain on surfaces by normalized hour, after the sun/moon mix.
## Zero keeps the authored light. Mist uses the unmodified source.
@export var surface_sun_gain_by_hour: Curve
## Reduction in baked surface sky, by normalized hour. The light in the air is independent.
@export var surface_sky_reduction_by_hour: Curve
@export_range(0., 1., .01) var surface_sky_overcast_weight := 1.
@export var noon_ambient_color := Color(.56, .72, .84)
@export_range(0., 2.) var noon_ambient_energy := .32
@export_range(0., 4., .05) var shadow_blur := 1.25
@export_range(0., 1., .01) var shadow_opacity := .782
## Normalized-hour strength of the optional daylight shadow adjustment.
@export var day_shadow_shape_by_hour: Curve
## Fraction of the remaining direct light to remove in fully covered regions.
@export_range(0., 1., .01) var day_shadow_opacity_mix := 0.
## Fractional increase to the directional shadow filter radius at full strength.
@export_range(0., 1., .01) var day_shadow_blur_gain := 0.
## Additional directional filter radius by normalized hour. Zero keeps the base radius.
@export var shadow_edge_blur_by_hour: Curve
## Strength of world-space shadow radius stabilization while zooming, by normalized hour.
@export var shadow_zoom_stability_by_hour: Curve
## Shadow grid roll in degrees around the light axis by normalized hour.
## Use a shallow angle on block layouts. Keep both ends of the day equal.
@export var shadow_grid_roll_by_hour: Curve
## Default strength of twilight diffuse attenuation on terrain and grass receivers that support it.
@export_range(0., 1., .01) var twilight_ground_shade_strength := 1.
## Daylight caster adjustment for maps with the grass lighting adapter.
@export_range(0., 2., .01) var day_grass_shadow_compactness := 1.
@export_range(0., .65, .01) var day_grass_shadow_footprint_reduction := 0.
## Optional taper of the upper blades in the sun shadow pass, by normalized hour.
@export var grass_shadow_tip_taper_by_hour: Curve
## Additional diffuse sunlight on grass blades, in EV, by normalized hour.
@export var grass_direct_light_by_hour: Curve
## Limit wind displacement in the directional shadow pass while retaining plant contact.
@export_range(0., .75, .01) var day_grass_shadow_wind_reduction := 0.
@export_range(0., 1., .01) var day_grass_sunlight_stability := 0.
## Relative opacity of the daytime canopy silhouette at close camera zoom.
@export_range(0., 1., .01) var daylight_canopy_cue_opacity := 1.
## Orthographic camera sizes that blend the silhouette back to full opacity.
@export var canopy_cue_zoom_fade := Vector2(22., 36.)
## Reveal progressively from the head during the existing noon handoff.
@export_range(0., 1., .01) var canopy_cue_transition := 0.
@export_range(0., 1., .01) var trunk_reveal := 0.
## Close foreground leaf gaps only when the player silhouette is active.
@export_range(0., 1., .01) var cue_leaf_fill := 0.
## Shading on the covered silhouette only. Time is normalized to one day.
@export var canopy_cue_shape_by_hour: Curve
## Night silhouette gradient from feet to head. Same normalized clock as day shape.
@export var canopy_cue_night_by_hour: Curve
## Linear RGB compensation before the grade, only for tree-occluded samples.
@export var canopy_cue_tint := Vector3.ONE
## Linear gain on tree-covered pixels during low-angle daylight. Neutral by default.
@export var canopy_day_gain := Vector3.ONE
## Normalized day. Missing curves and unsupported rigs keep the original cue.
@export var canopy_cue_tint_by_hour: Curve
## Relative linear gain and fraction of the night gradient retained at full lift.
@export var canopy_cue_response := Vector2.ONE
## Normalized time of day to lift strength, independent of colour and coverage.
@export var canopy_cue_lift_by_hour: Curve
## Local diffuse response around a map-authored opening.
@export_range(0., .65, .01) var local_diffuse_strength := 0.
@export var local_diffuse_by_hour: Curve
## Portable terrain only. Peak diffuse attenuation at the sole before the
## player contact slider and time of day. Zero preserves older maps.
@export_range(0., .75, .01) var sole_contact_strength := 0.
## Portable character ground return by normalized hour. An empty track disables it.
@export var actor_ground_light_by_hour: Curve
## Diffuse sky return in whole buildings. Normalized time of day. Independent
## of the belt lamp and disabled in biomes without an authored curve.
@export var interior_actor_return_by_hour: Curve
## Opt-in atlas receivers. Soil sides, crop diffusion and moving subjects
## use different lobes of the same weather-dependent daylight.
@export_range(0., 1.5, .01) var earth_side_return := 0.
## Directional sky fill for vertical stone and timber. Requires a map
## skyline height field. Zero preserves the original shading.
@export_range(0., 1.5, .01) var wall_sky_return := 0.
## Indirect diffuse light on opened, masked rooms. Follows the indoor actor curve.
@export_range(0., 1.5, .01) var room_diffuse_return := 0.
@export_range(0., 1., .01) var grain_transmission := 0.
@export_range(0., 1.5, .01) var actor_shade_return := 0.
## Essential only. Recover diffuse color lost under a strong blue ambient.
## Uses the biome's existing night light schedule, without spawning a lamp.
@export_range(0., .8, .01) var essential_actor_return := 0.
## Full quality minimum diffuse return under complete cloud. Scales with cloud cover.
@export var actor_cloud_floor_by_hour: Curve
@export_range(0., 2., .01) var actor_ground_light_cloudy_scale := 1.
## Indirect sunlight from exposed ground beside a shaded actor. Full quality.
## Use zero during moonlight and when the underlying ground light is disabled.
@export var actor_sun_return_by_hour: Curve
## Additional diffuse floor coverage across the second diagonal. Full quality
## only, scaled by actor_sun_return_by_hour. Empty preserves two-point lighting.
@export var actor_side_daylight_by_hour: Curve
## Effective height of a broad sunlit floor reflection above its sampled patch, in metres.
@export_range(0., .65, .01) var actor_sun_return_lift := 0.
## Diffuse fixture return on the actor. Ground probes use this on imported
## maps. Adapted PBR skins receive the mapped emissive prop's soft lobe.
@export_range(0., 2., .01) var actor_fixture_return := 0.
## Optional normalized-hour blend towards stronger sunlight in openings of a map's projection.
@export var projected_opening_recovery_by_hour: Curve
## Redistribute direct sunlight between the darker and brighter parts of the projection.
@export_range(0., 1., .01) var projected_sun_patch_contrast := 0.
@export_range(0., 1., .01) var projected_sun_patch_overcast_scale := 1.
## Local share of lost sunlight to restore within the map's authored region.
@export var projected_path_recovery_by_hour: Curve
@export_range(0., 1., .01) var projected_path_recovery_overcast_scale := 1.
## Scales the baked directional diffuse return on shadowed stone walls.
@export_range(0., 1.5, .01) var shadowed_wall_return_scale := 0.
## Restores a limited share of the local sky on shaded walls with low baked return.
@export_range(0., 1.6, .01) var sheltered_stone_return_scale := 0.
## Additional diffuse sky on dark stone sides using the map's existing transport.
## Curve X is normalized hour and Y is a gain from 0 to 1.
@export var stone_wall_sky_by_hour: Curve
## Normalized-hour reduction of authored fill where the diffuse cache is already bright.
@export var stone_wall_sky_balance_by_hour: Curve
## Red/green and blue/green shifts in stops for diffuse sky on the upper faces of stone.
@export var stone_top_sky_chroma_ev := Vector2.ZERO
@export var stone_top_sky_by_hour: Curve
## Diffuse return on receivers in weak directional light. X is normalized hour.
@export var shadow_diffuse_by_hour: Curve
## Suppress fill caused by the projection on grass that is open to directional light.
@export_range(0., 1., .01) var projected_shadow_fill := 0.
## Reduction of supplemental fill in deep shadows, on grass and on stone tops respectively.
@export var ground_shadow_fill_reduction := Vector2.ZERO
## Extra reduction of directional fill on the ground and blades in open geometric shade.
@export var turf_cast_shade_fill := Vector2.ZERO
@export_range(0., .82) var path_projector_lift := 0.0
## Correct excess sky fill on cast-shadowed warm path tops.
@export_range(0., 1.) var path_shade_sky := 0.0
## Relax canopy color on warm path tops where the Sun reaches the surface.
@export_range(0., 1.) var path_sky_chroma := 0.0
## Recover some projected Sun on exposed upper stone faces.
@export_range(0., .20) var stone_projector_lift := 0.0
## Extra Sun diffuse on the fully lit part of the same stone patches.
@export_range(0., .55) var stone_top_sun_gain := 0.0
@export_range(0., .56) var stone_wall_shadow_fill := 0.0
## Reduction of supplemental shadow fill at the foot of supported stone risers.
@export_range(0.0, 0.66) var stone_foot_fill := 0.0
## Ambient occlusion at supported stone risers on portable maps. X is normalized hour.
@export var stone_ledge_occlusion_by_hour: Curve
## Maximum fraction of tread contact moved from base color into ambient occlusion.
@export_range(0.0, 1.0, 0.01) var stone_tread_contact_transport := 0.0
## Linear sky luminance at the center of the stone shelf fill response, morning and afternoon.
@export var stone_top_shadow_fill_pivot := Vector2.ZERO
## Let diffuse sky shape the tread return under heavy overcast.
@export_range(0.0, 1.0, 0.01) var stone_tread_overcast_balance := 0.0
## Minimum diffuse sky headroom on exposed samples in the stone shelf field.
@export_range(0.0, 1.0, 0.01) var stone_tread_sky_headroom := 0.0
## Fraction of supplemental sky on treads with little relative sky exposure.
@export_range(0.0, 1.0, 0.01) var stone_tread_local_sky_scale := 1.0
## Redistribute the existing shadow fill across stone shelves that provide a corner field.
@export_range(0.0, 1.0, 0.01) var stone_shelf_redistribution := 0.0
## Hours at which imported stone shelves redistribute local ambient light.
@export var stone_shelf_redistribution_by_hour: Curve
## Amount of baked ambient sky transfer on the imported layout.
@export var terrain_irradiance_by_hour: Curve
## Strength of the warmer baked skylight on stone walls facing the sun.
@export var stone_wall_sky_tint_by_hour: Curve
@export_range(0.0, 1.0, 0.01) var stone_penumbra_strength := 0.0
## Minimum stone texture filtering, keyed by normalized hour. Empty preserves the atlas sampling.
@export var stone_texture_stability_by_hour: Curve
## Reduction of the path's supplemental shadow fill and gain for moderately lit dirt.
@export var path_sun_response := Vector2.ZERO
## Diffuse gain and warmth in the illuminated core of a dirt path.
@export var path_sun_core := Vector2.ZERO
@export_range(0., 1.) var path_penumbra_response := 0.0
## Blend of the owned sky irradiance on bark, keyed by normalized hour.
@export var bark_irradiance_by_hour: Curve
@export_range(0.0, 1.0) var spruce_leaf_filter := 0.0
## Additional color filtering on minified leaf texels, keyed by normalized hour.
@export var spruce_leaf_minification_by_hour: Curve
@export_range(0.0, 1.0) var spruce_bark_minification := 0.0
## Fraction of enclosed spruce leaf gaps sampled with 2Ã— MSAA, keyed by normalized hour.
@export var spruce_gap_coverage_by_hour: Curve
@export var bark_irradiance_tint := Vector3.ONE
## Fraction of ambient irradiance returned to diffuse bark above ground contact.
@export var bark_diffuse_return_by_hour: Curve
@export var bark_diffuse_return_tint := Vector3.ONE
## Early daylight reduction for direct sunlight on high leaves and ambient fill in the crown.
@export var dawn_canopy_response := Vector2.ZERO
## X is normalized hour and Y is the blend of the crown response.
@export var dawn_canopy_by_hour: Curve
## Ambient sky occlusion on lit and shaded leaves at the peak of twilight.
@export_range(0., 1., .001) var twilight_crown_occlusion := 0.86
## Bright-leaf response to the supported player lamp at twilight.
@export_range(0., 1., .01) var twilight_leaf_lamp_shoulder_strength := 0.
## Compress strong player light on Grove crowns at night and on imported
## leaf blocks while the map's Player Pool By Hour is active. Zero disables it.
@export_range(0., 1., .01) var night_leaf_lamp_shoulder_strength := 0.
## Width from the player axis in metres. Only imported leaves in front of the player open.
@export_range(0., 1., .01) var leaf_opening_radius := 0.
## Body opening on marked crowns when the biome has no brush control.
## Also used on Essential and on renderers without the silhouette pass.
@export_range(0., 1., .01) var tree_opening_radius := .64
## Marked tree crowns can retain leaves and show only the hidden part of the actor.
@export_range(0., 1., .01) var tree_silhouette_strength := 0.
## Linear gain applied before the imported scene's display transform.
@export_range(0., 16., .1) var tree_silhouette_gain := 1.
## Default strength and phase policy for optional, map-authored Sculk patches.
@export_range(0., 1., .01) var sculk_surface_strength := 0.
@export var sculk_surface_night_only := false
## Additional diffuse sky on supported player materials under canopy.
## Curve X is normalized hour and Y is a gain from 0 to 1.
@export var actor_shade_sky_by_hour: Curve
## View-facing diffuse return on Kai's matte materials in dim ambient light.
## X is normalized time, Y is added linear incident light (0 to 0.12).
@export var kai_view_fill_by_hour: Curve
## Optional additional diffuse return at full overcast. Requires the base fill curve.
@export var kai_cloud_fill_by_hour: Curve
## Compress strong incident lantern light on raised leather seams. Zero is neutral.
@export_range(0., 10., .1) var kai_gear_lamp_compression := 0.
## Share of local sky chroma on vertical, elevated lamp receivers at night.
@export_range(0., 1., .01) var actor_return_sky_mix := 0.
## Warm diffuse return on skin and eyes of outfits with a classified material atlas.
@export_range(0., 1., .01) var survivor_lamp_wrap := 0.
## Optional sky response independent of ground lamps, Full quality only.
## X is hour / 24. Y adds to the sun return gain before skin wrap and sky cover.
## Fade this in as actor_sun_return_by_hour fades out. Combined gain caps at 1.5.
@export var survivor_sky_by_hour: Curve
@export_range(0., 1., .01) var survivor_sky_wrap := 0.
@export_range(0., 1., .01) var survivor_sky_cover := 0.
@export_range(0., 1., .01) var sabre_sun_spread := 0.
## Optional late-sun highlight shoulder for the existing actor shader. Zero keeps the daylight curve.
@export var actor_sunset_sun_shoulder_by_hour: Curve
## Fraction of the local upper-sky deficit returned to shaded lateral faces.
@export var actor_side_sky_by_hour: Curve
## Ground reflection from the player's lantern during the handoff to night.
## X is normalized hour. Y fills the gap before moonlight takes over.
## Imported maps need a positive actor_player_pool_return and Full quality.
@export var lantern_ground_return_by_hour: Curve

@export_group("Atmosphere and fog")
@export var noon_sky_color := Color(.57, .68, .69)
@export var noon_fog_color := Color(.64, .72, .73)
@export var fog_depth_m := Vector2(23., 47.)
@export_range(0., 1.) var noon_fog_density := .16
## Shape of the distance ramp, retained on every quality tier.
@export_range(.1, 4., .05) var fog_depth_curve := 1.7
@export_range(0., 2., .01) var fog_light_energy := .75
## Reduction of the screen-edge vignette by normalized hour.
@export var daylight_vignette_reduction_by_hour: Curve

@export_subgroup("Spatial mist")
@export var spatial_mist := false
## Depth-fog strength when using the Essential budget instead of the spatial volume.
@export_range(0., 1., .01) var essential_fog_scale := .45
## Multipliers for depth-fog density in Essential, sampled by normalized hour.
## The overcast track is weighted by the current weather blend. Missing tracks are neutral.
@export var essential_fog_scale_by_hour: Curve
## Optional first-frame blend from Essential fog toward full density under clear skies.
@export var mist_startup_clear_retention: Curve
@export var essential_overcast_fog_scale_by_hour: Curve
## Extinction in inverse metres. The shared volume uses the map's spawn elevation as reference.
@export_range(0., .06, .001) var mist_extinction := .011
@export_range(0., 1., .01) var mist_height_falloff := .25
@export_range(0., 1., .01) var mist_scatter := .40
## Optional spatial mist light tint, independent of the depth fog color. Preserves source luminance.
## Both tracks use normalized hours. Match the endpoints for a continuous midnight.
@export var mist_scatter_color_by_hour: Gradient
## Multiplier for scattered light. Defaults to 1 and does not change transmission.
@export var mist_scatter_energy_by_hour: Curve
## Added light near the entry to the spatial mist, sampled by normalized hour.
## An empty track leaves the original medium lighting in place.
@export var mist_entry_scatter_by_hour: Curve
## Portion of ambient in-scattering subject to static terrain visibility.
@export var terrain_mist_visibility_by_hour: Curve
## Strength of directional sunlight in the fog, sampled by normalized hour.
@export var sunlit_mist_by_hour: Curve
## Maximum added light relative to the current fog source.
@export_range(.05, 3., .01) var sunlit_mist_ambient_limit := .6
## Blend into ambient-relative sunlight when the map has an authored directional atlas.
@export var sunlit_mist_response_by_hour: Curve
## Fraction of entry lighting shifted deeper into the same medium.
@export_range(0., 1., .01) var mist_entry_depth_balance := 0.
@export var mist_front_transfer_by_hour: Curve
## Redistributes the existing fog layers over occupied view depth.
@export var mist_depth_sampling_by_hour: Curve
@export var cliff_air_entry_softness_by_hour: Curve
## Amount of extra fog faded in from the playable crest, by normalized hour.
@export var cliff_air_crest_join_by_hour: Curve
@export_range(4., 40., .5) var cliff_air_crest_join_metres := 23.
## Additional in-scattering lookup distance in metres at the start of the mist.
@export var mist_front_scatter_by_hour: Curve
## Reduction of base near-medium extinction, fading out toward the rear bank.
@export var mist_midground_clearance_by_hour: Curve
## Mix of the rear ambient scattering tint during daylight.
@export_range(0., 1., .01) var mist_rear_chroma := 0.
## Reduction of ambient in-scattering behind the player in the map's optional region.
@export var mist_rear_ambient_by_hour: Curve
## Adds ambient sky color to the existing mist in partially occluded air.
@export var mist_sky_scatter_by_hour: Curve
## Fraction of daylight canopy-edge scattering retained at full cloud cover.
@export_range(0., 1., .01) var mist_overcast_sky_scatter := 1.
## Canopy attenuation of the base ambient in-scattering, by normalized hour.
@export var mist_canopy_ambient_by_hour: Curve
## Independent twilight gain, sharing the same map provider and tint as daytime.
@export var mist_dusk_sky_scatter_by_hour: Curve
## Extra distant in-scattering when the late sunlight and dusk air curves trade off.
@export_range(0., 3.2, .01) var twilight_air_handoff_gain := 0.
@export var twilight_air_handoff_hours := Vector3(18.5, 19., 19.5)
## Red/green compensation for the existing distant ambient mist source, at constant luminance.
@export_range(0., .6, .01) var twilight_far_air_red_ev := 0.
@export var twilight_far_air_red_hours := Vector4(19., 19.5, 19.8, 21.)
@export var mist_sky_scatter_tint := Vector3.ONE
## Daylight chroma of the sky source, at fixed linear luminance.
@export_range(0., 1., .01) var mist_day_sky_scatter_chroma := 1.
@export_range(0., 1., .01) var local_mist_strength := .65
## Multiplies the first map region by normalized hour. A missing or empty curve uses 1.
@export var local_mist_by_hour: Curve
## Uses the first slot during hours when its primary region is idle. A missing curve disables it.
@export var alternate_mist_by_hour: Curve
## Independent multiplier for the second map region. Match the midnight endpoints.
@export var additional_mist_by_hour: Curve
## Optional tree-receiver weight by normalized hour. A missing track keeps the existing tree envelope.
@export var grove_mist_by_hour: Curve
## Optional light scattered into low areas behind the player.
@export var ground_haze: GroundHazeProfile
@export_range(0., 1., .01) var ground_haze_strength := 0.
## Used when the earlier low-air layer is outside its phase or disabled.
@export var twilight_ground_haze: GroundHazeProfile
@export_range(0., 1., .01) var twilight_ground_haze_strength := 0.
## Normalized-hour transition where a level imported ground plane meets the lower exterior.
@export var exterior_mist_edge_by_hour: Curve
## Ambient light blocked by the higher step around exterior stone treads, by normalized hour.
@export var exterior_tread_contact_by_hour: Curve

@export_group("Color grading")
@export var tonemap := Environment.TONE_MAPPER_FILMIC
@export_range(.1, 4.) var exposure := .96
@export_range(0., 2.) var saturation := .98
@export_range(0., 2.) var contrast := 1.05
@export var color_correction: Texture
## Normalized hours for restoring neutral shadow color in the reference finish.
@export var shadow_grade_recovery_by_hour: Curve
## Maximum luminance gain for shaded detail under the same hour curve.
@export_range(0., .52, .01) var daylight_shadow_luminance_scale := 0.
## Fraction of the detail lift withheld where daylight bloom already fills a shadow.
@export_range(0., 1., .01) var daylight_shadow_edge_contrast := 0.
## Strength of edge smoothing in the biome's active finish, before HUD rendering.
@export_range(0., 1., .01) var display_edge_strength := 0.
## Fraction of the daylight shadow lift retained as contrast behind the fog entry.
@export_range(0., 1., .01) var daylight_shade_retention := 0.
## Blends the mist source color into normally exposed distant shadows in the depth-aware finish.
@export_range(0., .64, .01) var daylight_air_chroma := 0.
@export_range(0., .4, .01) var green_shadow_exposure_trim := 0.
@export_range(0., .32, .01) var exposure_neighborhood_limit := 0.
## Retains a fraction of shadow contrast where the local meter is darker than the sunlit surroundings.
@export_range(0., 1., .01) var exposure_sun_shadow_retention := 0.
@export_range(0., .32, .01) var lantern_exposure := 0.
@export_range(0., 1., .01) var lantern_terrain_shadow := 0.
@export_range(0., .65, .01) var stone_sun_warmth := 0.
## Remove a fraction of the luminance added by the stone warmth tint.
@export_range(0., 1., .01) var stone_warmth_luma_trim := 0.
## Afternoon override for the stone sun tint in RGB and its luminance trim in W.
## All zero uses the regular daylight response throughout the day.
@export var stone_afternoon_sun_response := Vector4.ZERO
## Optional noon cast-shadow chroma. Zero preserves the approved midday palette.
@export_range(0., 1., .01) var turf_shade_key := 0.
@export_range(0., 1., .01) var turf_sun_chroma := 0.
## Multiplier for grass and turf with the isolated player point kernel at full moonlight.
@export_range(1., 1.8, .01) var night_turf_lamp_chroma := 1.
## Warm the existing direct-light tint on turf and grass around sunrise.
@export_range(0., 1., .01) var turf_morning_sun_warmth := 0.
## Warm the existing direct-light tint on turf and grass as the afternoon progresses.
@export_range(0., 1., .01) var turf_afternoon_sun_warmth := 0.
## RGB ratios of the direct key, packed as ground red/blue then blade red/blue. Zero keeps the prior tint.
@export var turf_afternoon_sun_target := Vector4.ZERO
## Additional direct response per unit of visibility-weighted turf tint, for ground and blades.
@export var turf_afternoon_sun_lift := Vector2.ZERO
## Additional direct light on green ground at the morning and afternoon peaks.
## Uses grass_blade_by_hour so the ground and blades fade together.
@export var turf_sun_lift := Vector2.ZERO
## Red and blue offsets for ground, then blades, on materials with separate sun lobes.
@export var turf_morning_chroma_offset := Vector4.ZERO
@export var turf_afternoon_chroma_offset := Vector4.ZERO
## Strength of the wider direct diffuse response on flower heads near midday.
@export_range(0., 1., .01) var flower_sun_softness := 0.
## Rebalances the softened noon key toward sky and ground return on open flower heads.
@export_range(0., 1., .01) var flower_open_return := 0.
## Diffuse return on blue petals along the edges of projected daylight.
@export_range(0., 1., .01) var flower_blue_return := 0.
## Indirect tint on inclined rose petals in clear and overcast daylight, respectively.
@export var flower_petal_sky_tint := Vector2.ZERO
## Fraction of the daylight key returned to flower heads under geometric shadow.
@export_range(0., .12, .0001) var flower_shadow_return := 0.
## Extra baked directional bounce on stone sides during morning and afternoon.
@export_range(0., 2., .01) var stone_bounce_focus := 0.
## Fraction of the extra side bounce to limit over the day. The baked return is preserved.
@export var stone_bounce_limit_by_hour: Curve
## Range in exposure stops for sky fill from blade base to tip during daylight.
@export_range(0., .6, .01) var grass_sky_height := 0.
## Reduce carried-lamp diffuse at the antialiased edges of low shrubs.
@export_range(0., 1., .01) var shrub_lantern_edge := 0.
## Blend toward the turf atlas chroma (X) and reduce base luminance in EV (Y).
@export var grass_ground_tone := Vector2.ZERO
## Strength of the terrain relief adjustment to supplemental grass shade, clear and overcast.
@export var grass_terrace_shadow_fill := Vector2.ZERO
## Strength of the sky and fill response for ground below the proven canopy field.
@export var canopy_ground_fill := Vector2.ZERO
@export_range(0.0, 1.0) var canopy_ground_fill_overcast := 1.0
## Contrast of the existing shade response on the terrain surface.
@export_range(1.0, 2.0, 0.01) var canopy_terrain_contrast := 1.0
## Fraction of positive canopy-edge fill to trim inside strong cast shadow.
@export_range(0.0, 1.0, 0.01) var canopy_opening_trim := 0.0
## Let the common shadow fill follow the verified canopy's sky visibility.
@export_range(0.0, 1.0, 0.01) var canopy_shadow_fill_redistribution := 0.0
## Blend the rough reflection toward the grass-top diffuse chroma while preserving luminance.
@export_range(0.0, 1.0, 0.01) var canopy_turf_reflection_color := 0.0
## Red recovery in diffuse light on shaded turf. X is strength, Y is the fraction retained in full cloud.
@export var canopy_turf_diffuse_warmth := Vector2.ZERO
## Relative sky response on a terrain surface below a verified canopy field.
@export var directional_ground_sky_by_hour: Curve
@export var local_diffuse_field_by_hour: Curve
@export var local_diffuse_field_strength := Vector2.ZERO
@export_range(0., 1.) var local_diffuse_field_overcast := 1.
@export_range(0.0, 1.0) var directional_ground_sky_overcast := 0.45
## How much incident sky and supplemental fill to remove beside a wall.
@export var near_wall_fill := Vector2.ZERO
@export_range(0.0, 1.0) var near_wall_fill_overcast := 1.0
@export_range(0.0, 1.0) var near_wall_coplanar_relief := 0.0
@export var near_wall_coplanar_feather := false
## Shadow recovery for dark greens in the optional reference finish.
@export_range(0., 1., .01) var daylight_green_grade_scale := 0.
## Keep the reference local-exposure blur footprint steadier when zooming out.
@export_range(0., 1., .01) var zoom_exposure_blur_strength := 0.
## Optional exposure blur correction by normalized hour for lantern-lit gameplay.
@export var night_zoom_exposure_blur_by_hour: Curve
## Optional blend toward a fixed world-space exposure footprint at wider zooms.
@export var daylight_zoom_exposure_footprint_by_hour: Curve
@export_range(12., 26., .25) var zoom_exposure_reference_size := 18.

@export_group("Bloom")
@export_range(0., 2.) var glow_intensity := .42
@export_range(0., 1.) var glow_bloom := .035
@export_range(0., 4.) var glow_hdr_threshold := .9

@export_subgroup("Balanced night glow")
## Native Mobile glow blend weight over normalized hours. Leave empty to use the base glow.
@export var balanced_night_glow_by_hour: Curve
@export_range(0., 4., .005) var balanced_night_glow_threshold := .075
@export_range(.005, 4., .005) var balanced_night_glow_knee := .17
@export_range(.01, 16., .01) var balanced_night_glow_cap := .16

@export_subgroup("Adaptive bloom")
@export var adaptive_bloom := false
## Blend weight by normalized biome hour; a missing curve uses full weight.
@export var adaptive_bloom_by_hour: Curve
@export_range(0., .23, .01) var local_exposure := .08
@export_range(0., 4., .01) var adaptive_bloom_gain := .5
@export_range(0., 1., .01) var adaptive_bloom_response := .65
@export_range(0., 1., .01) var adaptive_bloom_prefilter := .72
## Restore part of the diffuse shadow band lost to bloom prefiltering. X is normalized hour.
@export var adaptive_bloom_shadow_support_by_hour: Curve
@export_range(0., 2., .01) var adaptive_bloom_spread := .82
## Night energy, spread and local response slope at zero. Neutral on legacy maps.
@export var night_bloom_balance := Vector3.ONE
## Shadow branch of the reference exposure pass only. Never changes the highlight gain.
@export_range(0., .1, .005) var night_shadow_lift_trim := 0.

func bloom_balance_at(weight: float) -> Vector3:
	if not night_bloom_balance.is_finite() or not is_finite(weight):
		return Vector3.ONE
	return Vector3.ONE.lerp(night_bloom_balance.clampf(0., 2.), clampf(weight, 0., 1.))

static func balanced_bloom_response(value: float, slope: float) -> float:
	# Preserve both slider endpoints without clipping the upper part of its travel.
	var t := clampf(value, 0., 1.)
	return t + (slope - 1.) * t * (1. - t)

@export_group("Day and night")
@export_range(0., 24.) var start_hour := 12.
@export_range(1., 60.) var cycle_minutes := 20.
@export var auto_cycle := false
## Assign phase color tracks independently of the map and weather response.
@export var day_night: DayNight
## Maps normalized time (0 to 1) to a multiplier. Match the midnight endpoints.
@export var key_energy_by_hour: Curve
## Optional night palette. Forest uses the sky, portable maps also use key and grade.
## The time axis is hour / 24.
## Match the two midnight endpoints. Ratios apply in linear light after weather.
@export var moon_balance_by_hour: Curve
@export var moon_key_rgb := Vector3.ONE
@export var moon_sky_rgb := Vector3.ONE
## Grade after the weather blend. Keeps neutral materials from looking neon.
@export_range(0., 1., .01) var moon_saturation_scale := 1.
## Optional weight of the verified Forest direct-key sequence, in normalized hours.
@export var afternoon_key_by_hour: Curve
## Start, centre and end in clock hours, followed by the slowdown at the centre.
## Applies to the matched directional shadows and the fields baked along that arc.
@export var afternoon_zenith_pacing := Vector4.ZERO
## Optional normalized clock remap across the start and end of afternoon_zenith_pacing.
## Match (0, 0) and (1, 1) with unit endpoint tangents to keep the neighboring hours smooth.
@export var afternoon_pacing_curve: Curve
## Game clock window for the final sunset fade. An empty interval disables it.
@export var dusk_key_fade_hours := Vector2.ZERO
@export_range(0., 1., .01) var dusk_key_fade_strength := 0.
## Shapes the remaining direct beam as it approaches the shadow turn.
@export_range(0., 1., .01) var dusk_key_departure_shape := 0.
## Optional clock hours for fading the key, starting its turn and finishing the turn.
## The verified afternoon track supplies the defaults when this is zero.
## Portable maps keep their own sun course. They can ease the beam down over X..Y
## and restore their authored key from Z to the end of Dusk Key Fade Hours.
@export var dusk_shadow_handoff_hours := Vector3.ZERO
## Blend the return of the direct light towards the dusk endpoint luminance.
@export_range(0., 1., .01) var dusk_key_recovery_strength := 0.
## Clock hours for starting, reaching maximum reduction, leaving it and finishing.
@export var evening_balance_hours := Vector4.ZERO
## Fractions of the directional key (X) and diffuse sky (Y) to remove at peak.
## In Forest the key is the remaining sunlight before the moon is mixed in.
@export var evening_balance_reduction := Vector2.ZERO
## Linear RGB transmission of the remaining sky at peak evening balance.
## The neutral default keeps the existing energy-only response.
@export var evening_sky_transmission := Vector3.ONE
## Blend the evening shadow direction with the continuous moon phase.
@export_range(0., 1., .01) var moon_shadow_handoff_strength := 0.
## Fraction of the turn spent easing at each end. Zero uses the moonlight blend.
@export_range(0., .40, .01) var moon_shadow_turn_ramp := 0.
## Dawn hours for fading the moon, turning the key, then bringing sunlight in.
## An empty interval leaves the regular moonlight blend in place.
@export var dawn_shadow_handoff_hours := Vector4.ZERO
## Extra time for direct sunlight to reach full strength after the shadow turn.
@export_range(0., 30., 1.) var dawn_key_recovery_extension_minutes := 0.
## Higher values bring the first direct light in more gradually.
@export_range(1., 2., .05) var dawn_key_recovery_power := 1.
## Ambient multiplier before weather, in normalized hours. An empty track uses 1.
@export var ambient_energy_by_hour: Curve
## Signed ambient color weight in normalized hours.
@export var ambient_tint_by_hour: Curve
## Blend nearby sky samples in linear space. The curve uses normalized hours.
## Empty curve or zero radius leaves the current sky sample unchanged.
@export var sky_blend_by_hour: Curve
@export_range(0., 60., 1.) var sky_blend_minutes := 30.
## Linear RGB channel ratios. The adjustment preserves the incoming luminance.
@export var ambient_tint_ratio := Vector3.ONE
## Optional linear RGB ratios for negative weights. Zero uses the reciprocal of ambient_tint_ratio.
@export var ambient_tint_negative_ratio := Vector3.ZERO
## Start, peak and end of the indirect twilight color in local hours.
@export var twilight_sky_hours := Vector3(19., 19.5, 20.)
## Target linear RGB proportions before weather. Zero leaves portable skies unchanged.
## The reference scene supplies its verified color separately.
@export var twilight_sky_ratio := Vector3.ZERO
## Start, peak and end of the diffuse sky falloff as lamps come on.
@export var twilight_ambient_hours := Vector3.ZERO
## Fraction of the post-peak twilight interval removed under full cloud cover.
@export_range(0., .6, .01) var twilight_cloud_release := 0.
## Fraction of incident linear RGB retained at peak, before ambient tint.
@export var twilight_ambient_transmission := Vector3.ONE
@export var day_path_chroma_by_hour: Curve
@export var fog_density_by_hour: Curve

@export_group("Player light")
## Optional editor-only belt visual on the Cuboid rig. No change to gameplay light.
@export var cuboid_lantern := false
## Soft highlight compression shared by wearable and fixed lamp materials.
## Zero preserves the original HDR response.
@export_range(0., 1., .01) var lamp_highlight_compression := 0.
## Slow the initial pool fade-in between two clock hours. Keep both endpoints.
## Leave at (0, 0) for the authored curve. Only the light samples this clock.
@export var lantern_rise_hours := Vector2.ZERO
## Fade fixture emission below this fraction of the phase light. Zero keeps the original glass.
@export_range(0., 1., .01) var lantern_glass_fade_below := 0.
## Optional portable light, centered over the rendered player. Both ends should match.
@export var player_pool_by_hour: Curve
@export_range(0., 6., .05) var player_pool_energy := 2.65
## Blend from inverse distance to a finite overhead light. Keep the mist envelope independent.
@export_range(0., 1., .01) var player_pool_softness := 0.
## Fraction of surface range removed at full softness. Zero retains the mist radius.
@export_range(0., .15, .005) var player_pool_range_trim := .15
## Contrast with the cooler sky. The lamp keeps its own fade timing.
@export_range(0., 2., .05) var player_pool_contrast_gain := 1.
## Warm source strength per unit of actual lamp energy in spatial mist.
@export_range(0., 1., .01) var player_pool_scatter := 0.
@export_color_no_alpha var player_pool_color := Color(1., .845, .56)
@export_range(3., 12., .1) var player_pool_radius := 8.
## Surface return through the existing actor ground receivers, Full quality only.
@export_range(0., 1., .01) var actor_player_pool_return := 0.
## Broaden the diffuse return of the player's lamp from open ground toward the upper body.
@export_range(0., 1., .05) var actor_lamp_spread := 0.
## Extra diffuse return across the other ground diagonal. Full only, scaled by the spread slider.
@export_range(0., 1., .05) var actor_lamp_side_return := 0.
## Fraction of lateral return retained from a smaller patch when the outer sample misses.
@export_range(0., 1., .01) var actor_lamp_near_return := 0.
## Height (m) at which short floor returns recover the angle of an open floor.
## Zero preserves the original point-patch approximation.
@export_range(0., 1.5, .05) var actor_lamp_near_pivot := 0.
## Keep the reflected lamp hue on illuminated floor patches at constant linear luminance.
@export_range(0., 1., .05) var actor_pool_chroma := 0.

@export_group("Local path fixture")
## Keep authored stone fixtures solid through the day. Only their light follows the clock.
@export var keep_unlit_fixtures := false
## A missing curve disables the private fixture. Both ends of the curve should match.
@export var path_fixture_by_hour: Curve
@export_range(0., 1., .01) var path_fixture_energy := .70
@export_range(0., 1., .01) var path_fixture_scatter := .50
## Surface shadows of a floor-probed stationary lamp, sharing the player atlas at Full quality.
@export_range(0., 1., .01) var path_fixture_shadow := 0.

@export_group("Weather")
@export var overcast: Weather
@export_range(0., 1., .01) var start_overcast := 0.

func has_lantern_rise() -> bool:
	var span := lantern_rise_hours
	return span.is_finite() and span.x >= 0. and span.x < span.y and span.y <= 24.


func lantern_sample_hour(hour: float, strength: float) -> float:
	var span := lantern_rise_hours
	if not has_lantern_rise() or not is_finite(hour) or hour <= span.x or hour >= span.y \
			or not is_finite(strength) or strength <= 0.:
		return hour
	var t := inverse_lerp(span.x, span.y, hour)
	return lerpf(hour, lerpf(span.x, span.y, pow(t, 1.33)), minf(strength, 1.))


func lantern_glass_scale(phase_energy: float) -> float:
	if not is_finite(lantern_glass_fade_below) or lantern_glass_fade_below <= 0. or not is_finite(phase_energy):
		return 1.
	return smoothstep(0., minf(lantern_glass_fade_below, 1.), phase_energy)

func has_afternoon_zenith_pacing() -> bool:
	var window := afternoon_zenith_pacing
	return window.is_finite() and window.x >= 12.0 and window.x < window.y and window.y < window.z \
		and window.z <= 19.5 and window.w > 0.0 and window.w <= 1.0


func afternoon_direction_hour(hour: float, strength: float) -> float:
	var window := afternoon_zenith_pacing
	if not has_afternoon_zenith_pacing() or hour <= window.x or hour >= window.z or strength <= 0.0:
		return hour
	if afternoon_pacing_curve != null and afternoon_pacing_curve.point_count >= 2:
		var phase := inverse_lerp(window.x, window.z, hour)
		var chosen_hour := lerpf(window.x, window.z, afternoon_pacing_curve.sample(phase))
		return lerpf(hour, chosen_hour, clampf(strength, 0.0, 1.0))
	var offset := hour - window.y
	var span := window.y - window.x if offset < 0.0 else window.z - window.y
	var position := offset / span
	# The offset and its derivative vanish at both ends of the transition.
	var influence := 1.0 - position * position
	return hour - offset * window.w * clampf(strength, 0.0, 1.0) * influence * influence


func daylight_vignette_scale(hour: float, strength: float) -> float:
	var phase := fposmod(hour, 24.) / 24.
	var reduction := DayNight.sample_curve(daylight_vignette_reduction_by_hour, phase, 0.)
	return 1. - clampf(reduction * strength, 0., 1.)


func surface_sky_scale(hour: float, cloud: float, strength: float) -> float:
	if surface_sky_reduction_by_hour == null or strength <= 0.:
		return 1.
	var reduction := DayNight.sample_curve(surface_sky_reduction_by_hour, fposmod(hour, 24.) / 24., 0.)
	var weather_scale := lerpf(1., surface_sky_overcast_weight, clampf(cloud, 0., 1.))
	return 1. - clampf(reduction * strength * weather_scale, 0., 1.)

func dusk_departure_scale(phase: float, strength: float) -> float:
	if not is_finite(dusk_key_departure_shape) or not is_finite(strength) or not is_finite(phase):
		return 1.
	return 1. - clampf(dusk_key_departure_shape * strength, 0., 1.) * clampf(phase, 0., 1.)


func has_portable_dusk_fade() -> bool:
	var h := dusk_shadow_handoff_hours
	var fade := dusk_key_fade_hours
	return is_finite(dusk_key_departure_shape) and dusk_key_departure_shape > 0. \
		and h.is_finite() and fade.is_finite() and 12. <= fade.x and fade.x <= h.x \
		and h.x < h.y and h.y <= h.z and h.z < fade.y and fade.y <= 24.


func portable_dusk_scale(hour: float, strength: float) -> float:
	var h := dusk_shadow_handoff_hours
	if not has_portable_dusk_fade() or not is_finite(hour) or hour <= h.x or hour >= dusk_key_fade_hours.y:
		return 1.
	var phase := smoothstep(h.x, h.y, hour) * (1. - smoothstep(h.z, dusk_key_fade_hours.y, hour))
	return dusk_departure_scale(phase, strength)


func has_evening_balance() -> bool:
	var h := evening_balance_hours
	var r := evening_balance_reduction
	return h.is_finite() and 12. <= h.x and h.x < h.y and h.y <= h.z and h.z < h.w and h.w <= 24. \
		and r.is_finite() and r != Vector2.ZERO and r.clamp(Vector2.ZERO, Vector2.ONE) == r


func _evening_weight(hour: float, strength: float) -> float:
	var h := evening_balance_hours
	if hour <= h.x or hour >= h.w or not is_finite(hour) or not is_finite(strength) or not has_evening_balance():
		return 0.
	var amount := smoothstep(h.x, h.y, hour) * (1. - smoothstep(h.z, h.w, hour))
	return amount * clampf(strength, 0., 1.)


func lantern_handoff_weight(hour: float, moon: float) -> float:
	if lantern_ground_return_by_hour == null or not is_finite(hour) or not is_finite(moon) or moon >= 1.:
		return 0.
	var value := DayNight.sample_curve(lantern_ground_return_by_hour, fposmod(hour, 24.) / 24., 0.)
	return (1. - maxf(0., moon)) * clampf(value, 0., 1.) if is_finite(value) else 0.


func interior_actor_return(hour: float, sky: Vector3, strength: float) -> Vector3:
	if interior_actor_return_by_hour == null or not sky.is_finite() or not is_finite(hour) or not is_finite(strength):
		return Vector3.ZERO
	var gain := DayNight.sample_curve(interior_actor_return_by_hour, fposmod(hour, 24.) / 24., 0.)
	var light := sky.max(Vector3.ZERO)
	var peak := light[light.max_axis_index()]
	if not is_finite(gain) or gain <= 0. or peak <= 0.:
		return Vector3.ZERO
	# Compress the sky response so clouds shift the fill gently. Retain some
	# sky chroma without turning brown wood or skin blue in moonlight.
	var hue := Vector3.ONE.lerp(light / peak, .25)
	return hue * minf(.20, .35 * sqrt(peak)) * clampf(gain * strength, 0., 1.)


func night_actor_return(hour: float, sky: Vector3, strength: float) -> Vector3:
	if player_pool_by_hour == null or actor_ground_light_by_hour == null or not sky.is_finite() \
			or not is_finite(hour) or not is_finite(strength) or not is_finite(essential_actor_return):
		return Vector3.ZERO
	var t := fposmod(hour, 24.) / 24.
	var night := DayNight.sample_curve(player_pool_by_hour, t, 0.)
	var bounce := DayNight.sample_curve(actor_ground_light_by_hour, t, 0.)
	if not is_finite(night) or not is_finite(bounce):
		return Vector3.ZERO
	var gain := clampf(strength, 0., 1.) * clampf(essential_actor_return, 0., .8)
	gain *= clampf(night, 0., 1.) * smoothstep(0., .3, bounce)
	# Only fill channels below the ambient blue. Retain night contrast.
	var blue := clampf(sky.z, 0., .32)
	return (Vector3.ONE * blue - sky.clamp(Vector3.ZERO, Vector3.ONE)).max(Vector3.ZERO) * gain


func moon_balance_weight(hour: float, strength: float) -> float:
	if moon_balance_by_hour == null or not is_finite(hour) or not is_finite(strength) or strength <= 0.:
		return 0.
	var value := DayNight.sample_curve(moon_balance_by_hour, fposmod(hour, 24.) / 24., 0.)
	return clampf(value, 0., 1.) * minf(1., strength) if is_finite(value) else 0.


static func moon_light_color(source: Color, rgb: Vector3, weight: float) -> Color:
	if weight <= 0. or not is_finite(weight) or rgb == Vector3.ONE or not rgb.is_finite():
		return source
	if rgb.x < 0. or rgb.y < 0. or rgb.z < 0.:
		return source
	var gain := Vector3.ONE.lerp(rgb, minf(1., weight))
	var linear := source.srgb_to_linear() * Color(gain.x, gain.y, gain.z)
	return linear.clamp().linear_to_srgb()


func evening_light_scale(hour: float, strength: float) -> Vector2:
	var weight := _evening_weight(hour, strength)
	return Vector2.ONE if weight == 0. else Vector2.ONE - evening_balance_reduction * weight


func evening_sky_color(hour: float, color: Color, strength: float) -> Color:
	var t := evening_sky_transmission
	if t == Vector3.ONE or not t.is_finite() or t.clamp(Vector3.ZERO, Vector3.ONE) != t:
		return color
	var weight := _evening_weight(hour, strength)
	return _transmit_sky(color, t, weight)


static func _transmit_sky(color: Color, t: Vector3, weight: float) -> Color:
	if weight <= 0. or not is_finite(weight):
		return color
	var linear := color.srgb_to_linear()
	var rgb := Vector3(linear.r, linear.g, linear.b) * Vector3.ONE.lerp(t, weight)
	return Color(rgb.x, rgb.y, rgb.z, color.a).linear_to_srgb()


func canopy_response(hour: float, strength: float) -> Vector2:
	if canopy_cue_lift_by_hour == null or not canopy_cue_response.is_finite() \
			or not is_finite(hour) or not is_finite(strength) or strength <= 0.:
		return Vector2.ONE
	var weight := DayNight.sample_curve(canopy_cue_lift_by_hour, fposmod(hour, 24.) / 24., 0.)
	if not is_finite(weight):
		return Vector2.ONE
	var response := canopy_cue_response.clamp(Vector2.ZERO, Vector2(4., 1.))
	return Vector2.ONE.lerp(response, clampf(strength * weight, 0., 1.))


func canopy_tint(hour: float, strength: float) -> Vector3:
	if canopy_cue_tint_by_hour == null or not canopy_cue_tint.is_finite() or not is_finite(hour) or not is_finite(strength):
		return Vector3.ONE
	var amount := DayNight.sample_curve(canopy_cue_tint_by_hour, fposmod(hour, 24.) / 24., 0.)
	if not is_finite(amount):
		return Vector3.ONE
	return Vector3.ONE.lerp(canopy_cue_tint.clampf(0., 4.), clampf(amount * strength, 0., 1.))

func surface_sun_scale(hour: float, strength: float = 1.) -> float:
	if surface_sun_gain_by_hour == null or strength <= 0. or not is_finite(hour) or not is_finite(strength):
		return 1.
	var gain := DayNight.sample_curve(surface_sun_gain_by_hour, fposmod(hour, 24.) / 24., 0.)
	return 1. + clampf(gain * strength, -.75, .30) if is_finite(gain) else 1.


func shadow_edge_blur_hour_scale(hour: float, strength: float = 1.) -> float:
	if shadow_edge_blur_by_hour == null or strength <= 0.:
		return 1.
	var gain := DayNight.sample_curve(shadow_edge_blur_by_hour, fposmod(hour, 24.) / 24., 0.)
	return 1. + clampf(gain * strength, 0., 1.)


static func turf_shade_weight(hour: float, weather: float, strength: float) -> float:
	return strength * smoothstep(9., 12., hour) * (1. - smoothstep(12., 15., hour)) * lerpf(1., .35, weather)

func has_turf_balance() -> bool:
	return grass_blade_by_hour != null and turf_sun_lift.is_finite() \
		and maxf(turf_sun_lift.x, turf_sun_lift.y) > 0.


func turf_balance_weight(hour: float, cloud: float, strength: float) -> float:
	if not has_turf_balance() or not is_finite(hour) or not is_finite(cloud) or not is_finite(strength):
		return 0.
	var amount := DayNight.sample_curve(grass_blade_by_hour, fposmod(hour, 24.) / 24., 0.)
	if not is_finite(amount):
		return 0.
	return clampf(amount * strength, 0., 1.) * lerpf(1., .65, clampf(cloud, 0., 1.))


func turf_balance_lift(hour: float, weight: float) -> float:
	var lift := lerpf(turf_sun_lift.x, turf_sun_lift.y, smoothstep(10.5, 13.5, fposmod(hour, 24.)))
	return clampf(lift, 0., .5) * weight if is_finite(lift) else 0.


func grass_blade_gain(hour: float, strength: float) -> Vector3:
	if grass_blade_by_hour == null or not is_finite(hour) or not is_finite(strength) or not grass_blade_rgb.is_finite():
		return Vector3.ONE
	var weight := DayNight.sample_curve(grass_blade_by_hour, fposmod(hour, 24.) / 24., 0.)
	if not is_finite(weight):
		return Vector3.ONE
	return Vector3.ONE.lerp(grass_blade_rgb.clampf(0., 1.), clampf(weight * strength, 0., 1.))


func sample_source_grass_atlas_blend(hour: float) -> float:
	return _sample_source_atlas_blend(source_grass_atlas_blend_by_hour, hour)

func sample_source_ground_atlas_blend(hour: float) -> float:
	return _sample_source_atlas_blend(source_ground_atlas_blend_by_hour, hour)

func _sample_source_atlas_blend(track: Curve, hour: float) -> float:
	if not is_finite(hour):
		return 0.
	var amount := DayNight.sample_curve(track, fposmod(hour, 24.) / 24., 0.)
	return clampf(amount, 0., 1.) if is_finite(amount) else 0.

func ambient_hour_scale(hour: float, strength: float = 1.) -> float:
	var time := fposmod(hour, 24.) / 24.
	var authored := maxf(0., DayNight.sample_curve(ambient_energy_by_hour, time, 1.))
	if is_equal_approx(authored, 1.):
		return 1.
	return lerpf(1., authored, clampf(strength, 0., 1.))

func has_sky_blend() -> bool:
	return sky_blend_by_hour != null and sky_blend_by_hour.point_count > 0 \
		and is_finite(sky_blend_minutes) and sky_blend_minutes > 0.


func blend_sky(hour: float, current: Vector3, sample_rgb: Callable, strength: float) -> Vector3:
	if not has_sky_blend() or not is_finite(hour) or not is_finite(strength) or strength <= 0.:
		return current
	var weight := DayNight.sample_curve(sky_blend_by_hour, fposmod(hour, 24.) / 24., 0.)
	if not is_finite(weight) or weight <= 0.:
		return current
	# Sample the authored timeline, independent of frame rate or previous camera state.
	var radius := minf(sky_blend_minutes, 60.) / 60.
	var before: Vector3 = sample_rgb.call(fposmod(hour - radius, 24.))
	var after: Vector3 = sample_rgb.call(fposmod(hour + radius, 24.))
	if not before.is_finite() or not after.is_finite():
		return current
	return current.lerp((before + current + after) / 3., clampf(weight * strength, 0., 1.))


func has_twilight_ambient() -> bool:
	var h := twilight_ambient_hours
	var t := twilight_ambient_transmission
	return h.is_finite() and 0. <= h.x and h.x < h.y and h.y < h.z and h.z <= 24. \
		and t.is_finite() and t != Vector3.ONE and t.clamp(Vector3.ZERO, Vector3.ONE) == t


func twilight_ambient_color(hour: float, color: Color, strength: float, cloud := 0.) -> Color:
	var h := twilight_ambient_hours
	if hour <= h.x or hour >= h.z or not is_finite(hour) or not has_twilight_ambient():
		return color
	var end := h.z
	if hour > h.y and cloud > 0. and is_finite(cloud) and is_finite(twilight_cloud_release):
		end = lerpf(h.z, h.y, clampf(twilight_cloud_release, 0., .6) * smoothstep(0., 1., cloud))
	var weight := smoothstep(h.x, h.y, hour) * (1. - smoothstep(h.y, end, hour))
	return _transmit_sky(color, twilight_ambient_transmission, weight * clampf(strength, 0., 1.))


func has_twilight_sky(ratio: Vector3 = twilight_sky_ratio) -> bool:
	var h := twilight_sky_hours
	return h.is_finite() and 0. <= h.x and h.x < h.y and h.y < h.z and h.z <= 24. \
		and ratio.is_finite() and ratio[ratio.min_axis_index()] >= 0. and ratio.dot(LINEAR_LUMA) > .000001


func apply_twilight_sky(env: Environment, hour: float, strength: float, ratio: Vector3 = twilight_sky_ratio) -> void:
	var h := twilight_sky_hours
	if hour <= h.x or hour >= h.z or not is_finite(hour) or not is_finite(strength) \
			or strength <= 0. or not has_twilight_sky(ratio):
		return
	var weight := clampf(strength, 0., 1.) * smoothstep(h.x, h.y, hour) * (1. - smoothstep(h.y, h.z, hour))
	var color := env.ambient_light_color.srgb_to_linear()
	var rgb := Vector3(color.r, color.g, color.b)
	var tint := ratio * (rgb.dot(LINEAR_LUMA) / ratio.dot(LINEAR_LUMA))
	var adjusted := rgb.lerp(tint, weight)
	if adjusted == rgb:
		return
	# Keep HDR energy when the normalized color would exceed the environment's color range.
	var peak := maxf(1., adjusted[adjusted.max_axis_index()])
	env.ambient_light_color = Color(adjusted.x / peak, adjusted.y / peak, adjusted.z / peak, color.a).linear_to_srgb()
	env.ambient_light_energy *= peak


func tint_ambient(hour: float, color: Color, strength: float = 1.) -> Color:
	if ambient_tint_by_hour == null or strength <= 0.:
		return color
	var amount := clampf(DayNight.sample_curve(ambient_tint_by_hour, fposmod(hour, 24.) / 24., 0.), -1., 1.)
	if amount == 0.:
		return color
	var ratio := ambient_tint_ratio
	var inverse := amount < 0.
	if inverse and ambient_tint_negative_ratio != Vector3.ZERO:
		ratio = ambient_tint_negative_ratio
		inverse = false
	var smallest := minf(ratio.x, minf(ratio.y, ratio.z))
	if ratio == Vector3.ONE or not ratio.is_finite() or smallest < 0.:
		return color
	if inverse:
		if smallest == 0.:
			return color
		ratio = Vector3.ONE / ratio
	var linear := color.srgb_to_linear()
	var source := Vector3(linear.r, linear.g, linear.b)
	var target := source * ratio
	var target_luma := target.dot(LINEAR_LUMA)
	if not is_finite(target_luma) or target_luma <= 0.:
		return color
	target *= source.dot(LINEAR_LUMA) / target_luma
	var rgb := source.lerp(target, absf(amount) * clampf(strength, 0., 1.))
	return Color(rgb.x, rgb.y, rgb.z, color.a).linear_to_srgb()

func sample_mist_entry_scatter(time: float) -> float:
	return clampf(DayNight.sample_curve(mist_entry_scatter_by_hour, time, 0.), 0., 4.)

func sample_mist_front(time: float, strength: float) -> Vector2:
	return Vector2(
		DayNight.sample_curve(mist_front_transfer_by_hour, time, 0.),
		DayNight.sample_curve(mist_front_scatter_by_hour, time, 0.)) * strength

func sample_mist_rear_ambient(time: float, region: Vector4, player_depth: float,
		strength: float) -> PackedFloat32Array:
	if not region.is_finite() or region.z < 0. or region.w <= region.z or not is_finite(player_depth) or player_depth <= 0.:
		return PackedFloat32Array()
	var amount := clampf(DayNight.sample_curve(mist_rear_ambient_by_hour, time, 0.) * strength, 0., .8)
	if not is_finite(amount) or amount <= 0.:
		return PackedFloat32Array()
	return PackedFloat32Array([region.x, region.y, region.z * region.z, region.w * region.w,
		amount, player_depth, 5., 10.])

func has_twilight_air_handoff() -> bool:
	var times := twilight_air_handoff_hours
	return is_finite(twilight_air_handoff_gain) and twilight_air_handoff_gain > 0. \
		and times.is_finite() and times.x >= 12. and times.x < times.y and times.y < times.z and times.z <= 24.


func has_twilight_far_air_red() -> bool:
	var times := twilight_far_air_red_hours
	return is_finite(twilight_far_air_red_ev) and twilight_far_air_red_ev > 0. \
		and times.is_finite() and times.x >= 12. and times.x < times.y \
		and times.y <= times.z and times.z < times.w and times.w <= 24.


func sample_mist_sky_scatter(time: float, env: Environment, strength: float = 1.,
		dusk_strength: float = 1., overcast: float = 0.) -> Vector4:
	var day := DayNight.sample_curve(mist_sky_scatter_by_hour, time, 0.) * strength
	if day > 0. and is_finite(mist_overcast_sky_scatter) and is_finite(overcast):
		day *= lerpf(1., clampf(mist_overcast_sky_scatter, 0., 1.), clampf(overcast, 0., 1.))
	var dusk := DayNight.sample_curve(mist_dusk_sky_scatter_by_hour, time, 0.) * dusk_strength
	var gain := clampf(maxf(day, dusk), 0., 4.)
	if gain <= 0. or not mist_sky_scatter_tint.is_finite():
		return Vector4.ZERO
	var ambient_color := env.ambient_light_color.srgb_to_linear()
	var ambient := Vector3(ambient_color.r, ambient_color.g, ambient_color.b) * env.ambient_light_energy * .75
	var tint := ambient * mist_sky_scatter_tint.clamp(Vector3.ZERO, Vector3(4., 4., 4.))
	var luma := Vector3(.2126, .7152, .0722)
	var tint_luma := tint.dot(luma)
	if tint_luma <= .000001:
		return Vector4.ZERO
	tint *= ambient.dot(luma) / tint_luma
	var daylight := maxf(day, 0.)
	var day_chroma := clampf(mist_day_sky_scatter_chroma, 0., 1.)
	if daylight > 0. and day_chroma < 1.:
		var daylight_share := daylight / (daylight + maxf(dusk, 0.))
		tint = tint.lerp(Vector3.ONE * tint.dot(luma), (1. - day_chroma) * daylight_share)
	return Vector4(tint.x, tint.y, tint.z, gain)

func sample_ground_haze(hour: float, subject_depth_m: float, map_base_y: float,
		day_mix: float = 1., twilight_mix: float = 1.) -> PackedFloat32Array:
	var haze := PackedFloat32Array()
	if ground_haze != null and ground_haze_strength > 0. and day_mix > 0.:
		haze = ground_haze.sample(hour, subject_depth_m, map_base_y, ground_haze_strength * day_mix)
	if haze.is_empty() and twilight_ground_haze != null and twilight_ground_haze_strength > 0. and twilight_mix > 0.:
		haze = twilight_ground_haze.sample(hour, subject_depth_m, map_base_y, twilight_ground_haze_strength * twilight_mix)
	return haze
