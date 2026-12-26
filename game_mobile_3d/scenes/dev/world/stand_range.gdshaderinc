// Stagger individual trees rather than changing a whole tile in one frame.
float stand_range(vec3 root, vec3 eye) {
    return length(root-eye) - (213. + 36.*fract(dot(root.xz,vec2(.175,.727))));
}
