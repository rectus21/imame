# Oltu barrel: real mesh study

Isolated visual study, not yet the Flutter application's renderer. Three.js
0.180.0 is vendored with its MIT license. No runtime CDN dependencies.

The lathed surface includes rounded lips and an open bore. Three helical
cord meshes pass through it. MeshPhysicalMaterial uses dielectric black jet,
clearcoat and PMREM-filtered studio panels. Drag/pinch with OrbitControls;
polish, light, auto-rotation and camera reset are available. Keyboard arrows
rotate the bead when the scene is focused. Pixel ratio is capped at 2; idle
and hidden-tab rendering stop. Approx. 37k bead triangles; no iPhone frame
rate claim until device measurement.

Run `node geometry.test.js` for finite geometry and bore checks. Serve this
directory with a static HTTP server to open index.html. The private deployed
preview is under /oltu-3d/ on the existing material preview Site.

## Material collection
16 themes share the approved barrel mesh; jade is excluded. The selector and
previous/next controls switch the physical material and dispose its textures
and interior geometry. Resin/quartz use transmission, absorption and sparse
opaque interior inclusions; metals use metalness 1 with no transmission;
wood/stone have distinct deterministic procedural maps. Nacre uses thin-film
iridescence and tiger eye uses anisotropy. The theme is encoded in the URL
fragment. These are interactive material studies, not exact copies of the
AI-generated reference images. No new cuts or Flutter integration in this step.
Run `node materials.test.js` to check all theme factories and their contracts.

Realism refinement: 512px color maps, independent linear bump/roughness maps,
cellular turquoise veins, restrained thin-film nacre, material-specific clearcoat,
fine machining marks, interior fracture membranes, and balanced studio exposure.
Geometry is unchanged. Visual quality and frame rate on iPhone require review.
