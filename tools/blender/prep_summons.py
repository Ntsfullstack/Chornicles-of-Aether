"""Prepare normalized summon GLB assets (toad.glb, eagle.glb) from assets/summons_src/.

Usage:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender/prep_summons.py
"""

import math
import os
import sys
import bpy
import mathutils


REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC_DIR = os.path.join(REPO_ROOT, "assets", "summons_src")
OUT_DIR = os.path.join(REPO_ROOT, "assets", "summons")


def iter_action_fcurves(action):
    """Yield all FCurves in an Action (supports Blender 5.x layered actions and legacy)."""
    if hasattr(action, "layers") and len(action.layers) > 0:
        for layer in action.layers:
            for strip in layer.strips:
                if hasattr(strip, "channelbags"):
                    for cb in strip.channelbags:
                        for fc in cb.fcurves:
                            yield fc
    elif hasattr(action, "fcurves"):
        for fc in action.fcurves:
            yield fc


def get_action_channelbag(action, armature):
    """Return the first channelbag of a layered action (Blender 5.x) or None."""
    if hasattr(action, "layers") and len(action.layers) > 0:
        for layer in action.layers:
            for strip in layer.strips:
                if hasattr(strip, "channelbags") and len(strip.channelbags) > 0:
                    return strip.channelbags[0]
    return None


def eval_mesh_bbox(mesh_obj):
    """Return (min_vec, max_vec, size_vec) in world space for the evaluated mesh."""
    deps = bpy.context.evaluated_depsgraph_get()
    eo = mesh_obj.evaluated_get(deps)
    me = eo.to_mesh()
    verts = [eo.matrix_world @ v.co for v in me.vertices]
    eo.to_mesh_clear()
    mn = mathutils.Vector((
        min(v.x for v in verts),
        min(v.y for v in verts),
        min(v.z for v in verts),
    ))
    mx = mathutils.Vector((
        max(v.x for v in verts),
        max(v.y for v in verts),
        max(v.z for v in verts),
    ))
    return mn, mx, mx - mn


def set_active_action(arm, action):
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = action
    if action is not None and hasattr(action, "slots") and len(action.slots) > 0:
        try:
            arm.animation_data.action_slot = action.slots[0]
        except Exception:
            pass


def clear_pose(arm):
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def scale_location_fcurves(actions, scale_factor):
    """Multiply all pose bone location FCurves by uniform scale_factor."""
    for act in actions:
        for fc in iter_action_fcurves(act):
            if fc.data_path.endswith(".location"):
                for kp in fc.keyframe_points:
                    kp.co.y *= scale_factor
                    kp.handle_left.y *= scale_factor
                    kp.handle_right.y *= scale_factor
                fc.update()


def key_unkeyed_pose_bones(arm, action):
    """For any pose bone with non-identity transform not keyed in `action`, insert constant keyframes."""
    existing_paths = set(fc.data_path for fc in iter_action_fcurves(action))
    f0, f1 = float(action.frame_range[0]), float(action.frame_range[1])
    if f1 <= f0:
        f1 = f0 + 1.0
    cb = get_action_channelbag(action, arm)
    added = 0
    for pb in arm.pose.bones:
        loc_path = f'pose.bones["{pb.name}"].location'
        rot_path = f'pose.bones["{pb.name}"].rotation_quaternion'
        scl_path = f'pose.bones["{pb.name}"].scale'

        has_loc = pb.location.length > 1e-6
        q = pb.rotation_quaternion
        has_rot = (abs(q.w - 1.0) > 1e-5 or abs(q.x) > 1e-5 or abs(q.y) > 1e-5 or abs(q.z) > 1e-5)
        has_scl = (abs(pb.scale.x - 1.0) > 1e-5 or abs(pb.scale.y - 1.0) > 1e-5 or abs(pb.scale.z - 1.0) > 1e-5)

        def add_vec_keys(data_path, values):
            for idx, val in enumerate(values):
                if cb is not None:
                    fc = cb.fcurves.new(data_path=data_path, index=idx)
                else:
                    fc = action.fcurves.new(data_path=data_path, index=idx)
                for fr in (f0, f1):
                    kp = fc.keyframe_points.insert(fr, float(val))
                    kp.interpolation = "CONSTANT"
                fc.update()

        if has_loc and loc_path not in existing_paths:
            add_vec_keys(loc_path, pb.location)
            added += 1
        if has_rot and rot_path not in existing_paths:
            add_vec_keys(rot_path, [q.w, q.x, q.y, q.z])
            added += 1
        if has_scl and scl_path not in existing_paths:
            add_vec_keys(scl_path, pb.scale)
            added += 1
    return added


def apply_normalized_transform(arm, mesh_obj, delta_mat, actions):
    """Apply world-space delta_mat (uniform scale + rotation + translation) and bake all object transforms."""
    # Unparent armature from any RootNode while keeping world transform
    if arm.parent is not None:
        mw = arm.matrix_world.copy()
        arm.parent = None
        arm.matrix_world = mw

    # Unparent mesh from armature while keeping world transform
    if mesh_obj.parent is not None:
        mw = mesh_obj.matrix_world.copy()
        mesh_obj.parent = None
        mesh_obj.matrix_world = mw

    # Remove unused empties (RootNode, *_end)
    for obj in list(bpy.data.objects):
        if obj.type == "EMPTY":
            bpy.data.objects.remove(obj, do_unlink=True)

    # Apply delta_mat to both armature and mesh
    arm.matrix_world = delta_mat @ arm.matrix_world
    mesh_obj.matrix_world = delta_mat @ mesh_obj.matrix_world
    bpy.context.view_layer.update()

    # Compute uniform scale currently on armature before applying transform
    arm_scale = arm.matrix_world.to_scale()
    uniform_scale = (abs(arm_scale.x) + abs(arm_scale.y) + abs(arm_scale.z)) / 3.0

    # Apply transforms cleanly to mesh and armature
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Scale pose bone locations (current pose + all action FCurves) by uniform_scale
    for pb in arm.pose.bones:
        pb.location = pb.location * uniform_scale
    scale_location_fcurves(actions, uniform_scale)

    # Reparent mesh to armature with identity parent inverse
    mesh_obj.parent = arm
    mesh_obj.matrix_parent_inverse = mathutils.Matrix.Identity(4)
    mesh_obj.matrix_basis = mathutils.Matrix.Identity(4)
    bpy.context.view_layer.update()


def rebuild_nla(arm, renamed_actions):
    """Clear existing NLA tracks and create one cleanly named track per action."""
    if not arm.animation_data:
        arm.animation_data_create()
    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)
    for name, act in renamed_actions:
        act.name = name
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        f0 = int(round(act.frame_range[0]))
        strip = tr.strips.new(name, f0, act)
        strip.name = name


def export_glb(filepath, rest_position_armature=True):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_rest_position_armature=rest_position_armature,
        export_materials="EXPORT",
        export_image_format="AUTO",
    )


def prep_toad():
    src = os.path.join(SRC_DIR, "quaternius_frog.glb")
    out = os.path.join(OUT_DIR, "toad.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh_obj = next(o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere")
    arm.name = "ToadArmature"
    mesh_obj.name = "ToadMesh"

    # Mute NLA while measuring Idle f=0
    if arm.animation_data:
        for tr in arm.animation_data.nla_tracks:
            tr.mute = True

    idle_act = next(a for a in bpy.data.actions if "Idle" in a.name)
    clear_pose(arm)
    set_active_action(arm, idle_act)
    bpy.context.scene.frame_set(int(idle_act.frame_range[0]))
    mn, mx, sz = eval_mesh_bbox(mesh_obj)

    # Frog head is at Blender -Y; rotate 180 deg around Z so head faces Blender +Y (= Godot -Z).
    # Target scale: height ~1.10 m (length ~2.1 m total, torso ~1.85 m) so giant_toad scale ~1.6 looks great.
    scale_f = 1.10 / sz.z
    center_x = 0.5 * (mn.x + mx.x)
    center_y = 0.5 * (mn.y + mx.y)
    min_z = mn.z

    # Transform: move pivot (center_x, center_y, min_z) to origin -> rotate 180 deg Z -> uniform scale
    m_trans = mathutils.Matrix.Translation((-center_x, -center_y, -min_z))
    m_rot = mathutils.Matrix.Rotation(math.pi, 4, "Z")
    m_scale = mathutils.Matrix.Scale(scale_f, 4)
    delta = m_scale @ m_rot @ m_trans

    all_actions = list(bpy.data.actions)
    apply_normalized_transform(arm, mesh_obj, delta, all_actions)

    # Recolor materials for poison toad (deep toxic green back, acid yellow-lime belly, glowing amber-gold eyes)
    mat_colors = {
        "Green": (0.045, 0.22, 0.055, 1.0),    # dark toxic emerald green
        "Yellow": (0.48, 0.72, 0.10, 1.0),     # bright acid yellow-green belly/throat
        "Red": (0.85, 0.42, 0.04, 1.0),        # vivid toxic amber-gold eyes
        "Black": (0.02, 0.008, 0.03, 1.0),     # deep violet-black pupils
    }
    for mat in bpy.data.materials:
        if mat.name in mat_colors and mat.node_tree:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf:
                bsdf.inputs["Base Color"].default_value = mat_colors[mat.name]
                if "Roughness" in bsdf.inputs:
                    bsdf.inputs["Roughness"].default_value = 0.42 if mat.name in ("Red", "Black") else 0.62

    # Cleanly rename actions: Idle, Jump, Attack, Death
    name_map = {
        "Frog_Idle": "Idle",
        "Frog_Jump": "Jump",
        "Frog_Attack": "Attack",
        "Frog_Death": "Death",
    }
    renamed = []
    for act in all_actions:
        clean = act.name
        for k, v in name_map.items():
            if k in act.name:
                clean = v
                break
        renamed.append((clean, act))
    rebuild_nla(arm, renamed)
    # Set Idle as default active pose
    clear_pose(arm)
    set_active_action(arm, idle_act)
    bpy.context.scene.frame_set(int(idle_act.frame_range[0]))

    # Verify post-transform bounding box & head direction
    mn2, mx2, sz2 = eval_mesh_bbox(mesh_obj)
    head_w = arm.matrix_world @ arm.pose.bones["Head"].head
    back_w = arm.matrix_world @ arm.pose.bones["Back"].head
    print(f"[TOAD] size={[round(x,3) for x in sz2]} min={[round(x,3) for x in mn2]} max={[round(x,3) for x in mx2]}")
    print(f"[TOAD] Head={tuple(round(x,3) for x in head_w)} Back={tuple(round(x,3) for x in back_w)} (head.y > back.y => Godot -Z)")

    export_glb(out, rest_position_armature=True)
    print(f"[TOAD] Exported -> {out}")


def prep_eagle():
    src = os.path.join(SRC_DIR, "sherkiz_hawk.glb")
    out = os.path.join(OUT_DIR, "eagle.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh_obj = next(o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere")
    arm.name = "EagleArmature"
    mesh_obj.name = "EagleMesh"

    # DO NOT clear_pose: sherkiz_hawk stores its horizontal flight orientation on non-keyed pose bones (spine.003, legs, etc.)
    fly_act = next(a for a in bpy.data.actions if "Fly" in a.name)
    bpy.context.scene.frame_set(int(fly_act.frame_range[0]))

    # Absorb sole root bone (spine.003) static pose offset into Armature + Mesh world transform
    # so the bind/rest-pose AABB sits right at the flying bird (fixes Godot frustum culling AABB!).
    root_pb = arm.pose.bones["spine.003"]
    root_rest = arm.data.bones["spine.003"].matrix_local.copy()
    root_pose = root_pb.matrix.copy()
    m_local = root_pose @ root_rest.inverted()
    m_world = arm.matrix_world @ m_local @ arm.matrix_world.inverted()
    # Unparent mesh temporarily, shift both, reset root_pb, reparent
    mesh_mw = mesh_obj.matrix_world.copy()
    mesh_obj.parent = None
    mesh_obj.matrix_world = m_world @ mesh_mw
    arm.matrix_world = m_world @ arm.matrix_world
    root_pb.location = (0.0, 0.0, 0.0)
    root_pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
    root_pb.scale = (1.0, 1.0, 1.0)
    mesh_obj.parent = arm
    mesh_obj.matrix_parent_inverse = arm.matrix_world.inverted()
    bpy.context.view_layer.update()

    # Bake remaining unkeyed non-identity pose bones into Fly BEFORE transforming so they survive both export & animation playback
    added = key_unkeyed_pose_bones(arm, fly_act)
    print(f"[EAGLE] Keyed {added} unkeyed pose channels into Fly action")

    # Measure evaluated bbox at frame 0 (wings spread horizontally)
    mn, mx, sz = eval_mesh_bbox(mesh_obj)
    spine_w = arm.matrix_world @ arm.pose.bones["spine.003"].head

    # Wingspan target = 3.0 m; hawk beak is ALREADY facing Blender +Y (= Godot -Z).
    scale_f = 3.0 / sz.x
    # Center origin at body center (X mid, spine Y & Z)
    cx = 0.5 * (mn.x + mx.x)
    cy = spine_w.y
    cz = spine_w.z

    m_trans = mathutils.Matrix.Translation((-cx, -cy, -cz))
    m_scale = mathutils.Matrix.Scale(scale_f, 4)
    delta = m_scale @ m_trans

    all_actions = list(bpy.data.actions)
    apply_normalized_transform(arm, mesh_obj, delta, all_actions)

    # Cleanly rename Fly action
    rebuild_nla(arm, [("Fly", fly_act)])
    set_active_action(arm, fly_act)
    bpy.context.scene.frame_set(int(fly_act.frame_range[0]))

    # Verify post-transform bounding box & beak/tail direction
    mn2, mx2, sz2 = eval_mesh_bbox(mesh_obj)
    beak_w = arm.matrix_world @ arm.pose.bones["beak.001.T"].head
    tail_w = arm.matrix_world @ arm.pose.bones["t_feather.R"].head
    print(f"[EAGLE] size={[round(x,3) for x in sz2]} min={[round(x,3) for x in mn2]} max={[round(x,3) for x in mx2]}")
    print(f"[EAGLE] Beak={tuple(round(x,3) for x in beak_w)} Tail={tuple(round(x,3) for x in tail_w)} (beak.y > tail.y => Godot -Z)")

    # Keep current posed transform in glTF node TRS (rest_position_armature=False) so even before Fly starts it's horizontal & centered
    export_glb(out, rest_position_armature=False)
    print(f"[EAGLE] Exported -> {out}")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    prep_toad()
    prep_eagle()


if __name__ == "__main__":
    main()
